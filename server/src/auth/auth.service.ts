import {
  Inject,
  Injectable,
  UnauthorizedException,
  ConflictException,
  BadRequestException,
  ForbiddenException,
  Logger,
} from '@nestjs/common';
import type { ConfigType } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { PrismaService } from '../prisma/prisma.service';
import { SettingsService } from '../settings/settings.service';
import { OidcConfigService } from './oidc/oidc-config.service';
import { TwoFactorService } from './two-factor/two-factor.service';
import { RegisterDto } from './dto/register.dto';
import { LoginDto } from './dto/login.dto';
import { ChangePasswordDto } from './dto/change-password.dto';
import { UpdateProfileDto } from './dto/update-profile.dto';
import { UserDeletionService } from '../users/user-deletion.service';
import { UserStatus } from '../generated/prisma/enums';
import type { Prisma } from '../generated/prisma/client';
import * as bcrypt from 'bcrypt';
import * as crypto from 'crypto';
import * as fs from 'fs/promises';
import * as path from 'path';
import { generateApiToken } from './utils/generate-api-token';
import { lockSessions } from './utils/session-revocation';
import { deleteFileIfExists } from '../common/utils/file-system.util';
import { StorageConfig } from '../config/configuration';
import { PUBLIC_PROFILES_PREFIX } from '../config/storage.constants';
import {
  API_TOKEN_MAX_GENERATION_RETRIES,
  BCRYPT_SALT_ROUNDS,
  REFRESH_TOKEN_BYTES,
  REFRESH_TOKEN_REUSE_WINDOW_MS,
  REFRESH_TOKEN_VALIDITY_DAYS,
} from './constants/auth.constants';
import { coded } from '../common/errors/coded';
import { ErrorCode } from '../common/errors/error-code';

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);

  constructor(
    private prisma: PrismaService,
    private jwtService: JwtService,
    private settingsService: SettingsService,
    private oidcConfigService: OidcConfigService,
    private userDeletionService: UserDeletionService,
    private twoFactor: TwoFactorService,
    @Inject(StorageConfig.KEY)
    private storageConfig: ConfigType<typeof StorageConfig>,
  ) {}

  async getRegistrationMode() {
    return {
      mode: await this.settingsService.getRegistrationMode(),
    };
  }

  async register(registerDto: RegisterDto) {
    const oidc = await this.oidcConfigService.getPublicConfig();
    if (oidc.disableInternalAuth) {
      throw coded(
        new ForbiddenException(
          `Email and password sign-up is turned off. Sign up with ${oidc.providerName}.`,
        ),
        ErrorCode.PASSWORD_SIGN_UP_DISABLED,
        { provider: oidc.providerName },
      );
    }

    const registrationMode = await this.settingsService.getRegistrationMode();

    if (registrationMode === 'disabled') {
      throw coded(
        new ForbiddenException('Registration is disabled'),
        ErrorCode.REGISTRATION_DISABLED,
      );
    }

    const existingUser = await this.prisma.user.findUnique({
      where: { email: registerDto.email },
    });

    if (existingUser) {
      throw coded(
        new ConflictException('User already exists'),
        ErrorCode.USER_EXISTS,
      );
    }

    const hashedPassword = await bcrypt.hash(
      registerDto.password,
      BCRYPT_SALT_ROUNDS,
    );

    // Check if this is the first user (no admins exist)
    const adminCount = await this.prisma.user.count({
      where: { isAdmin: true },
    });

    // Determine user status based on registration mode
    const userStatus =
      registrationMode === 'review' ? UserStatus.pending : UserStatus.active;

    const user = await this.prisma.user.create({
      data: {
        email: registerDto.email,
        password: hashedPassword,
        name: registerDto.name,
        isAdmin: adminCount === 0, // First user becomes admin
        status: userStatus,
      },
      select: {
        id: true,
        email: true,
        name: true,
        profileImage: true,
        isAdmin: true,
        status: true,
        createdAt: true,
        updatedAt: true,
      },
    });

    // Only return token if user is active (not pending)
    if (user.status === UserStatus.active) {
      if (
        await this.twoFactor.mustEnrollNewUser({
          isAdmin: user.isAdmin,
          password: true,
        })
      ) {
        const { challenge, methods } = await this.twoFactor.enrollmentGate(
          user.id,
        );
        return { user, twoFactorSetupRequired: true, challenge, methods };
      }
      const tokens = await this.createTokenPair(user.id, user.email);
      return {
        ...tokens,
        user,
      };
    }

    // Return without token for pending users
    return {
      user,
      message: 'Registration successful. Your account is pending approval.',
    };
  }

  async login(loginDto: LoginDto) {
    const oidc = await this.oidcConfigService.getPublicConfig();
    if (oidc.disableInternalAuth) {
      throw coded(
        new ForbiddenException(
          `Email and password sign-in is turned off. Sign in with ${oidc.providerName}.`,
        ),
        ErrorCode.PASSWORD_SIGN_IN_DISABLED,
        { provider: oidc.providerName },
      );
    }

    const user = await this.prisma.user.findUnique({
      where: { email: loginDto.email },
      select: {
        id: true,
        email: true,
        password: true,
        name: true,
        profileImage: true,
        isAdmin: true,
        status: true,
        createdAt: true,
        updatedAt: true,
      },
    });

    if (!user) {
      throw coded(
        new UnauthorizedException('Invalid credentials'),
        ErrorCode.INVALID_CREDENTIALS,
      );
    }

    // OIDC users don't have passwords - they must use OIDC login
    if (!user.password) {
      throw coded(
        new UnauthorizedException(
          'This account uses OIDC authentication. Please use the OIDC login option.',
        ),
        ErrorCode.OIDC_ACCOUNT,
      );
    }

    const isPasswordValid = await bcrypt.compare(
      loginDto.password,
      user.password,
    );

    if (!isPasswordValid) {
      throw coded(
        new UnauthorizedException('Invalid credentials'),
        ErrorCode.INVALID_CREDENTIALS,
      );
    }

    // Check if user is pending approval
    if (user.status === UserStatus.pending) {
      throw coded(
        new ForbiddenException(
          'Account pending approval. Please wait for an administrator to approve your account.',
        ),
        ErrorCode.ACCOUNT_PENDING,
      );
    }

    // Throws when the person still has a second step to take.
    await this.twoFactor.gateForPasswordLogin(user.id);

    return this.issueSession(user.id);
  }

  /** Tokens plus the user, the answer to every completed sign-in. */
  async issueSession(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        email: true,
        password: true,
        name: true,
        profileImage: true,
        isAdmin: true,
        status: true,
        createdAt: true,
        updatedAt: true,
      },
    });
    if (!user) {
      throw coded(
        new UnauthorizedException('Invalid credentials'),
        ErrorCode.INVALID_CREDENTIALS,
      );
    }
    if (user.status === UserStatus.pending) {
      throw coded(
        new ForbiddenException(
          'Account pending approval. Please wait for an administrator to approve your account.',
        ),
        ErrorCode.ACCOUNT_PENDING,
      );
    }
    const { password, ...userWithoutPassword } = user;
    const tokens = await this.createTokenPair(user.id, user.email);
    return {
      ...tokens,
      user: { ...userWithoutPassword, hasPassword: !!password },
    };
  }

  async getMe<T extends { id: string }>(user: T) {
    const row = await this.prisma.user.findUnique({
      where: { id: user.id },
      select: { password: true },
    });
    return { ...user, hasPassword: !!row?.password };
  }

  /**
   * Swaps a refresh token for a new pair. The check and the new pair happen
   * under the user row's lock, which a sign-out everywhere also takes, so the
   * two can't interleave: either this refresh finishes first and the sign-out
   * deletes and outdates what it handed out, or the sign-out finishes first
   * and this refresh finds the token gone.
   */
  async refreshTokens(
    refreshToken: string,
  ): Promise<{ access_token: string; refresh_token: string }> {
    const invalid = () =>
      coded(
        new UnauthorizedException('Invalid refresh token'),
        ErrorCode.REFRESH_TOKEN_INVALID,
      );

    const owner = await this.prisma.refreshToken.findUnique({
      where: { token: refreshToken },
      select: { userId: true },
    });
    if (!owner) throw invalid();

    const outcome = await this.prisma.$transaction(async (tx) => {
      const sessions = await lockSessions(tx, owner.userId);
      // Read again under the lock: a sign-out may have deleted it meanwhile.
      const storedToken = await tx.refreshToken.findUnique({
        where: { token: refreshToken },
        include: { user: true },
      });
      if (!sessions || !storedToken) return { refused: 'invalid' } as const;

      if (storedToken.expiresAt < new Date()) {
        return { refused: 'expired', id: storedToken.id } as const;
      }

      // Normally deleted by the sign-out already; this holds even if not.
      if (
        sessions.sessionsRevokedAt &&
        storedToken.createdAt < sessions.sessionsRevokedAt
      ) {
        return { refused: 'revoked', id: storedToken.id } as const;
      }

      if (storedToken.user.status === UserStatus.pending) {
        return { refused: 'pending' } as const;
      }

      const tokens = await this.createTokenPair(
        storedToken.user.id,
        storedToken.user.email,
        tx,
      );

      // Keep the old token working for the reuse window.
      const reuseUntil = new Date(Date.now() + REFRESH_TOKEN_REUSE_WINDOW_MS);
      await tx.refreshToken.updateMany({
        where: { id: storedToken.id, expiresAt: { gt: reuseUntil } },
        data: { expiresAt: reuseUntil },
      });

      return { refused: null, tokens } as const;
    });

    if (outcome.refused === null) return outcome.tokens;

    switch (outcome.refused) {
      case 'expired':
        // deleteMany: a concurrent refresh may have already consumed the row.
        await this.prisma.refreshToken.deleteMany({
          where: { id: outcome.id },
        });
        throw coded(
          new UnauthorizedException('Refresh token has expired'),
          ErrorCode.REFRESH_TOKEN_EXPIRED,
        );
      case 'revoked':
        await this.prisma.refreshToken.deleteMany({
          where: { id: outcome.id },
        });
        throw invalid();
      case 'pending':
        throw coded(
          new UnauthorizedException('Account pending approval'),
          ErrorCode.ACCOUNT_PENDING,
        );
      default:
        throw invalid();
    }
  }

  async revokeRefreshToken(refreshToken?: string): Promise<void> {
    if (!refreshToken) return;
    try {
      await this.prisma.refreshToken.deleteMany({
        where: { token: refreshToken },
      });
    } catch {
      // Silently ignore - don't leak whether token existed
    }
  }

  async getApiToken(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, status: true, apiToken: true },
    });

    if (!user) {
      throw coded(
        new ForbiddenException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    if (user.status !== UserStatus.active) {
      throw coded(
        new ForbiddenException('Account pending approval'),
        ErrorCode.ACCOUNT_PENDING,
      );
    }

    return { apiToken: user.apiToken };
  }

  async revokeApiToken(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, status: true },
    });

    if (!user) {
      throw coded(
        new ForbiddenException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    if (user.status !== UserStatus.active) {
      throw coded(
        new ForbiddenException('Account pending approval'),
        ErrorCode.ACCOUNT_PENDING,
      );
    }

    await this.prisma.user.update({
      where: { id: userId },
      data: { apiToken: null },
    });

    return { apiToken: null };
  }

  async regenerateApiToken(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, status: true },
    });

    if (!user) {
      throw coded(
        new ForbiddenException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    if (user.status !== UserStatus.active) {
      throw coded(
        new ForbiddenException('Account pending approval'),
        ErrorCode.ACCOUNT_PENDING,
      );
    }

    const apiToken = await this.generateUniqueApiToken();
    await this.prisma.user.update({
      where: { id: userId },
      data: { apiToken },
    });

    return { apiToken };
  }

  async changePassword(userId: string, changePasswordDto: ChangePasswordDto) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, password: true },
    });

    if (!user) {
      throw coded(
        new ForbiddenException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    // OIDC users don't have passwords
    if (!user.password) {
      throw coded(
        new BadRequestException(
          'Password change is not available for OIDC-authenticated users. Please change your password through your identity provider.',
        ),
        ErrorCode.PASSWORD_CHANGE_UNAVAILABLE,
      );
    }

    // Verify current password
    const isCurrentPasswordValid = await bcrypt.compare(
      changePasswordDto.currentPassword,
      user.password,
    );

    if (!isCurrentPasswordValid) {
      throw coded(
        new ForbiddenException('Current password is incorrect'),
        ErrorCode.CURRENT_PASSWORD_INCORRECT,
      );
    }

    // Check if new password is different from current password
    const isSamePassword = await bcrypt.compare(
      changePasswordDto.newPassword,
      user.password,
    );

    if (isSamePassword) {
      throw coded(
        new BadRequestException(
          'New password must be different from current password',
        ),
        ErrorCode.PASSWORD_UNCHANGED,
      );
    }

    // Hash and update password
    const hashedPassword = await bcrypt.hash(
      changePasswordDto.newPassword,
      BCRYPT_SALT_ROUNDS,
    );

    await this.prisma.user.update({
      where: { id: userId },
      data: { password: hashedPassword },
    });

    return { message: 'Password changed successfully' };
  }

  async deleteAccount(userId: string, password?: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { password: true, isAdmin: true },
    });

    if (!user) {
      throw coded(
        new ForbiddenException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    // Accounts from a sign-in provider have no password to check.
    if (user.password) {
      const isPasswordValid =
        !!password && (await bcrypt.compare(password, user.password));
      if (!isPasswordValid) {
        throw coded(
          new ForbiddenException('Current password is incorrect'),
          ErrorCode.CURRENT_PASSWORD_INCORRECT,
        );
      }
    }

    if (user.isAdmin) {
      const [adminCount, userCount] = await Promise.all([
        this.prisma.user.count({ where: { isAdmin: true } }),
        this.prisma.user.count(),
      ]);
      if (adminCount === 1 && userCount > 1) {
        throw coded(
          new ConflictException(
            'Make someone else an admin before deleting this account',
          ),
          ErrorCode.LAST_ADMIN,
        );
      }
    }

    await this.userDeletionService.deleteUser(userId);

    return { message: 'Account deleted' };
  }

  async updateProfile(userId: string, updateProfileDto: UpdateProfileDto) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true },
    });

    if (!user) {
      throw coded(
        new ForbiddenException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    try {
      const updatedUser = await this.prisma.user.update({
        where: { id: userId },
        data: { name: updateProfileDto.name },
        select: {
          id: true,
          email: true,
          name: true,
          profileImage: true,
          isAdmin: true,
          status: true,
          createdAt: true,
          updatedAt: true,
        },
      });

      return updatedUser;
    } catch {
      throw coded(
        new BadRequestException('Failed to update profile. Please try again.'),
        ErrorCode.PROFILE_UPDATE_FAILED,
      );
    }
  }

  async uploadProfileImage(userId: string, file: Express.Multer.File) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, profileImage: true },
    });

    if (!user) {
      throw coded(
        new ForbiddenException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    const uploadsDir = this.storageConfig.profilesDir;
    await fs.mkdir(uploadsDir, { recursive: true });

    // File validation is handled at controller level with ParseFilePipe
    const timestamp = Date.now();
    const ext = path.extname(file.originalname);
    const filename = `${userId}-${timestamp}${ext}`;
    const filePath = path.join(uploadsDir, filename);
    const imagePath = `${PUBLIC_PROFILES_PREFIX}/${filename}`;

    const oldImagePath: string | null = user.profileImage || null;
    let fileSaved = false;

    try {
      // Save new file first
      await fs.writeFile(filePath, file.buffer);
      fileSaved = true;

      // Update database with new image path
      const updatedUser = await this.prisma.user.update({
        where: { id: userId },
        data: { profileImage: imagePath },
        select: {
          id: true,
          email: true,
          name: true,
          profileImage: true,
          isAdmin: true,
          status: true,
          createdAt: true,
          updatedAt: true,
        },
      });

      // Delete old image only after successful database update
      if (oldImagePath && oldImagePath !== imagePath) {
        await this.deleteProfileImage(oldImagePath);
      }

      return updatedUser;
    } catch {
      // If database update fails, delete the newly uploaded file
      if (fileSaved) {
        await deleteFileIfExists(filePath, this.logger);
      }
      throw coded(
        new BadRequestException(
          'Failed to upload profile image. Please try again.',
        ),
        ErrorCode.PROFILE_IMAGE_UPLOAD_FAILED,
      );
    }
  }

  async removeProfileImage(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { id: true, profileImage: true },
    });

    if (!user) {
      throw coded(
        new ForbiddenException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    const oldImagePath: string | null = user.profileImage || null;

    try {
      const updatedUser = await this.prisma.user.update({
        where: { id: userId },
        data: { profileImage: null },
        select: {
          id: true,
          email: true,
          name: true,
          profileImage: true,
          isAdmin: true,
          status: true,
          createdAt: true,
          updatedAt: true,
        },
      });

      // Delete old image only after successful database update
      if (oldImagePath) {
        await this.deleteProfileImage(oldImagePath);
      }

      return updatedUser;
    } catch {
      throw coded(
        new BadRequestException(
          'Failed to remove profile image. Please try again.',
        ),
        ErrorCode.PROFILE_IMAGE_REMOVE_FAILED,
      );
    }
  }

  private async deleteProfileImage(profileImagePath: string): Promise<void> {
    if (!profileImagePath) return;
    const fullPath = path.join(this.storageConfig.root, profileImagePath);
    await deleteFileIfExists(fullPath, this.logger);
  }

  // Generate a secure random refresh token
  private generateRefreshTokenString(): string {
    return crypto.randomBytes(REFRESH_TOKEN_BYTES).toString('hex');
  }

  private async generateUniqueApiToken(): Promise<string> {
    // Retry a few times to avoid edge-case collisions on the unique column.
    for (let i = 0; i < API_TOKEN_MAX_GENERATION_RETRIES; i++) {
      const candidate = generateApiToken();
      const existingUser = await this.prisma.user.findUnique({
        where: { apiToken: candidate },
        select: { id: true },
      });

      if (!existingUser) {
        return candidate;
      }
    }

    throw coded(
      new BadRequestException(
        'Failed to generate API token. Please try again.',
      ),
      ErrorCode.API_TOKEN_FAILED,
    );
  }

  /**
   * Create access and refresh token pair for a user.
   * Used by login, register, refresh and OIDC flows. It runs under the user
   * row's lock (see refreshTokens), inside `tx` when given.
   */
  async createTokenPair(
    userId: string,
    email: string,
    tx?: Prisma.TransactionClient,
  ): Promise<{ access_token: string; refresh_token: string }> {
    if (!tx) {
      return this.prisma.$transaction((inner) =>
        this.createTokenPair(userId, email, inner),
      );
    }

    const sessions = await lockSessions(tx, userId);
    if (!sessions) {
      throw coded(
        new UnauthorizedException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    // Generate access token (short-lived), tied to the current sessions.
    const accessToken = this.jwtService.sign({
      email,
      sub: userId,
      sv: sessions.sessionVersion,
    });

    // Generate refresh token (long-lived)
    const refreshTokenString = this.generateRefreshTokenString();
    const createdAt = new Date();
    const expiresAt = new Date(createdAt);
    expiresAt.setDate(expiresAt.getDate() + REFRESH_TOKEN_VALIDITY_DAYS);

    // Stamped here, on the same clock as sessionsRevokedAt.
    await tx.refreshToken.create({
      data: {
        token: refreshTokenString,
        userId,
        expiresAt,
        createdAt,
      },
    });

    return {
      access_token: accessToken,
      refresh_token: refreshTokenString,
    };
  }
}

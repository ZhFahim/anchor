import {
  Injectable,
  NotFoundException,
  ConflictException,
  BadRequestException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { SettingsService } from '../settings/settings.service';
import { OidcConfigService } from '../auth/oidc/oidc-config.service';
import { UserDeletionService } from '../users/user-deletion.service';
import { McpEnableService } from '../mcp/mcp-enable.service';
import { SessionService } from '../auth/sessions/session.service';
import { TwoFactorPolicyService } from '../auth/two-factor/two-factor-policy.service';
import { TwoFactorService } from '../auth/two-factor/two-factor.service';
import type { TwoFactorPolicy } from '../auth/two-factor/two-factor.constants';
import { CreateUserDto } from './dto/create-user.dto';
import { UpdateUserDto } from './dto/update-user.dto';
import { NoteState } from 'src/generated/prisma/enums';
import { UserStatus } from 'src/generated/prisma/enums';
import type { Prisma } from 'src/generated/prisma/client';
import * as bcrypt from 'bcrypt';
import * as crypto from 'crypto';
import { BCRYPT_SALT_ROUNDS } from '../auth/constants/auth.constants';
import { coded } from '../common/errors/coded';
import { ErrorCode } from '../common/errors/error-code';

@Injectable()
export class AdminService {
  constructor(
    private prisma: PrismaService,
    private settingsService: SettingsService,
    private oidcConfigService: OidcConfigService,
    private userDeletionService: UserDeletionService,
    private mcpEnableService: McpEnableService,
    private twoFactorService: TwoFactorService,
    private twoFactorPolicy: TwoFactorPolicyService,
    private sessions: SessionService,
  ) {}

  async getStats() {
    const [totalUsers, totalNotes, totalTags] = await Promise.all([
      this.prisma.user.count(),
      this.prisma.note.count({
        where: {
          state: { not: NoteState.deleted },
        },
      }),
      this.prisma.tag.count({
        where: {
          isDeleted: false,
        },
      }),
    ]);

    return {
      totalUsers,
      totalNotes,
      totalTags,
    };
  }

  async getRegistrationSettings() {
    return this.settingsService.getRegistrationSettings();
  }

  async updateRegistrationMode(mode: 'disabled' | 'enabled' | 'review') {
    await this.settingsService.setRegistrationMode(mode);
    return this.settingsService.getRegistrationSettings();
  }

  async getMcpSettings() {
    const enabled = await this.mcpEnableService.isEnabled();
    return { enabled, isLocked: this.mcpEnableService.isEnvLocked() };
  }

  async updateMcpSettings(enabled: boolean) {
    // Don't write a dormant value when the env var pins the state.
    if (!this.mcpEnableService.isEnvLocked()) {
      await this.mcpEnableService.setEnabled(enabled);
    }
    return {
      enabled: await this.mcpEnableService.isEnabled(),
      isLocked: this.mcpEnableService.isEnvLocked(),
    };
  }

  async findUsers(
    skip = 0,
    take = 50,
    filter: { q?: string; status?: UserStatus } = {},
  ) {
    const where: Prisma.UserWhereInput = {
      ...(filter.status ? { status: filter.status } : {}),
      ...(filter.q
        ? {
            OR: [
              { name: { contains: filter.q, mode: 'insensitive' } },
              { email: { contains: filter.q, mode: 'insensitive' } },
            ],
          }
        : {}),
    };
    const [users, total] = await Promise.all([
      this.prisma.user.findMany({
        where,
        skip,
        take,
        orderBy: { createdAt: 'desc' },
        select: {
          id: true,
          email: true,
          name: true,
          profileImage: true,
          isAdmin: true,
          status: true,
          oidcSubject: true,
          password: true,
          totpEnabledAt: true,
          createdAt: true,
          updatedAt: true,
          _count: {
            select: {
              notes: {
                where: {
                  state: { not: NoteState.deleted },
                },
              },
              tags: { where: { isDeleted: false } },
            },
          },
        },
      }),
      this.prisma.user.count({ where }),
    ]);

    const usersWithAuthMethod = users.map(
      ({ oidcSubject, password, totpEnabledAt, ...rest }) => ({
        ...rest,
        authMethod: oidcSubject ? ('oidc' as const) : ('local' as const),
        hasPassword: !!password,
        twoFactor: totpEnabledAt ? ('totp' as const) : ('none' as const),
      }),
    );

    return {
      users: usersWithAuthMethod,
      total,
      skip,
      take,
    };
  }

  getTwoFactorSettings() {
    return this.twoFactorPolicy.settings();
  }

  updateTwoFactorPolicy(policy: TwoFactorPolicy, actingUserId: string) {
    return this.twoFactorPolicy.set(policy, actingUserId);
  }

  async resetTwoFactor(id: string) {
    const user = await this.prisma.user.findUnique({ where: { id } });
    if (!user) {
      throw coded(
        new NotFoundException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }
    await this.twoFactorService.reset(id);
    return { message: 'Two-factor reset' };
  }

  async getPendingUsers() {
    const users = await this.prisma.user.findMany({
      where: { status: UserStatus.pending },
      orderBy: { createdAt: 'desc' },
      select: {
        id: true,
        email: true,
        name: true,
        profileImage: true,
        isAdmin: true,
        status: true,
        oidcSubject: true,
        createdAt: true,
        updatedAt: true,
      },
    });

    const usersWithAuthMethod = users.map(({ oidcSubject, ...rest }) => ({
      ...rest,
      authMethod: oidcSubject ? ('oidc' as const) : ('local' as const),
    }));

    return usersWithAuthMethod;
  }

  async createUser(createUserDto: CreateUserDto) {
    const existingUser = await this.prisma.user.findUnique({
      where: { email: createUserDto.email },
    });

    if (existingUser) {
      throw coded(
        new ConflictException('User already exists'),
        ErrorCode.USER_EXISTS,
      );
    }

    const hashedPassword = await bcrypt.hash(
      createUserDto.password,
      BCRYPT_SALT_ROUNDS,
    );

    const user = await this.prisma.user.create({
      data: {
        email: createUserDto.email,
        password: hashedPassword,
        name: createUserDto.name,
        isAdmin: false,
      },
      select: {
        id: true,
        email: true,
        name: true,
        isAdmin: true,
        createdAt: true,
        updatedAt: true,
      },
    });

    return user;
  }

  async updateUser(
    id: string,
    updateUserDto: UpdateUserDto,
    currentUserId: string,
  ) {
    const user = await this.prisma.user.findUnique({
      where: { id },
    });

    if (!user) {
      throw coded(
        new NotFoundException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    // Check if email is being changed and if it's already taken
    if (updateUserDto.email && updateUserDto.email !== user.email) {
      const existingUser = await this.prisma.user.findUnique({
        where: { email: updateUserDto.email },
      });

      if (existingUser) {
        throw coded(
          new ConflictException('Email already in use'),
          ErrorCode.EMAIL_IN_USE,
        );
      }
    }

    // Demotion safety: cannot remove admin status from current user or the last admin
    if (updateUserDto.isAdmin === false) {
      if (id === currentUserId) {
        throw coded(
          new BadRequestException('Cannot change your own admin status'),
          ErrorCode.OWN_ADMIN_STATUS,
        );
      }
      const adminCount = await this.prisma.user.count({
        where: { isAdmin: true },
      });
      if (adminCount === 1) {
        throw coded(
          new BadRequestException(
            'Cannot remove admin status from the last admin user',
          ),
          ErrorCode.LAST_ADMIN,
        );
      }
    }

    const data: Partial<UpdateUserDto> = {};
    if (updateUserDto.email !== undefined) data.email = updateUserDto.email;
    if (updateUserDto.name !== undefined) data.name = updateUserDto.name;
    if (updateUserDto.isAdmin !== undefined)
      data.isAdmin = updateUserDto.isAdmin;

    const updatedUser = await this.prisma.user.update({
      where: { id },
      data,
      select: {
        id: true,
        email: true,
        name: true,
        isAdmin: true,
        createdAt: true,
        updatedAt: true,
      },
    });

    return updatedUser;
  }

  async deleteUser(id: string) {
    const user = await this.prisma.user.findUnique({
      where: { id },
    });

    if (!user) {
      throw coded(
        new NotFoundException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    if (user.isAdmin) {
      // Check if this is the last admin
      const adminCount = await this.prisma.user.count({
        where: { isAdmin: true },
      });

      if (adminCount === 1) {
        throw coded(
          new BadRequestException('Cannot delete the last admin user'),
          ErrorCode.LAST_ADMIN,
        );
      }
    }

    await this.userDeletionService.deleteUser(id);

    return { message: 'User deleted successfully' };
  }

  async resetPassword(id: string, newPassword?: string) {
    const user = await this.prisma.user.findUnique({
      where: { id },
    });

    if (!user) {
      throw coded(
        new NotFoundException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    // Generate secure random password if not provided
    const password =
      newPassword ||
      crypto
        .randomBytes(12)
        .toString('base64')
        .replace(/[+/=]/g, '')
        .slice(0, 16);

    const hashedPassword = await bcrypt.hash(password, BCRYPT_SALT_ROUNDS);

    await this.prisma.$transaction(async (tx) => {
      await this.sessions.endAll(tx, id);
      await tx.user.update({
        where: { id },
        data: { password: hashedPassword },
      });
    });

    // Return the new password (only if it was auto-generated)
    return {
      newPassword: newPassword ? undefined : password,
      message: newPassword
        ? 'Password reset successfully'
        : 'Password reset successfully. New password generated.',
    };
  }

  async approveUser(id: string) {
    const user = await this.prisma.user.findUnique({
      where: { id },
    });

    if (!user) {
      throw coded(
        new NotFoundException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    if (user.status !== UserStatus.pending) {
      throw coded(
        new BadRequestException('User is not pending approval'),
        ErrorCode.USER_NOT_PENDING,
      );
    }

    const updatedUser = await this.prisma.user.update({
      where: { id },
      data: { status: UserStatus.active },
      select: {
        id: true,
        email: true,
        name: true,
        isAdmin: true,
        status: true,
        createdAt: true,
        updatedAt: true,
      },
    });

    return updatedUser;
  }

  async rejectUser(id: string) {
    const user = await this.prisma.user.findUnique({
      where: { id },
    });

    if (!user) {
      throw coded(
        new NotFoundException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    if (user.status !== UserStatus.pending) {
      throw coded(
        new BadRequestException('User is not pending approval'),
        ErrorCode.USER_NOT_PENDING,
      );
    }

    // Delete the user
    await this.prisma.user.delete({
      where: { id },
    });

    return { message: 'User rejected and deleted successfully' };
  }

  async getOidcSettings() {
    return this.oidcConfigService.getOidcSettings();
  }

  async updateOidcSettings(settings: {
    enabled?: boolean;
    providerName?: string;
    issuerUrl?: string;
    clientId?: string;
    clientSecret?: string;
    clearClientSecret?: boolean;
    disableInternalAuth?: boolean;
    syncSignOut?: boolean;
  }) {
    const { clearClientSecret, ...rest } = settings;
    const toSet = { ...rest };
    if (clearClientSecret) {
      toSet.clientSecret = '';
    }
    await this.oidcConfigService.setOidcSettings(toSet);
    return this.oidcConfigService.getOidcSettings();
  }
}

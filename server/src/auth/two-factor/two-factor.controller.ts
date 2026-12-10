import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Post,
  UseGuards,
} from '@nestjs/common';
import type { User } from 'src/generated/prisma/client';
import { CurrentUser } from '../decorators/current-user.decorator';
import { JwtAuthGuard } from '../jwt-auth.guard';
import { SessionService } from '../sessions/session.service';
import {
  ChallengeDto,
  DisableTotpDto,
  EnableTotpDto,
  EnrollEnableDto,
  LoginTwoFactorDto,
  RegenerateRecoveryCodesDto,
  SetupTotpDto,
} from './dto/two-factor.dto';
import { TotpService } from './totp.service';
import { TwoFactorPolicyService } from './two-factor-policy.service';
import { TwoFactorService } from './two-factor.service';

@Controller('api/auth')
export class TwoFactorController {
  constructor(
    private readonly twoFactor: TwoFactorService,
    private readonly totp: TotpService,
    private readonly policy: TwoFactorPolicyService,
    private readonly sessions: SessionService,
  ) {}

  @Get('capabilities')
  capabilities() {
    return this.policy.capabilities();
  }

  // Signing in: the code step after the password or the provider.

  @HttpCode(HttpStatus.OK)
  @Post('login/2fa')
  async signInWithCode(@Body() dto: LoginTwoFactorDto) {
    const { userId, provider } = await this.twoFactor.completeSignIn(
      dto.challenge,
      { code: dto.code, recoveryCode: dto.recoveryCode },
    );
    return this.sessions.signIn(userId, provider);
  }

  // The enrollment gate, where the enroll challenge stands in for a session.

  @HttpCode(HttpStatus.OK)
  @Post('enroll/totp/setup')
  async enrollSetup(@Body() dto: ChallengeDto) {
    const { userId } = await this.twoFactor.enrollingUser(dto.challenge);
    return this.totp.setupForEnrollment(userId);
  }

  @HttpCode(HttpStatus.OK)
  @Post('enroll/totp/enable')
  async enrollEnable(@Body() dto: EnrollEnableDto) {
    const { userId, provider } = await this.twoFactor.enrollingUser(
      dto.challenge,
    );
    const recoveryCodes = await this.totp.enable(userId, dto.code);
    return {
      recoveryCodes,
      ...(await this.sessions.signIn(userId, provider)),
    };
  }

  // Settings, with a session.

  @UseGuards(JwtAuthGuard)
  @Get('2fa')
  status(@CurrentUser() user: User) {
    return this.twoFactor.status(user.id);
  }

  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @Post('2fa/setup')
  setup(@CurrentUser() user: User, @Body() dto: SetupTotpDto) {
    return this.totp.setup(user.id, dto);
  }

  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @Post('2fa/enable')
  async enable(
    @CurrentUser() user: User,
    @CurrentUser('sessionId') sessionId: string | undefined,
    @Body() dto: EnableTotpDto,
  ) {
    // Read first: turning it on ends every session, this one too.
    const provider = await this.sessions.providerOf(sessionId);
    const recoveryCodes = await this.totp.enable(user.id, dto.code);
    return {
      recoveryCodes,
      ...(await this.sessions.createTokens(user.id, provider)),
    };
  }

  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @Post('2fa/disable')
  async disable(@CurrentUser() user: User, @Body() dto: DisableTotpDto) {
    await this.totp.disable(user.id, dto);
    return { message: 'Two-factor turned off' };
  }

  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @Post('2fa/recovery-codes')
  async regenerateRecoveryCodes(
    @CurrentUser() user: User,
    @Body() dto: RegenerateRecoveryCodesDto,
  ) {
    return {
      recoveryCodes: await this.totp.regenerateRecoveryCodes(user.id, dto),
    };
  }
}

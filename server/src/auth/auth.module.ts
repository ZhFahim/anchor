import { Module } from '@nestjs/common';
import { AuthService } from './auth.service';
import { AuthController } from './auth.controller';
import { PassportModule } from '@nestjs/passport';
import { JwtModule } from '@nestjs/jwt';
import { ConfigModule, type ConfigType } from '@nestjs/config';
import { AuthConfig } from '../config/configuration';
import { ACCESS_TOKEN_TTL } from './constants/auth.constants';
import { JwtStrategy } from './jwt.strategy';
import { TokenResolverService } from './token-resolver.service';
import { AuthGuard } from './auth.guard';
import { SettingsModule } from '../settings/settings.module';
import { PrismaModule } from '../prisma/prisma.module';
import { UserDeletionModule } from '../users/user-deletion.module';
import { SyncModule } from '../sync/sync.module';
import { OidcService } from './oidc/oidc.service';
import { OidcController } from './oidc/oidc.controller';
import { OidcConfigService } from './oidc/oidc-config.service';
import { OidcClientService } from './oidc/oidc-client.service';
import { OidcStateService } from './oidc/oidc-state.service';
import { OidcUserService } from './oidc/oidc-user.service';
import { SessionService } from './sessions/session.service';
import { ChallengeService } from './two-factor/challenge.service';
import { TotpService } from './two-factor/totp.service';
import { TwoFactorCodeService } from './two-factor/two-factor-code.service';
import { TwoFactorController } from './two-factor/two-factor.controller';
import { TwoFactorCryptoService } from './two-factor/two-factor-crypto.service';
import { TwoFactorPolicyService } from './two-factor/two-factor-policy.service';
import { TwoFactorService } from './two-factor/two-factor.service';

@Module({
  imports: [
    PassportModule,
    JwtModule.registerAsync({
      imports: [ConfigModule],
      useFactory: (authConfig: ConfigType<typeof AuthConfig>) => ({
        secret: authConfig.jwtSecret,
        signOptions: { expiresIn: ACCESS_TOKEN_TTL },
      }),
      inject: [AuthConfig.KEY],
    }),
    SettingsModule,
    PrismaModule,
    UserDeletionModule,
    SyncModule,
  ],
  controllers: [AuthController, OidcController, TwoFactorController],
  providers: [
    AuthService,
    JwtStrategy,
    TokenResolverService,
    AuthGuard,
    OidcService,
    OidcConfigService,
    OidcClientService,
    OidcStateService,
    OidcUserService,
    SessionService,
    ChallengeService,
    TwoFactorCryptoService,
    TwoFactorPolicyService,
    TwoFactorCodeService,
    TotpService,
    TwoFactorService,
  ],
  exports: [
    AuthService,
    OidcConfigService,
    JwtModule,
    TokenResolverService,
    AuthGuard,
    SessionService,
    TwoFactorPolicyService,
    TwoFactorService,
  ],
})
export class AuthModule {}

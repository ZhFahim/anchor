import { createHash, randomBytes } from 'crypto';
import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import type { ChallengeKind } from '../../generated/prisma/enums';
import type { ProviderSession } from '../sessions/session.service';
import {
  ENROLL_CHALLENGE_TTL_MS,
  LOGIN_CHALLENGE_TTL_MS,
} from './two-factor.constants';
import { challengeExpired } from './two-factor.errors';

const TTL: Record<ChallengeKind, number> = {
  login_2fa: LOGIN_CHALLENGE_TTL_MS,
  enroll: ENROLL_CHALLENGE_TTL_MS,
};

export interface OpenChallenge {
  id: string;
  userId: string;
  /** The provider sign-in that asked for this step. */
  provider?: ProviderSession;
}

const hashToken = (token: string) =>
  createHash('sha256').update(token).digest('hex');

@Injectable()
export class ChallengeService {
  constructor(private readonly prisma: PrismaService) {}

  async create(
    kind: ChallengeKind,
    userId: string,
    provider?: ProviderSession,
  ): Promise<string> {
    await this.prisma.loginChallenge.deleteMany({
      where: { expiresAt: { lt: new Date() } },
    });
    const token = randomBytes(32).toString('base64url');
    await this.prisma.loginChallenge.create({
      data: {
        tokenHash: hashToken(token),
        kind,
        userId,
        expiresAt: new Date(Date.now() + TTL[kind]),
        providerSid: provider?.sid,
        providerIdToken: provider?.idToken,
      },
    });
    return token;
  }

  /** The open challenge of that kind, or 401 TWO_FACTOR_CHALLENGE_EXPIRED. */
  async find(token: string, kind: ChallengeKind): Promise<OpenChallenge> {
    const row = await this.prisma.loginChallenge.findUnique({
      where: { tokenHash: hashToken(token) },
      select: {
        id: true,
        userId: true,
        kind: true,
        expiresAt: true,
        providerSid: true,
        providerIdToken: true,
      },
    });
    if (!row || row.kind !== kind || row.expiresAt <= new Date()) {
      throw challengeExpired();
    }
    return {
      id: row.id,
      userId: row.userId,
      ...(row.providerIdToken
        ? {
            provider: {
              sid: row.providerSid ?? undefined,
              idToken: row.providerIdToken,
            },
          }
        : {}),
    };
  }

  /** False when another request got there first. */
  async consume(id: string): Promise<boolean> {
    const { count } = await this.prisma.loginChallenge.deleteMany({
      where: { id },
    });
    return count === 1;
  }

  deleteForUser(userId: string, kind: ChallengeKind) {
    return this.prisma.loginChallenge.deleteMany({ where: { userId, kind } });
  }
}

import { describe, expect, it, vi } from "vitest";

vi.mock("@/features/auth/store", () => ({
  getAccessToken: vi.fn(() => null),
  getRefreshToken: vi.fn(() => null),
  setAccessToken: vi.fn(),
  setRefreshToken: vi.fn(),
  clearAccessToken: vi.fn(),
  clearRefreshToken: vi.fn(),
}));

import { englishT as t } from "@/i18n/translate";
import { api } from "@/lib/api/client";
import { errorParamsOf } from "@/lib/api/error-code";
import {
  describeFailure,
  formatRecoveryCode,
  groupSecret,
  isRecoveryCode,
  lastUsedLabel,
  normalizeRecoveryCode,
  recoveryCodesFile,
  registerOutcome,
  retryAfterMinutes,
  signInChallenge,
  signInChallengeOf,
  signInOutcomeOf,
  twoFactorFailure,
} from "./two-factor";

/** The error a call to the server fails with. */
async function failed(status: number, body: object): Promise<Error> {
  const client = api.extend({
    baseUrl: "http://anchor.test",
    fetch: () => Promise.resolve(Response.json(body, { status })),
  });
  try {
    await client.post("api/auth/login");
  } catch (error) {
    return error as Error;
  }
  throw new Error("expected the call to fail");
}

const user = { id: "u1", email: "ada@example.com", name: "Ada" };

/** A sign-in call that the server answers with `status` and `body`. */
const answering = (status: number, body: object) => () =>
  api
    .extend({
      baseUrl: "http://anchor.test",
      fetch: () => Promise.resolve(Response.json(body, { status })),
    })
    .post("api/auth/oidc/exchange")
    .json<{
      access_token?: string;
      refresh_token?: string;
      user: typeof user;
    }>();

describe("signInOutcomeOf", () => {
  it("signs in with the session the server sends", async () => {
    await expect(
      signInOutcomeOf(
        answering(201, { user, access_token: "a", refresh_token: "r" }),
      ),
    ).resolves.toEqual({
      kind: "signedIn",
      session: { user, access_token: "a", refresh_token: "r" },
    });
  });

  it("turns a provider sign-in that needs a code into the code step", async () => {
    await expect(
      signInOutcomeOf(
        answering(401, {
          statusCode: 401,
          code: "TWO_FACTOR_REQUIRED",
          challenge: "after-the-provider",
        }),
      ),
    ).resolves.toEqual({
      kind: "codeRequired",
      challenge: "after-the-provider",
    });
  });

  it("turns one that needs a factor set up into the setup step", async () => {
    await expect(
      signInOutcomeOf(
        answering(403, {
          code: "TWO_FACTOR_SETUP_REQUIRED",
          challenge: "enroll",
          methods: { totp: true },
        }),
      ),
    ).resolves.toEqual({
      kind: "setupRequired",
      challenge: "enroll",
      methods: { totp: true },
    });
  });

  it("lets every other refusal through as an error", async () => {
    await expect(
      signInOutcomeOf(answering(400, { code: "OIDC_LOGIN_CODE_INVALID" })),
    ).rejects.toThrow();
  });
});

describe("signInChallenge", () => {
  it("asks for a code when the server says a code is required", () => {
    expect(
      signInChallenge({ code: "TWO_FACTOR_REQUIRED", challenge: "abc" }),
    ).toEqual({ kind: "codeRequired", challenge: "abc" });
  });

  it("sends a person who has to set up a second step to the setup", () => {
    expect(
      signInChallenge({
        code: "TWO_FACTOR_SETUP_REQUIRED",
        challenge: "enroll",
        methods: { totp: true },
      }),
    ).toEqual({
      kind: "setupRequired",
      challenge: "enroll",
      methods: { totp: true },
    });
  });

  it("offers the app when the methods are missing from the answer", () => {
    expect(
      signInChallenge({ code: "TWO_FACTOR_SETUP_REQUIRED", challenge: "e" }),
    ).toMatchObject({ methods: { totp: true } });
  });

  it("treats a wrong password and a pending account as plain refusals", () => {
    expect(signInChallenge({ code: "INVALID_CREDENTIALS" })).toBeNull();
    expect(signInChallenge({ code: "ACCOUNT_PENDING" })).toBeNull();
    expect(signInChallenge({})).toBeNull();
  });

  it("needs both the code and the challenge", () => {
    expect(signInChallenge({ code: "TWO_FACTOR_REQUIRED" })).toBeNull();
    expect(
      signInChallenge({ code: "INVALID_CREDENTIALS", challenge: "x" }),
    ).toBeNull();
  });

  it("reads the challenge from a failed call", async () => {
    const error = await failed(401, {
      statusCode: 401,
      message: "Two-factor code required",
      code: "TWO_FACTOR_REQUIRED",
      twoFactorRequired: true,
      challenge: "from-the-wire",
    });
    expect(signInChallengeOf(error)).toEqual({
      kind: "codeRequired",
      challenge: "from-the-wire",
    });
    expect(signInChallengeOf(new TypeError("Failed to fetch"))).toBeNull();
  });
});

describe("registerOutcome", () => {
  it("signs in when the server sends tokens", () => {
    expect(
      registerOutcome({ user, access_token: "a", refresh_token: "r" }),
    ).toEqual({
      kind: "signedIn",
      session: { user, access_token: "a", refresh_token: "r" },
    });
  });

  it("keeps a pending account apart from one that has to set up two-factor", () => {
    expect(registerOutcome({ user, message: "Wait for approval" })).toEqual({
      kind: "pending",
      message: "Wait for approval",
    });
    expect(
      registerOutcome({
        user,
        twoFactorSetupRequired: true,
        challenge: "enroll",
        methods: { totp: true },
      }),
    ).toEqual({
      kind: "setupRequired",
      challenge: "enroll",
      methods: { totp: true },
      user,
    });
  });
});

describe("twoFactorFailure", () => {
  it("tells a wrong code from an expired sign-in", async () => {
    expect(
      twoFactorFailure(
        await failed(401, {
          message: "Invalid code",
          code: "TWO_FACTOR_CODE_INVALID",
        }),
      ),
    ).toEqual({ kind: "wrong-code" });
    // The settings and enrolment calls answer a wrong code with a 400.
    expect(
      twoFactorFailure(
        await failed(400, {
          message: "Invalid code",
          code: "TWO_FACTOR_RECOVERY_CODE_INVALID",
        }),
      ),
    ).toEqual({ kind: "wrong-code", recovery: true });
    expect(
      twoFactorFailure(
        await failed(401, {
          message: "Challenge expired",
          code: "TWO_FACTOR_CHALLENGE_EXPIRED",
        }),
      ),
    ).toEqual({ kind: "expired" });
  });

  it("doesn't read the server's English", async () => {
    expect(
      twoFactorFailure(await failed(400, { message: "Invalid code" })),
    ).toEqual({ kind: "other" });
  });

  it("tells the lockout from the ordinary rate limit", async () => {
    expect(
      twoFactorFailure(
        await failed(429, {
          message: "Too many attempts. Try again later.",
          code: "TWO_FACTOR_LOCKED",
          params: { retryAfterSeconds: 600 },
        }),
      ),
    ).toEqual({ kind: "locked", retryAfterSeconds: 600 });
    expect(
      twoFactorFailure(
        await failed(429, { message: "ThrottlerException: Too Many Requests" }),
      ),
    ).toEqual({ kind: "throttled" });
  });

  it("recognises the refusals of the settings calls", async () => {
    const coded = async (code: string) =>
      twoFactorFailure(await failed(403, { code }));
    expect(await coded("CURRENT_PASSWORD_INCORRECT")).toEqual({
      kind: "wrong-password",
    });
    expect(await coded("TWO_FACTOR_REQUIRED_BY_ADMIN")).toEqual({
      kind: "required-by-admin",
    });
    expect(await coded("TWO_FACTOR_CODE_MISSING")).toEqual({
      kind: "current-code-required",
    });
    expect(await coded("TWO_FACTOR_SETUP_NOT_STARTED")).toEqual({
      kind: "setup-not-started",
    });
    expect(await coded("TWO_FACTOR_UNAVAILABLE")).toEqual({
      kind: "unavailable",
    });
  });

  it("blames the connection or the server, not the person", async () => {
    expect(twoFactorFailure(new TypeError("Failed to fetch"))).toEqual({
      kind: "network",
    });
    expect(twoFactorFailure(await failed(502, {}))).toEqual({ kind: "server" });
  });

  it("keeps the wait of the lockout reachable", async () => {
    const error = await failed(429, {
      code: "TWO_FACTOR_LOCKED",
      params: { retryAfterSeconds: 42 },
    });
    expect(errorParamsOf(error).retryAfterSeconds).toBe(42);
  });
});

describe("describeFailure", () => {
  it("says how long a lockout lasts", () => {
    expect(describeFailure(t, { kind: "locked", retryAfterSeconds: 600 })).toBe(
      "Too many wrong codes. Try again in 10 minutes.",
    );
    expect(describeFailure(t, { kind: "locked", retryAfterSeconds: 30 })).toBe(
      "Too many wrong codes. Try again in 1 minute.",
    );
  });

  it("names a recovery code when that is what was entered", () => {
    expect(
      describeFailure(t, { kind: "wrong-code" }, { recovery: true }),
    ).toMatch(/^That recovery code/);
    expect(describeFailure(t, { kind: "wrong-code", recovery: true })).toMatch(
      /^That recovery code/,
    );
    expect(describeFailure(t, { kind: "wrong-code" })).toMatch(
      /Check your app/,
    );
  });
});

describe("retryAfterMinutes", () => {
  it("rounds up so it is never too soon", () => {
    expect(retryAfterMinutes(600)).toBe(10);
    expect(retryAfterMinutes(601)).toBe(11);
    expect(retryAfterMinutes(61)).toBe(2);
    expect(retryAfterMinutes(60)).toBe(1);
    expect(retryAfterMinutes(5)).toBe(1);
    expect(retryAfterMinutes(0)).toBe(1);
  });
});

describe("recovery codes", () => {
  it("normalises like the server: trimmed, lower case, dash optional", () => {
    expect(normalizeRecoveryCode("  K7M2-9XQPA3 ")).toBe("k7m29xqpa3");
    expect(normalizeRecoveryCode("k7m2 9xqpa3")).toBe("k7m29xqpa3");
    expect(normalizeRecoveryCode("k7m2–9xqpa3")).toBe("k7m29xqpa3");
  });

  it("accepts ten characters from the code alphabet only", () => {
    expect(isRecoveryCode("k7m29-xqpa3")).toBe(true);
    expect(isRecoveryCode("K7M29XQPA3")).toBe(true);
    expect(isRecoveryCode("k7m29-xqpa")).toBe(false);
    // 0, 1, i, l and o never appear in a code.
    expect(isRecoveryCode("k7m29-xqpa0")).toBe(false);
    expect(isRecoveryCode("k7m29-xqpal")).toBe(false);
    expect(isRecoveryCode("123456")).toBe(false);
  });

  it("puts the dash back while typing", () => {
    expect(formatRecoveryCode("k7m2")).toBe("k7m2");
    expect(formatRecoveryCode("K7M29X")).toBe("k7m29-x");
    expect(formatRecoveryCode("k7m29xqpa3zz")).toBe("k7m29-xqpa3");
  });

  it("writes the codes to a file one per line", () => {
    const text = recoveryCodesFile(t, ["k7m29-xqpa3", "h3vd4-8nepq"]);
    expect(text).toContain("k7m29-xqpa3\nh3vd4-8nepq\n");
    expect(text.startsWith("Anchor recovery codes")).toBe(true);
  });
});

describe("groupSecret", () => {
  it("groups the key in fours for reading aloud", () => {
    expect(groupSecret("JBSWY3DPEHPK3PXP")).toBe("JBSW Y3DP EHPK 3PXP");
    expect(groupSecret("JBSWY3DPEH")).toBe("JBSW Y3DP EH");
    expect(groupSecret("JBSW Y3DP")).toBe("JBSW Y3DP");
  });
});

describe("lastUsedLabel", () => {
  const now = new Date(2026, 10, 16, 15, 0);

  it("says never for an authenticator that was not used", () => {
    expect(lastUsedLabel(t, "en", null, now)).toBe("Never used");
  });

  it("counts calendar days, not 24-hour spans", () => {
    expect(
      lastUsedLabel(t, "en", new Date(2026, 10, 16, 1, 0).toISOString(), now),
    ).toBe("Last used today");
    expect(
      lastUsedLabel(t, "en", new Date(2026, 10, 15, 23, 0).toISOString(), now),
    ).toBe("Last used yesterday");
    expect(
      lastUsedLabel(t, "en", new Date(2026, 10, 13, 9, 0).toISOString(), now),
    ).toBe("Last used 3 days ago");
  });

  it("gives a date once it is a month back", () => {
    expect(
      lastUsedLabel(t, "en", new Date(2026, 8, 2, 9, 0).toISOString(), now),
    ).toBe("Last used Sep 2, 2026");
  });
});

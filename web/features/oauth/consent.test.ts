import { describe, expect, it, vi } from "vitest";
import { consentRequestOf, fetchConsent } from "./consent";

describe("consentRequestOf", () => {
  it("is ready when the server handed over a consent id", () => {
    expect(consentRequestOf({ consentId: "abc", error: null })).toEqual({
      kind: "ready",
      consentId: "abc",
    });
  });

  it("is expired when the server sent the browser back with the error", () => {
    expect(consentRequestOf({ consentId: null, error: "expired" })).toEqual({
      kind: "expired",
    });
  });

  it("is missing when the address carries no consent id", () => {
    expect(consentRequestOf({ consentId: null, error: null })).toEqual({
      kind: "missing",
    });
  });
});

describe("fetchConsent", () => {
  it("asks the server what the request is about, with the session cookie", async () => {
    const fetchMock = vi.fn().mockResolvedValue(
      new Response(
        JSON.stringify({
          clientName: "Claude Desktop",
          scopes: ["read-write"],
        }),
      ),
    );
    vi.stubGlobal("fetch", fetchMock);

    const details = await fetchConsent("consent-one-two");

    expect(fetchMock).toHaveBeenCalledWith(
      "/api/oauth/consent/consent-one-two",
      expect.objectContaining({ credentials: "same-origin" }),
    );
    expect(details).toEqual({
      clientName: "Claude Desktop",
      canEdit: true,
    });
  });

  it("marks a read-only request as not editable", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue(
        new Response(
          JSON.stringify({
            clientName: "Backup tool",
            scopes: ["read-only"],
          }),
        ),
      ),
    );

    expect(await fetchConsent("abc")).toEqual({
      clientName: "Backup tool",
      canEdit: false,
    });
  });

  it("answers null when the request is gone or expired", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue(new Response("", { status: 400 })),
    );

    expect(await fetchConsent("spent")).toBeNull();
  });

  it("answers null when the body is not the shape it expected", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue(new Response(JSON.stringify({ hello: 1 }))),
    );

    expect(await fetchConsent("abc")).toBeNull();
  });

  it("answers null when the call fails outright", async () => {
    vi.stubGlobal("fetch", vi.fn().mockRejectedValue(new Error("offline")));

    expect(await fetchConsent("abc")).toBeNull();
  });
});

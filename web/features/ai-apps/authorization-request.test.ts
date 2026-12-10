import { describe, expect, it } from "vitest";
import {
  isSafeReturnAddress,
  isWebAddress,
  readAuthorizationRequest,
} from "./authorization-request";

describe("readAuthorizationRequest", () => {
  it("reads the request an app sent", () => {
    const params = new URLSearchParams({
      client_id: "app-1",
      redirect_uri: "http://127.0.0.1:5000/callback",
      response_type: "code",
      code_challenge: "abc",
      code_challenge_method: "S256",
      scope: "notes:read",
      state: "xyz",
      resource: "https://notes.example.com/api/mcp",
    });
    expect(readAuthorizationRequest(params)).toEqual({
      client_id: "app-1",
      redirect_uri: "http://127.0.0.1:5000/callback",
      response_type: "code",
      code_challenge: "abc",
      code_challenge_method: "S256",
      scope: "notes:read",
      state: "xyz",
    });
  });

  it("leaves out what the app did not send", () => {
    const params = new URLSearchParams({
      client_id: "app-1",
      redirect_uri: "cursor://callback",
      scope: "",
    });
    expect(readAuthorizationRequest(params)).toEqual({
      client_id: "app-1",
      redirect_uri: "cursor://callback",
    });
  });

  it("is null without an app or a return address", () => {
    expect(readAuthorizationRequest(new URLSearchParams())).toBeNull();
    expect(
      readAuthorizationRequest(new URLSearchParams({ client_id: "app-1" })),
    ).toBeNull();
    expect(
      readAuthorizationRequest(
        new URLSearchParams({ redirect_uri: "https://app.example.com" }),
      ),
    ).toBeNull();
  });
});

describe("isSafeReturnAddress", () => {
  it.each([
    "https://claude.ai/api/callback?code=1",
    "http://127.0.0.1:5000/callback?code=1",
    "cursor://anysphere.cursor/callback?code=1",
  ])("allows %s", (address) => {
    expect(isSafeReturnAddress(address)).toBe(true);
  });

  it.each([
    "javascript:alert(1)",
    "JAVASCRIPT:alert(1)",
    "data:text/html,hello",
    "file:///etc/passwd",
    "/relative",
    "",
  ])("refuses %s", (address) => {
    expect(isSafeReturnAddress(address)).toBe(false);
  });
});

describe("isWebAddress", () => {
  it("tells a web address from an app link", () => {
    expect(isWebAddress("https://claude.ai/cb")).toBe(true);
    expect(isWebAddress("http://localhost:1/cb")).toBe(true);
    expect(isWebAddress("cursor://cb")).toBe(false);
  });
});

import type english from "../messages/en.json";

type MessageKey = Exclude<keyof typeof english, `@${string}`>;

// A Record over the finished list of keys. Filtering the keys inside the
// mapped type instead makes every lookup walk the whole catalog, and the
// type checker gives up at about 1,100 messages.
export type Messages = Record<MessageKey, string>;

export function withoutNotes(catalog: Record<string, unknown>): Messages {
  return Object.fromEntries(
    Object.entries(catalog).filter(
      ([key, value]) => !key.startsWith("@") && typeof value === "string",
    ),
  ) as Messages;
}

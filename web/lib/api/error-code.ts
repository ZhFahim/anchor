import { HTTPError } from "ky";

type ErrorBody = {
  code?: string;
  params?: Record<string, string | number>;
  fields?: { field: string; rules: string[] }[];
  [extra: string]: unknown;
};

/**
 * The JSON body of a failed call, or an empty object. ky reads it before the
 * error reaches the caller, so it is on `error.data`.
 */
export const errorBodyOf = (error: unknown): ErrorBody =>
  error instanceof HTTPError &&
  typeof error.data === "object" &&
  error.data !== null &&
  !Array.isArray(error.data)
    ? (error.data as ErrorBody)
    : {};

/** The server's name for the error, from server/src/common/errors/error-code.ts. */
export const errorCodeOf = (error: unknown): string | undefined =>
  errorBodyOf(error).code;

export const errorParamsOf = (
  error: unknown,
): Record<string, string | number> => errorBodyOf(error).params ?? {};

export const refusedFieldsOf = (error: unknown): string[] =>
  errorBodyOf(error).fields?.map((field) => field.field) ?? [];

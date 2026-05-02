export type ApiErrorKind =
  | "network"
  | "timeout"
  | "consent_required"
  | "quota"
  | "unauthorized"
  | "not_found"
  | "server"
  | "unknown";

export class ApiError extends Error {
  kind: ApiErrorKind;
  status: number;
  body?: unknown;

  constructor(kind: ApiErrorKind, status: number, message: string, body?: unknown) {
    super(message);
    this.kind = kind;
    this.status = status;
    this.body = body;
  }

  static classify(status: number, body?: any): ApiErrorKind {
    if (status === 0)   return "network";
    if (status === 408) return "timeout";
    if (status === 401) return "unauthorized";
    if (status === 403 && body?.error === "consent_required") return "consent_required";
    if (status === 403) return "unauthorized";
    if (status === 404) return "not_found";
    if (status === 429) return "quota";
    if (status >= 500)  return "server";
    return "unknown";
  }

  static friendly(kind: ApiErrorKind): string {
    switch (kind) {
      case "network":          return "Couldn't reach the server. Check your connection and try again.";
      case "timeout":          return "The AI is taking longer than expected. Try again in a moment.";
      case "consent_required": return "We need your consent before AI can analyze your report.";
      case "quota":            return "We've hit today's AI quota. Please try again later.";
      case "unauthorized":     return "Your session has expired. Please sign in again.";
      case "not_found":        return "We couldn't find that report.";
      case "server":           return "Something went wrong on our end. Please try again.";
      default:                 return "Something went wrong. Please try again.";
    }
  }
}

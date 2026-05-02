import type {
  AnalysisJobDto, AnalysisPayload, ChatMessageDto, ChatReply,
  ConsentStatus, ImageReply, MarkerDetailDto, ReportDetailDto, ReportListItem
} from "@/types/health";
import { ApiError } from "./errors";

const BASE = import.meta.env.VITE_API_URL ?? "";
const USER_EMAIL = import.meta.env.VITE_USER_EMAIL ?? "vaibhav@ekincare.com";

function authHeaders(): Record<string, string> {
  return { "X-User-Email": USER_EMAIL };
}

async function request<T>(path: string, init: RequestInit = {}): Promise<T> {
  let res: Response;
  try {
    res = await fetch(`${BASE}${path}`, {
      ...init,
      headers: {
        "Content-Type": "application/json",
        ...authHeaders(),
        ...(init.headers ?? {})
      }
    });
  } catch (e) {
    throw new ApiError("network", 0, e instanceof Error ? e.message : "Network error");
  }
  const text = await res.text();
  let parsed: any = undefined;
  if (text) { try { parsed = JSON.parse(text); } catch { /* not JSON */ } }
  if (!res.ok) {
    const kind = ApiError.classify(res.status, parsed);
    throw new ApiError(kind, res.status, parsed?.message || res.statusText, parsed);
  }
  return (parsed ?? {}) as T;
}

export const api = {
  // reports
  listReports: () => request<{ reports: ReportListItem[] }>("/api/v1/reports").then(r => r.reports),
  getReport:   (id: number | string) =>
    request<{ report: ReportDetailDto }>(`/api/v1/reports/${id}`).then(r => r.report),

  // analyze (returns either a synchronous result with `analysis` or a job_id)
  analyzeReport: (id: number | string) =>
    request<{ analysis?: AnalysisPayload; job_id?: number; status: string; cached?: boolean }>(
      `/api/v1/reports/${id}/analyze`,
      { method: "POST", body: JSON.stringify({}) }
    ),
  getJob: (jobId: number) =>
    request<{ job: AnalysisJobDto; analysis?: AnalysisPayload }>(`/api/v1/jobs/${jobId}`),

  // chat (non-streaming compat endpoint)
  chat: (id: number | string, userMessage: string) =>
    request<ChatReply>(
      `/api/v1/reports/${id}/chat`,
      { method: "POST", body: JSON.stringify({ user_message: userMessage }) }
    ),
  getChatHistory: (id: number | string) =>
    request<{ messages: Array<ChatMessageDto & { created_at: string }> }>(
      `/api/v1/reports/${id}/chat`
    ).then(r => r.messages),

  // chat image (multipart)
  chatImage: async (id: number | string, file: File, userMessage: string) => {
    const fd = new FormData();
    fd.append("image", file);
    fd.append("user_message", userMessage);
    const res = await fetch(`${BASE}/api/v1/reports/${id}/chat/image`, {
      method: "POST", headers: { ...authHeaders() }, body: fd
    });
    const text = await res.text();
    let parsed: any; try { parsed = JSON.parse(text); } catch { /* */ }
    if (!res.ok) {
      throw new ApiError(ApiError.classify(res.status, parsed), res.status, parsed?.message || res.statusText, parsed);
    }
    return parsed as ImageReply;
  },

  // consent
  getConsent:    () => request<{ ai_analysis: ConsentStatus }>("/api/v1/consents"),
  grantConsent:  () => request<{ granted: boolean; kind: string }>(
    "/api/v1/consents",
    { method: "POST", body: JSON.stringify({ kind: "ai_analysis" }) }
  ),
  revokeConsent: () => request<{ granted: boolean; kind: string }>(
    "/api/v1/consents",
    { method: "DELETE" }
  ),

  // marker detail
  getMarker: (marker: string) => request<MarkerDetailDto>(`/api/v1/markers/${marker}`),

  // streaming chat — returns a reader that emits SSE events
  streamChat: (id: number | string, userMessage: string) => {
    return fetch(`${BASE}/api/v1/reports/${id}/chat/stream`, {
      method: "POST",
      headers: { "Content-Type": "application/json", ...authHeaders() },
      body: JSON.stringify({ user_message: userMessage })
    });
  }
};

export { ApiError };

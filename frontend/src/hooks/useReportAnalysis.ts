import { useCallback, useEffect, useRef, useState } from "react";
import { api, ApiError } from "@/api/client";
import type { AnalysisPayload, ChatMessageDto, ActionItem } from "@/types/health";
import { readSSE } from "@/lib/sse";

type Phase = "idle" | "consent_required" | "loading" | "ready" | "error";

export function useReportAnalysis(reportId: number | string | undefined) {
  const [phase, setPhase] = useState<Phase>("idle");
  const [analysis, setAnalysis] = useState<AnalysisPayload | null>(null);
  const [error, setError] = useState<ApiError | null>(null);

  const [chat, setChat] = useState<ChatMessageDto[]>([]);
  const [chatBusy, setChatBusy] = useState(false);

  const loadedFor = useRef<string | null>(null);

  const load = useCallback(async () => {
    if (!reportId) return;
    const key = String(reportId);
    if (loadedFor.current === key) return;
    loadedFor.current = key;

    setPhase("loading");
    setError(null);

    try {
      // 1. enqueue analyze (or get cached inline)
      const start = await api.analyzeReport(reportId);
      let payload: AnalysisPayload | null = start.analysis ?? null;

      // 2. poll job until completed
      if (!payload && start.job_id) {
        for (let i = 0; i < 30; i++) {
          await new Promise(r => setTimeout(r, 1000));
          const tick = await api.getJob(start.job_id);
          if (tick.job.status === "completed" && tick.analysis) {
            payload = tick.analysis;
            break;
          }
          if (tick.job.status === "failed") {
            throw new ApiError("server", 500, tick.job.error_message || "Analysis failed");
          }
        }
      }
      if (!payload) throw new ApiError("timeout", 408, "Analysis didn't finish in time");

      setAnalysis(payload);

      // 3. load persisted chat history (if any) — otherwise build opener
      const history = await api.getChatHistory(reportId);
      if (history.length > 0) {
        setChat(history.map(m => ({
          role: m.role, content: m.content, suggested_actions: m.suggested_actions
        })));
      } else {
        const opener: ChatMessageDto = {
          role: "assistant",
          content: payload.summary + (payload.questions[0] ? `\n\n${payload.questions[0]}` : ""),
          suggested_actions: payload.actions?.slice(0, 3) ?? []
        };
        setChat([opener]);
      }
      setPhase("ready");
    } catch (e) {
      loadedFor.current = null;
      const apiErr = e instanceof ApiError ? e : new ApiError("unknown", 0, String(e));
      setError(apiErr);
      setPhase(apiErr.kind === "consent_required" ? "consent_required" : "error");
    }
  }, [reportId]);

  useEffect(() => { void load(); }, [load]);

  // Streaming send: appends user msg, then a stub assistant msg whose content
  // we mutate as tokens arrive, then finalises with suggested_actions.
  const sendMessage = useCallback(async (text: string) => {
    if (!reportId || !text.trim() || chatBusy) return;
    const userMsg: ChatMessageDto = { role: "user", content: text.trim() };
    setChat(c => [...c, userMsg, { role: "assistant", content: "" }]);
    setChatBusy(true);

    try {
      const resp = await api.streamChat(reportId, text.trim());
      let acc = "";
      let final: { reply: string; suggested_actions: ActionItem[] } | null = null;

      await readSSE(resp,
        ({ event, data }) => {
          if (event === "token" && data?.delta) {
            acc += data.delta;
            setChat(c => {
              const next = c.slice();
              const last = next[next.length - 1];
              if (last && last.role === "assistant") {
                next[next.length - 1] = { ...last, content: acc };
              }
              return next;
            });
          } else if (event === "done") {
            final = data;
          } else if (event === "error") {
            acc = (acc || "") + `\n\n_${data?.message ?? "Something went wrong"}_`;
          }
        },
        () => {/* network error handled below */}
      );

      // Replace assistant message with the final structured payload.
      setChat(c => {
        const next = c.slice();
        const last = next[next.length - 1];
        if (last && last.role === "assistant") {
          next[next.length - 1] = {
            role: "assistant",
            content: final?.reply ?? acc,
            suggested_actions: final?.suggested_actions ?? []
          };
        }
        return next;
      });
    } catch (e) {
      setChat(c => [...c, {
        role: "assistant",
        content: e instanceof ApiError ? ApiError.friendly(e.kind) : "Couldn't reach the server."
      }]);
    } finally {
      setChatBusy(false);
    }
  }, [reportId, chatBusy]);

  // Image upload: posts multipart, appends user message + assistant reply.
  const sendImage = useCallback(async (file: File, caption: string) => {
    if (!reportId || chatBusy) return;
    const previewUrl = URL.createObjectURL(file);
    setChat(c => [
      ...c,
      { role: "user", content: caption || "[shared a photo]", attachment: { kind: "image", url: previewUrl } }
    ]);
    setChatBusy(true);

    try {
      const r = await api.chatImage(reportId, file, caption);
      setChat(c => [...c, {
        role: "assistant",
        content: r.reply,
        suggested_actions: r.suggested_actions
      }]);
    } catch (e) {
      const friendly = e instanceof ApiError ? ApiError.friendly(e.kind) : "Couldn't process the image.";
      setChat(c => [...c, { role: "assistant", content: friendly }]);
    } finally {
      setChatBusy(false);
    }
  }, [reportId, chatBusy]);

  return {
    phase, analysis, error,
    chat, sendMessage, sendImage, chatBusy,
    reload: load
  };
}

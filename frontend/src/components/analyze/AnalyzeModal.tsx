import { Suspense, lazy, useState } from "react";
import { X, Sparkles, TrendingUp, Loader2 } from "lucide-react";
import { useReportAnalysis } from "@/hooks/useReportAnalysis";
import SummaryCard from "./SummaryCard";
import ChatInterface from "./ChatInterface";
import ConsentPrompt from "./ConsentPrompt";
import ErrorState from "./ErrorState";
import SkeletonLoader from "./SkeletonLoader";

// Recharts is heavy — defer it until after the modal opens.
const GraphPanel = lazy(() => import("./GraphPanel"));

interface Props {
  reportId: string;
  reportName: string;
  onClose: () => void;
}

export default function AnalyzeModal({ reportId, reportName, onClose }: Props) {
  const { phase, analysis, error, chat, sendMessage, sendImage, chatBusy, reload } = useReportAnalysis(reportId);
  // Toggle to retry after consent — re-runs the hook by remounting via key.
  const [bumpKey, setBumpKey] = useState(0);
  void bumpKey; // ref'd by parent re-render via reload()

  return (
    <div className="absolute inset-0 z-40 bg-ek-bg flex flex-col">
      <div className="flex items-center justify-between px-4 pt-12 pb-3 bg-white border-b border-ek-border">
        <div className="flex items-center gap-2">
          <div className="w-8 h-8 rounded-lg bg-brand-50 flex items-center justify-center">
            <Sparkles size={16} className="text-brand-600" />
          </div>
          <div>
            <div className="text-sm font-semibold leading-tight">AI Health Coach</div>
            <div className="text-[11px] text-ek-muted truncate max-w-[230px]">{reportName}</div>
          </div>
        </div>
        <button onClick={onClose} className="w-9 h-9 rounded-full bg-ek-bg flex items-center justify-center">
          <X size={18} />
        </button>
      </div>

      <div className="flex-1 overflow-y-auto px-4 py-4 space-y-4 no-scrollbar">
        {phase === "loading" && <SkeletonLoader />}

        {phase === "consent_required" && (
          <ConsentPrompt
            onGranted={() => { setBumpKey(k => k + 1); reload(); }}
            onCancel={onClose}
          />
        )}

        {phase === "error" && error && (
          <ErrorState error={error} onRetry={() => { setBumpKey(k => k + 1); reload(); }} />
        )}

        {phase === "ready" && analysis && (
          <>
            <SummaryCard summary={analysis.summary} insights={analysis.insights} />

            {analysis.has_trend_data && analysis.trends.length > 0 && (
              <div className="ek-card p-4">
                <div className="font-semibold flex items-center gap-2 mb-2">
                  <TrendingUp size={16} className="text-emerald-600" /> Trends
                </div>
                <ul className="text-sm space-y-1.5 text-ek-ink">
                  {analysis.trends.map((t, i) => <li key={i}>• {t}</li>)}
                </ul>
              </div>
            )}

            <Suspense fallback={
              <div className="ek-card p-4 flex items-center gap-2 text-ek-muted text-sm">
                <Loader2 className="animate-spin" size={14} /> Loading charts…
              </div>
            }>
              <GraphPanel series={analysis.chart_series} />
            </Suspense>

            <ChatInterface
              messages={chat}
              onSend={sendMessage}
              onSendImage={sendImage}
              busy={chatBusy}
            />

            {analysis.guidelines_used && analysis.guidelines_used.length > 0 && (
              <div className="text-[10px] text-ek-muted px-2 leading-relaxed">
                Sources consulted: {analysis.guidelines_used.join(" · ")}
              </div>
            )}

            <div className="text-[10px] text-ek-muted text-center px-2 pt-1">
              This is an AI-generated interpretation of your lab results — not a diagnosis. Please consult a clinician for medical decisions.
            </div>
          </>
        )}
      </div>
    </div>
  );
}

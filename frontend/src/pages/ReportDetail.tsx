import { useEffect, useState } from "react";
import { useNavigate, useParams } from "react-router-dom";
import { ChevronLeft, Loader2, Sparkles, ChevronRight } from "lucide-react";
import { api } from "@/api/client";
import type { ReportDetailDto } from "@/types/health";
import { formatDate, cn } from "@/lib/utils";
import AnalyzeReportButton from "@/components/analyze/AnalyzeReportButton";
import AnalyzeModal from "@/components/analyze/AnalyzeModal";

export default function ReportDetail() {
  const { id } = useParams();
  const nav = useNavigate();
  const [report, setReport] = useState<ReportDetailDto | null>(null);
  const [open, setOpen] = useState(false);

  useEffect(() => {
    if (!id) return;
    api.getReport(id).then(setReport).catch(console.error);
  }, [id]);

  if (!report) {
    return (
      <div className="px-5 pt-12 flex items-center gap-2 text-ek-muted">
        <Loader2 className="animate-spin" size={16} /> Loading report…
      </div>
    );
  }

  return (
    <div className="px-5 pt-12 pb-8">
      <button onClick={() => nav("/health/reports")} className="flex items-center gap-1 text-ek-muted mb-3 text-sm">
        <ChevronLeft size={18} /> Back
      </button>
      <h1 className="text-2xl font-serif font-bold leading-tight">{report.name}</h1>
      <div className="text-sm text-ek-muted mb-5">{formatDate(report.taken_on)} · {report.lab_name ?? "—"}</div>

      <AnalyzeReportButton onClick={() => setOpen(true)} />

      <div className="mt-6 ek-card p-4">
        <div className="font-semibold mb-3 flex items-center gap-2">
          <Sparkles size={16} className="text-brand-600" /> Test results
        </div>
        <div className="divide-y divide-ek-border">
          {report.observations.map(o => (
            <button
              key={o.marker}
              onClick={() => nav(`/health/markers/${o.marker}`)}
              className="w-full py-2.5 flex items-center justify-between text-left active:bg-slate-50 -mx-2 px-2 rounded-lg"
            >
              <div>
                <div className="text-sm font-medium">{o.display_name}</div>
                <div className="text-xs text-ek-muted">
                  Ref: {o.ref_low ?? "—"}–{o.ref_high ?? "—"} {o.unit}
                </div>
              </div>
              <div className="flex items-center gap-2">
                <div className="text-right">
                  <div className={cn(
                    "text-sm font-semibold",
                    o.status === "high" && "text-rose-600",
                    o.status === "low" && "text-amber-600",
                    o.status === "normal" && "text-emerald-600"
                  )}>
                    {o.value} <span className="text-xs font-normal text-ek-muted">{o.unit}</span>
                  </div>
                  <div className="text-[10px] uppercase tracking-wider text-ek-muted">{o.status}</div>
                </div>
                <ChevronRight className="text-ek-muted" size={16} />
              </div>
            </button>
          ))}
        </div>
      </div>

      {open && id && <AnalyzeModal reportId={id} reportName={report.name} onClose={() => setOpen(false)} />}
    </div>
  );
}

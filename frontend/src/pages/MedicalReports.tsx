import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import { ChevronLeft, ChevronRight, FileText, Loader2 } from "lucide-react";
import { api } from "@/api/client";
import type { ReportListItem } from "@/types/health";
import { formatDate } from "@/lib/utils";

export default function MedicalReports() {
  const nav = useNavigate();
  const [reports, setReports] = useState<ReportListItem[] | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    api.listReports().then(setReports).catch(e => setError(e.message));
  }, []);

  return (
    <div className="px-5 pt-12">
      <button onClick={() => nav("/health")} className="flex items-center gap-1 text-ek-muted mb-3 text-sm">
        <ChevronLeft size={18} /> Back
      </button>
      <h1 className="text-3xl font-serif font-bold mb-1">Medical Reports</h1>
      <p className="text-ek-muted mb-6">Your lab reports — tap one to analyze with AI.</p>

      {error && <div className="text-rose-600 text-sm">{error}</div>}
      {!reports && !error && <div className="flex items-center gap-2 text-ek-muted"><Loader2 className="animate-spin" size={16} /> Loading…</div>}

      <div className="space-y-3">
        {reports?.map(r => (
          <button
            key={r.id}
            onClick={() => nav(`/health/reports/${r.id}`)}
            className="ek-card w-full p-4 flex items-center gap-4 text-left active:scale-[0.99] transition-transform"
          >
            <div className="ek-icon-tile bg-brand-50"><FileText className="text-brand-600" size={22} /></div>
            <div className="flex-1">
              <div className="font-semibold">{r.name}</div>
              <div className="text-sm text-ek-muted">{formatDate(r.taken_on)} · {r.lab_name ?? "—"}</div>
              <div className="text-xs mt-1 flex gap-2">
                <span className="px-2 py-0.5 rounded-full bg-slate-100 text-slate-600">{r.observation_count} markers</span>
                {r.abnormal_count > 0 && (
                  <span className="px-2 py-0.5 rounded-full bg-rose-50 text-rose-600">{r.abnormal_count} flagged</span>
                )}
              </div>
            </div>
            <ChevronRight className="text-ek-muted" size={20} />
          </button>
        ))}
      </div>
    </div>
  );
}

import { Suspense, lazy, useEffect, useState } from "react";
import { useNavigate, useParams } from "react-router-dom";
import { ChevronLeft, BookOpen, TrendingUp, Calendar, Loader2 } from "lucide-react";
import { api } from "@/api/client";
import type { MarkerDetailDto } from "@/types/health";
import { formatDate } from "@/lib/utils";

const GraphPanel = lazy(() => import("@/components/analyze/GraphPanel"));

export default function MarkerDetail() {
  const { marker } = useParams();
  const nav = useNavigate();
  const [data, setData] = useState<MarkerDetailDto | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!marker) return;
    api.getMarker(marker).then(setData).catch(e => setError(e.message));
  }, [marker]);

  if (error) return <div className="px-5 pt-12 text-rose-600">{error}</div>;
  if (!data) return (
    <div className="px-5 pt-12 flex items-center gap-2 text-ek-muted">
      <Loader2 className="animate-spin" size={14} /> Loading…
    </div>
  );

  const last = data.history[data.history.length - 1];
  const series = [{
    marker: data.marker,
    display_name: data.display_name,
    unit: last?.unit ?? "",
    ref_low: last?.ref_low ?? null,
    ref_high: last?.ref_high ?? null,
    points: data.history.map(h => ({ date: h.date, value: h.value, status: h.status })),
    forecast: data.forecast ?? undefined
  }];

  return (
    <div className="px-5 pt-12 pb-8">
      <button onClick={() => nav(-1)} className="flex items-center gap-1 text-ek-muted mb-3 text-sm">
        <ChevronLeft size={18} /> Back
      </button>
      <h1 className="text-2xl font-serif font-bold leading-tight">{data.display_name}</h1>
      <p className="text-sm text-ek-muted mb-5 leading-relaxed">{data.what_is_it}</p>

      <Suspense fallback={<div className="ek-card p-4 text-ek-muted text-sm">Loading chart…</div>}>
        <GraphPanel series={series} />
      </Suspense>

      {data.forecast?.eta_in_range && (
        <div className="ek-card p-4 mt-3 flex items-center gap-3">
          <div className="ek-icon-tile bg-emerald-50"><TrendingUp className="text-emerald-600" size={18} /></div>
          <div>
            <div className="text-sm font-semibold">On track</div>
            <div className="text-xs text-ek-muted">
              At your current pace, this should reach the normal range by{" "}
              <span className="text-ek-ink font-medium">{formatDate(data.forecast.eta_in_range)}</span>.
            </div>
          </div>
        </div>
      )}

      <div className="ek-card p-4 mt-3">
        <div className="font-semibold mb-3 flex items-center gap-2">
          <Calendar size={16} className="text-brand-600" /> History
        </div>
        <div className="divide-y divide-ek-border">
          {data.history.map((h, i) => (
            <div key={i} className="py-2 flex items-center justify-between text-sm">
              <span className="text-ek-muted">{formatDate(h.date)}</span>
              <span className={
                h.status === "high" ? "text-rose-600 font-semibold" :
                h.status === "low"  ? "text-amber-600 font-semibold" :
                "text-emerald-600 font-semibold"
              }>{h.value} {h.unit}</span>
            </div>
          ))}
        </div>
      </div>

      {data.guidelines.length > 0 && (
        <div className="ek-card p-4 mt-3">
          <div className="font-semibold mb-2 flex items-center gap-2">
            <BookOpen size={16} className="text-brand-600" /> Guidelines that apply
          </div>
          <div className="space-y-3">
            {data.guidelines.map((g, i) => (
              <div key={i}>
                <div className="text-[11px] uppercase tracking-wide text-brand-600 font-semibold">{g.source}</div>
                <div className="text-xs text-ek-ink leading-relaxed mt-0.5">{g.text}</div>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}

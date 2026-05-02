import { LineChart, Line, ResponsiveContainer, XAxis, YAxis, Tooltip, ReferenceArea } from "recharts";
import { TrendingDown, TrendingUp, Minus } from "lucide-react";
import type { ChartSeries } from "@/types/health";
import { shortDate, formatDate } from "@/lib/utils";

export default function GraphPanel({ series }: { series: ChartSeries[] }) {
  if (!series || series.length === 0) {
    return (
      <div className="ek-card p-4 text-sm text-ek-muted">
        Trend charts appear once you have more than one report.
      </div>
    );
  }
  return (
    <div className="grid grid-cols-1 gap-3">
      {series.map(s => <ChartCard key={s.marker} s={s} />)}
    </div>
  );
}

function ChartCard({ s }: { s: ChartSeries }) {
  const data = s.points.map(p => ({ ...p, label: shortDate(p.date) }));
  const last = s.points[s.points.length - 1];
  const statusColor =
    last.status === "high" ? "#e11d48" :
    last.status === "low"  ? "#d97706" : "#16a34a";

  const f = s.forecast;
  const forecastBadge = f?.flag === "improving" ? { Icon: TrendingDown, label: "Improving", color: "text-emerald-600 bg-emerald-50" }
                      : f?.flag === "worsening" ? { Icon: TrendingUp,   label: "Watch",      color: "text-rose-600 bg-rose-50" }
                      : f?.flag === "in_range"  ? { Icon: Minus,        label: "On track",   color: "text-slate-600 bg-slate-100" }
                      : null;

  return (
    <div className="ek-card p-3">
      <div className="flex items-center justify-between mb-1">
        <div className="flex items-center gap-2">
          <div className="text-sm font-semibold">{s.display_name}</div>
          {forecastBadge && (
            <span className={`text-[10px] px-1.5 py-0.5 rounded-full flex items-center gap-1 ${forecastBadge.color}`}>
              <forecastBadge.Icon size={10} /> {forecastBadge.label}
            </span>
          )}
        </div>
        <div className="text-xs px-2 py-0.5 rounded-full" style={{ background: `${statusColor}1A`, color: statusColor }}>
          {last.value} {s.unit}
        </div>
      </div>
      <div className="text-[10px] text-ek-muted mb-1">
        Ref {s.ref_low ?? "—"}–{s.ref_high ?? "—"} {s.unit}
        {f?.eta_in_range && (
          <> · forecast in range by <span className="text-ek-ink font-medium">{formatDate(f.eta_in_range)}</span></>
        )}
      </div>
      <div className="h-32 -mx-1">
        <ResponsiveContainer width="100%" height="100%">
          <LineChart data={data} margin={{ top: 6, right: 8, left: 0, bottom: 0 }}>
            {s.ref_low != null && s.ref_high != null && (
              <ReferenceArea y1={s.ref_low} y2={s.ref_high} fill="#dcfce7" fillOpacity={0.5} />
            )}
            <XAxis dataKey="label" tick={{ fontSize: 10 }} stroke="#94a3b8" />
            <YAxis tick={{ fontSize: 10 }} stroke="#94a3b8" domain={["auto", "auto"]} width={32} />
            <Tooltip
              contentStyle={{ fontSize: 12, borderRadius: 8, border: "1px solid #e5e7eb" }}
              formatter={(v: number) => [`${v} ${s.unit}`, s.display_name]}
            />
            <Line type="monotone" dataKey="value" stroke={statusColor} strokeWidth={2.4}
                  dot={{ r: 3, fill: statusColor }} activeDot={{ r: 5 }} />
          </LineChart>
        </ResponsiveContainer>
      </div>
    </div>
  );
}

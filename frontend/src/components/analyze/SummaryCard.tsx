import { Sparkles, AlertCircle } from "lucide-react";

export default function SummaryCard({ summary, insights }: { summary: string; insights: string[] }) {
  return (
    <div className="ek-card p-4">
      <div className="flex items-center gap-2 text-brand-600 font-semibold mb-2">
        <Sparkles size={16} /> AI Summary
      </div>
      <p className="text-sm text-ek-ink leading-relaxed">{summary}</p>
      {insights.length > 0 && (
        <ul className="mt-3 space-y-1.5">
          {insights.map((it, i) => (
            <li key={i} className="text-sm text-ek-ink flex items-start gap-2">
              <AlertCircle size={14} className="text-brand-600 mt-0.5 shrink-0" />
              <span>{it}</span>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}

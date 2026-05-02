import { Loader2, Sparkles } from "lucide-react";

export default function SkeletonLoader() {
  return (
    <div className="space-y-3">
      <div className="ek-card p-5 flex flex-col items-center text-center gap-2">
        <div className="w-9 h-9 rounded-full bg-brand-50 flex items-center justify-center">
          <Sparkles className="text-brand-600" size={18} />
        </div>
        <div className="text-sm font-semibold">Reading your report…</div>
        <div className="text-xs text-ek-muted flex items-center gap-1.5">
          <Loader2 className="animate-spin" size={12} /> The AI is grounding its reply in clinical guidelines
        </div>
      </div>
      <div className="ek-card p-4 space-y-2">
        <div className="h-3 w-1/2 rounded bg-slate-100 animate-pulse" />
        <div className="h-3 w-3/4 rounded bg-slate-100 animate-pulse" />
        <div className="h-3 w-5/6 rounded bg-slate-100 animate-pulse" />
      </div>
      <div className="ek-card p-4">
        <div className="h-3 w-1/3 rounded bg-slate-100 animate-pulse mb-2" />
        <div className="h-32 rounded bg-slate-100 animate-pulse" />
      </div>
    </div>
  );
}

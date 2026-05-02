import { Sparkles } from "lucide-react";

export default function AnalyzeReportButton({ onClick }: { onClick: () => void }) {
  return (
    <button
      onClick={onClick}
      className="w-full py-3.5 rounded-2xl bg-gradient-to-r from-brand-600 to-brand-500 text-white font-semibold flex items-center justify-center gap-2 shadow-lg shadow-brand-600/20 active:scale-[0.99] transition-transform"
    >
      <Sparkles size={18} />
      Analyze Report with AI
    </button>
  );
}

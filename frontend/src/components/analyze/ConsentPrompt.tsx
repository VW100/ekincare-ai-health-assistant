import { useState } from "react";
import { ShieldCheck, Loader2 } from "lucide-react";
import { api } from "@/api/client";

interface Props {
  onGranted: () => void;
  onCancel: () => void;
}

export default function ConsentPrompt({ onGranted, onCancel }: Props) {
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState<string | null>(null);

  const grant = async () => {
    setBusy(true); setErr(null);
    try {
      await api.grantConsent();
      onGranted();
    } catch (e) {
      setErr(e instanceof Error ? e.message : "Couldn't save your consent");
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="ek-card p-5 space-y-3">
      <div className="flex items-center gap-2 text-brand-600 font-semibold">
        <ShieldCheck size={18} /> Before we begin
      </div>
      <p className="text-sm text-ek-ink leading-relaxed">
        To analyze your report, we'll send a minimal version of your numerical lab values
        (markers and reference ranges only — no name, ID, or contact details) to our AI
        partner for interpretation.
      </p>
      <ul className="text-xs text-ek-muted space-y-1.5 leading-relaxed pl-1">
        <li>• Used only to generate your summary, trends, and chat replies.</li>
        <li>• Logged with metadata (timestamp, latency, token count) — never raw values.</li>
        <li>• You can revoke consent any time from Settings.</li>
      </ul>
      {err && <div className="text-xs text-rose-600">{err}</div>}
      <div className="flex gap-2 pt-1">
        <button
          onClick={grant}
          disabled={busy}
          className="flex-1 py-2.5 rounded-xl bg-brand-600 text-white font-semibold text-sm disabled:opacity-60 flex items-center justify-center gap-2"
        >
          {busy && <Loader2 className="animate-spin" size={14} />}
          I agree, analyze my report
        </button>
        <button
          onClick={onCancel}
          className="px-4 py-2.5 rounded-xl border border-ek-border text-sm text-ek-muted"
        >
          Not now
        </button>
      </div>
    </div>
  );
}

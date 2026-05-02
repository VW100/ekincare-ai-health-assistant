import { AlertTriangle, RefreshCw, Wifi, Clock, ShieldOff, CloudOff } from "lucide-react";
import type { ApiError } from "@/api/errors";
import { ApiError as ApiErrorClass } from "@/api/errors";

const ICONS = {
  network:          Wifi,
  timeout:          Clock,
  quota:            CloudOff,
  consent_required: ShieldOff,
  unauthorized:     ShieldOff,
  not_found:        AlertTriangle,
  server:           AlertTriangle,
  unknown:          AlertTriangle
} as const;

interface Props {
  error: ApiError;
  onRetry?: () => void;
}

export default function ErrorState({ error, onRetry }: Props) {
  const Icon = ICONS[error.kind] ?? AlertTriangle;
  const friendly = ApiErrorClass.friendly(error.kind);
  const showRetry = onRetry && !["unauthorized", "consent_required", "not_found"].includes(error.kind);

  return (
    <div className="ek-card p-5 flex flex-col items-center text-center gap-2.5">
      <div className="w-12 h-12 rounded-full bg-rose-50 flex items-center justify-center">
        <Icon className="text-rose-500" size={22} />
      </div>
      <div className="font-semibold text-sm">{friendly}</div>
      {error.kind === "quota" && (
        <div className="text-xs text-ek-muted">
          Free-tier quota resets in a minute or two. The chat will still work in offline mode.
        </div>
      )}
      {showRetry && (
        <button
          onClick={onRetry}
          className="mt-1 px-4 py-2 rounded-full bg-brand-600 text-white text-sm font-medium flex items-center gap-1.5"
        >
          <RefreshCw size={14} /> Try again
        </button>
      )}
    </div>
  );
}

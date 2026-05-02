import { ReactNode } from "react";
import { ChevronLeft, CheckCircle2 } from "lucide-react";
import { useNavigate } from "react-router-dom";

interface Props {
  title: string;
  subtitle: string;
  Icon: any;
  iconBg: string;
  iconColor: string;
  bullets: string[];
  primaryCta: string;
  children?: ReactNode;
}

export default function ActionDestination({
  title, subtitle, Icon, iconBg, iconColor, bullets, primaryCta, children
}: Props) {
  const nav = useNavigate();
  return (
    <div className="px-5 pt-12 pb-8">
      <button onClick={() => nav(-1)} className="flex items-center gap-1 text-ek-muted mb-3 text-sm">
        <ChevronLeft size={18} /> Back
      </button>

      <div className="flex items-center gap-3 mb-1">
        <div className={`w-12 h-12 rounded-2xl ${iconBg} flex items-center justify-center`}>
          <Icon className={iconColor} size={22} />
        </div>
        <div>
          <h1 className="text-2xl font-serif font-bold leading-tight">{title}</h1>
          <div className="text-sm text-ek-muted">{subtitle}</div>
        </div>
      </div>

      <div className="ek-card p-4 mt-5">
        <div className="font-semibold text-sm mb-2">What you get</div>
        <ul className="space-y-1.5">
          {bullets.map((b, i) => (
            <li key={i} className="text-sm text-ek-ink flex items-start gap-2">
              <CheckCircle2 size={14} className="text-emerald-600 mt-0.5 shrink-0" />
              <span>{b}</span>
            </li>
          ))}
        </ul>
      </div>

      {children}

      <button
        onClick={() => alert("[demo] Hooks into ekincare booking / programs API")}
        className="w-full mt-5 py-3.5 rounded-2xl bg-brand-600 text-white font-semibold shadow-card active:scale-[0.99] transition-transform"
      >
        {primaryCta}
      </button>

      <div className="text-[10px] text-ek-muted text-center mt-3 px-4">
        This is a demo destination. In production this routes to the real ekincare booking
        flow / wellness path APIs.
      </div>
    </div>
  );
}

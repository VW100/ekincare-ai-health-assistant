import { useNavigate } from "react-router-dom";
import { ChevronRight, FileText, Clipboard, Activity, Stethoscope, TrendingUp, RefreshCw } from "lucide-react";

const items = [
  { key: "reports",       title: "Medical Reports",  desc: "View reports for you and your family", icon: FileText, bg: "bg-brand-50", color: "text-brand-600",  to: "/health/reports" },
  { key: "prescriptions", title: "Prescriptions",    desc: "Manage and order from prescriptions",   icon: Clipboard, bg: "bg-emerald-50", color: "text-emerald-600", to: "#" },
  { key: "profile",       title: "Health Profile",   desc: "Track your health parameters",          icon: Activity, bg: "bg-purple-50", color: "text-purple-600", to: "#" },
  { key: "consults",      title: "Doc Consultations",desc: "View past and upcoming consultations",  icon: Stethoscope, bg: "bg-orange-50", color: "text-orange-500", to: "#" },
  { key: "insights",      title: "Insights",         desc: "View your wellness report and score trends.", icon: TrendingUp, bg: "bg-rose-50", color: "text-rose-500", to: "#" },
  { key: "hra",           title: "Retake HRA",       desc: "Refresh your wellness score with a new assessment.", icon: RefreshCw, bg: "bg-orange-50", color: "text-orange-500", to: "#" }
];

export default function Health() {
  const nav = useNavigate();
  return (
    <div className="px-5 pt-12">
      <h1 className="text-3xl font-serif font-bold mb-1">Health</h1>
      <p className="text-ek-muted mb-6">View all your health data at one place.</p>
      <div className="space-y-3">
        {items.map(it => (
          <button
            key={it.key}
            onClick={() => it.to !== "#" && nav(it.to)}
            className="ek-card w-full p-4 flex items-center gap-4 text-left active:scale-[0.99] transition-transform"
          >
            <div className={`ek-icon-tile ${it.bg}`}><it.icon className={it.color} size={22} /></div>
            <div className="flex-1">
              <div className="font-semibold">{it.title}</div>
              <div className="text-sm text-ek-muted">{it.desc}</div>
            </div>
            <ChevronRight className="text-ek-muted" size={20} />
          </button>
        ))}
      </div>
    </div>
  );
}

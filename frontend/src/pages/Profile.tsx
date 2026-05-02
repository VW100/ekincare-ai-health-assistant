import { Pencil, Wallet, History, Users, BarChart3, Award, Settings, Bell, Watch } from "lucide-react";

const account = [
  { title: "Wallet",         desc: "Balance: ₹0",                 icon: Wallet,   bg: "bg-orange-50",  color: "text-orange-500" },
  { title: "Booking History",desc: "View orders and appointments.",    icon: History,  bg: "bg-emerald-50", color: "text-emerald-600" },
  { title: "Family Members", desc: "Track health of your loved ones.", icon: Users,    bg: "bg-purple-50",  color: "text-purple-600" },
  { title: "Leaderboard",    desc: "View team step rankings.",         icon: BarChart3,bg: "bg-emerald-50", color: "text-emerald-600" },
  { title: "Rewards",        desc: "Earn H Points · 50 available.",    icon: Award,    bg: "bg-orange-50",  color: "text-orange-500" }
];
const app = [
  { title: "Settings",       desc: "Device and app preferences.",         icon: Settings, bg: "bg-slate-100", color: "text-slate-500" },
  { title: "Notifications",  desc: "Manage alerts, reminders, and updates.", icon: Bell, bg: "bg-brand-50",   color: "text-brand-600" },
  { title: "Wearables",      desc: "Connected devices and integrations.",  icon: Watch,    bg: "bg-purple-50",  color: "text-purple-600" }
];

function Row({ icon: Icon, bg, color, title, desc }: { icon: any; bg: string; color: string; title: string; desc: string }) {
  return (
    <div className="ek-card w-full p-4 flex items-center gap-4">
      <div className={`ek-icon-tile ${bg}`}><Icon className={color} size={22} /></div>
      <div className="flex-1">
        <div className="font-semibold">{title}</div>
        <div className="text-sm text-ek-muted">{desc}</div>
      </div>
    </div>
  );
}

export default function Profile() {
  return (
    <div className="px-5 pt-10">
      <div className="flex items-center justify-between mb-4">
        <div className="flex items-center gap-3">
          <div className="w-14 h-14 rounded-full bg-brand-600 text-white font-bold flex items-center justify-center">VW</div>
          <div>
            <div className="font-bold text-lg leading-tight">Vaibhav Wadhwani</div>
            <div className="text-sm text-ek-muted truncate max-w-[180px]">vaibhavwadhwani@ekincare.c…</div>
          </div>
        </div>
        <button className="ek-card px-3 py-1.5 flex items-center gap-1 text-sm">
          <Pencil size={14} /> Edit
        </button>
      </div>

      <div className="text-xs uppercase tracking-wider text-ek-muted mt-6 mb-2">Account</div>
      <div className="space-y-3">{account.map(it => <Row key={it.title} {...it} />)}</div>

      <div className="text-xs uppercase tracking-wider text-ek-muted mt-6 mb-2">App</div>
      <div className="space-y-3">{app.map(it => <Row key={it.title} {...it} />)}</div>
    </div>
  );
}

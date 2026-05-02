import { Bell, MessageSquare, ChevronRight, Stethoscope, Pill, MessageCircle, FlaskConical, Syringe, Heart, MoreHorizontal } from "lucide-react";

const benefits = [
  { label: "Annual Health\nCheckup", tag: "Sponsored", icon: Stethoscope, bg: "bg-brand-50", color: "text-brand-600" },
  { label: "Online\nConsults",       tag: "Sponsored", icon: MessageCircle, bg: "bg-brand-50", color: "text-brand-600" },
  { label: "In-Clinic\nConsults",    tag: "Sponsored", icon: Stethoscope, bg: "bg-orange-50", color: "text-orange-500" },
  { label: "Order\nPharmacy",        tag: "Upto 20% off", icon: Pill, bg: "bg-emerald-50", color: "text-emerald-600" }
];
const more = [
  { icon: FlaskConical, bg: "bg-brand-50", color: "text-brand-600" },
  { icon: Syringe,      bg: "bg-brand-50", color: "text-brand-600" },
  { icon: Heart,        bg: "bg-sky-50",   color: "text-sky-500" },
  { icon: MoreHorizontal, bg: "bg-slate-100", color: "text-slate-500" }
];

export default function Home() {
  return (
    <div className="px-4 pt-12">
      <div className="flex items-center justify-between mb-4">
        <div className="flex items-center gap-2">
          <div className="w-8 h-8 rounded-md bg-brand-600 flex items-center justify-center">
            <span className="text-white font-bold">K</span>
          </div>
          <span className="font-bold text-lg">ekincare<sup className="text-[10px] font-normal">®</sup></span>
        </div>
        <div className="flex gap-2">
          <button className="ek-card w-10 h-10 flex items-center justify-center relative">
            <Bell size={18} />
            <span className="absolute top-2 right-2 w-2 h-2 rounded-full bg-rose-500" />
          </button>
          <button className="ek-card w-10 h-10 flex items-center justify-center">
            <MessageSquare size={18} />
          </button>
        </div>
      </div>

      <div className="rounded-2xl bg-white py-6 px-4 mb-3 text-center relative overflow-hidden">
        <div className="text-brand-700 font-serif italic text-xl">The Big</div>
        <div className="text-brand-700 font-serif font-bold text-4xl">Kare Day</div>
      </div>

      <div className="rounded-2xl bg-emerald-700 text-white p-5 mb-4 text-center">
        <div className="text-yellow-300 font-bold text-2xl">Buy 1 Get 1 Free</div>
        <div className="text-emerald-50 text-sm mt-1">Your Parents deserve a Health Checkup.</div>
        <button className="mt-4 bg-white text-emerald-700 font-semibold px-6 py-2 rounded-full">Explore now</button>
      </div>

      <div className="ek-card p-4 mb-5 flex items-center justify-between">
        <div className="flex-1 pr-3">
          <div className="font-semibold">Your health checkup is pending!</div>
          <div className="text-sm text-ek-muted mt-0.5">Complete your full body health check now</div>
        </div>
        <Stethoscope className="text-brand-500" />
        <ChevronRight className="text-brand-500 ml-1" size={18} />
      </div>

      <div className="ek-card p-4">
        <div className="font-semibold mb-3">Your Health Benefits</div>
        <div className="grid grid-cols-4 gap-3 mb-3">
          {benefits.map((b, i) => (
            <div key={i} className="flex flex-col items-center text-center">
              <div className={`text-[10px] mb-1 px-2 rounded ${b.tag === "Upto 20% off" ? "bg-emerald-50 text-emerald-700" : "bg-emerald-50 text-emerald-700"}`}>{b.tag}</div>
              <div className={`w-12 h-12 rounded-xl ${b.bg} flex items-center justify-center`}>
                <b.icon className={b.color} size={22} />
              </div>
              <div className="text-[11px] mt-1.5 leading-tight whitespace-pre-line">{b.label}</div>
            </div>
          ))}
        </div>
        <div className="grid grid-cols-4 gap-3">
          {more.map((m, i) => (
            <div key={i} className={`w-12 h-12 mx-auto rounded-xl ${m.bg} flex items-center justify-center`}>
              <m.icon className={m.color} size={22} />
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}

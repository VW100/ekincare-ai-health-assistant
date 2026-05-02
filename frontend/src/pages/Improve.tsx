import { ChevronRight, Trophy, Calendar, BarChart3, Users, BookOpen } from "lucide-react";

const items = [
  { title: "Challenges",          desc: "Challenge yourself with simple and fun activities to stay healthy", icon: Trophy,   bg: "bg-brand-50",    color: "text-brand-600" },
  { title: "Events",              desc: "Upcoming wellness events within your company and around you",      icon: Calendar, bg: "bg-emerald-50",  color: "text-emerald-600" },
  { title: "Leaderboard",         desc: "Scoreboard showing steps for you and your colleagues",             icon: BarChart3,bg: "bg-orange-50",   color: "text-orange-500" },
  { title: "Teams",               desc: "Create groups among your colleagues",                              icon: Users,    bg: "bg-purple-50",   color: "text-purple-600" },
  { title: "Recommended Articles",desc: "Wellness articles to help you stay informed",                     icon: BookOpen, bg: "bg-brand-50",    color: "text-brand-600" }
];

export default function Improve() {
  return (
    <div className="px-5 pt-12">
      <h1 className="text-3xl font-serif font-bold mb-1">Improve</h1>
      <p className="text-ek-muted mb-6">Participate in fun challenges and events</p>
      <div className="space-y-3">
        {items.map(it => (
          <div key={it.title} className="ek-card w-full p-4 flex items-center gap-4">
            <div className={`ek-icon-tile ${it.bg}`}><it.icon className={it.color} size={22} /></div>
            <div className="flex-1">
              <div className="font-semibold">{it.title}</div>
              <div className="text-sm text-ek-muted">{it.desc}</div>
            </div>
            <ChevronRight className="text-ek-muted" size={20} />
          </div>
        ))}
      </div>
    </div>
  );
}

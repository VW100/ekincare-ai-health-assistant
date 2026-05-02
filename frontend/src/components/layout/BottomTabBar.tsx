import { Activity, Heart, Home as HomeIcon, User } from "lucide-react";
import { NavLink } from "react-router-dom";
import { cn } from "@/lib/utils";

const tabs = [
  { to: "/home",    label: "Home",    icon: HomeIcon },
  { to: "/health",  label: "Health",  icon: Heart },
  { to: "/improve", label: "Improve", icon: Activity },
  { to: "/profile", label: "Profile", icon: User }
];

export default function BottomTabBar() {
  return (
    <nav className="absolute bottom-0 left-0 right-0 bg-white border-t border-ek-border px-3 py-2 z-20">
      <div className="flex items-center justify-around">
        {tabs.map(({ to, label, icon: Icon }) => (
          <NavLink
            key={to}
            to={to}
            className={({ isActive }) =>
              cn(
                "flex flex-col items-center gap-0.5 px-3 py-1.5 rounded-full transition-colors",
                isActive ? "bg-brand-50 text-brand-600" : "text-ek-muted"
              )
            }
          >
            <Icon size={22} />
            <span className="text-[11px] font-medium">{label}</span>
          </NavLink>
        ))}
      </div>
    </nav>
  );
}

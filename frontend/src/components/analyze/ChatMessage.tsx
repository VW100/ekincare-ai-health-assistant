import { useNavigate } from "react-router-dom";
import { Sparkles, Apple, Activity, Stethoscope, Salad, ChevronRight } from "lucide-react";
import { cn } from "@/lib/utils";
import type { ActionItem } from "@/types/health";

const ACTION_STYLES: Record<ActionItem["type"], { icon: any; color: string; bg: string; route: string }> = {
  diet:         { icon: Apple,       color: "text-emerald-600", bg: "bg-emerald-50",  route: "/actions/diet" },
  exercise:     { icon: Activity,    color: "text-orange-500",  bg: "bg-orange-50",   route: "/actions/walk" },
  consultation: { icon: Stethoscope, color: "text-brand-600",   bg: "bg-brand-50",    route: "/actions/consultation" },
  dietician:    { icon: Salad,       color: "text-purple-600",  bg: "bg-purple-50",   route: "/actions/dietician" }
};

interface Props {
  role: "user" | "assistant";
  content: string;
  suggested_actions?: ActionItem[];
  attachment?: { kind: "image"; url: string };
}

export default function ChatMessage({ role, content, suggested_actions, attachment }: Props) {
  const isUser = role === "user";
  const nav = useNavigate();

  return (
    <div className={cn("flex gap-2", isUser ? "justify-end" : "justify-start")}>
      {!isUser && (
        <div className="w-7 h-7 rounded-full bg-brand-50 flex items-center justify-center shrink-0 mt-0.5">
          <Sparkles size={14} className="text-brand-600" />
        </div>
      )}
      <div className={cn("flex flex-col gap-1.5", isUser ? "items-end" : "items-start", "max-w-[82%]")}>
        {attachment?.kind === "image" && (
          <img src={attachment.url} alt="attached"
               className="rounded-xl max-w-[200px] max-h-[200px] object-cover border border-ek-border" />
        )}
        {(content || !attachment) && (
          <div className={cn(
            "px-3.5 py-2.5 rounded-2xl text-sm leading-relaxed whitespace-pre-line",
            isUser ? "bg-brand-600 text-white rounded-br-sm" : "bg-white border border-ek-border rounded-bl-sm"
          )}>
            {content || (isUser ? "(photo)" : "")}
          </div>
        )}
        {!isUser && suggested_actions && suggested_actions.length > 0 && (
          <div className="flex flex-col gap-1.5 w-full">
            {suggested_actions.map((a, i) => {
              const s = ACTION_STYLES[a.type] ?? ACTION_STYLES.consultation;
              return (
                <button
                  key={i}
                  onClick={() => nav(s.route)}
                  className="bg-white border border-ek-border rounded-xl px-3 py-2 flex items-center gap-2.5 text-left active:scale-[0.99] transition-transform"
                >
                  <div className={`w-8 h-8 rounded-lg ${s.bg} flex items-center justify-center shrink-0`}>
                    <s.icon className={s.color} size={16} />
                  </div>
                  <div className="flex-1 min-w-0">
                    <div className="text-xs text-ek-ink leading-snug">{a.text}</div>
                    <div className="text-xs font-medium text-brand-600 mt-0.5 flex items-center gap-0.5">
                      {a.cta} <ChevronRight size={11} />
                    </div>
                  </div>
                </button>
              );
            })}
          </div>
        )}
      </div>
    </div>
  );
}

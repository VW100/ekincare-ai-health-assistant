import { ReactNode } from "react";
import BottomTabBar from "./BottomTabBar";

export default function AppShell({ children }: { children: ReactNode }) {
  return (
    <div className="min-h-screen w-full flex items-center justify-center py-6 px-2 bg-slate-300">
      <div className="relative w-full max-w-[430px] h-[860px] bg-ek-bg rounded-[36px] shadow-2xl overflow-hidden border-[10px] border-slate-900">
        <div className="absolute top-0 left-1/2 -translate-x-1/2 w-32 h-6 bg-slate-900 rounded-b-2xl z-30" />
        <div className="h-full flex flex-col">
          <div className="flex-1 overflow-y-auto no-scrollbar pb-24">{children}</div>
          <BottomTabBar />
        </div>
      </div>
    </div>
  );
}

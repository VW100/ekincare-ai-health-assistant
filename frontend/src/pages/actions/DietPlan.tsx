import { Apple } from "lucide-react";
import ActionDestination from "./ActionDestination";

export default function DietPlan() {
  return (
    <ActionDestination
      title="Diet plan"
      subtitle="14-day balanced-plate starter"
      Icon={Apple}
      iconBg="bg-emerald-50"
      iconColor="text-emerald-600"
      bullets={[
        "Half-plate vegetables, ¼ protein, ¼ whole grains framework",
        "Indian + continental options for every meal",
        "Auto-adjusts to your flagged lab values (glucose, cholesterol, etc.)",
        "Daily checklist + progress tracking"
      ]}
      primaryCta="Start the 14-day plan"
    />
  );
}

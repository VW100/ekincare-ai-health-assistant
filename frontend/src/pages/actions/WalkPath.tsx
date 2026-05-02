import { Activity } from "lucide-react";
import ActionDestination from "./ActionDestination";

export default function WalkPath() {
  return (
    <ActionDestination
      title="30-day brisk walk path"
      subtitle="Builds to 30 minutes/day"
      Icon={Activity}
      iconBg="bg-orange-50"
      iconColor="text-orange-500"
      bullets={[
        "Gentle ramp from 10 → 30 minutes over 30 days",
        "Best done after lunch — proven to blunt post-meal glucose",
        "Auto-syncs with your wearable if connected",
        "Earn H-points for every completed day"
      ]}
      primaryCta="Start the path"
    />
  );
}

import { Salad } from "lucide-react";
import ActionDestination from "./ActionDestination";

export default function Dietician() {
  return (
    <ActionDestination
      title="Registered dietician"
      subtitle="Personalised nutrition plan"
      Icon={Salad}
      iconBg="bg-purple-50"
      iconColor="text-purple-600"
      bullets={[
        "30-min consult with a registered dietician",
        "Plan tailored to your cuisine and routine",
        "Grocery + recipe suggestions sent to your app",
        "Two follow-ups over 30 days included"
      ]}
      primaryCta="Book a dietician"
    />
  );
}

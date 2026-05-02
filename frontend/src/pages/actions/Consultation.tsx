import { Stethoscope } from "lucide-react";
import ActionDestination from "./ActionDestination";

export default function Consultation() {
  return (
    <ActionDestination
      title="Doctor consultation"
      subtitle="20-minute teleconsult"
      Icon={Stethoscope}
      iconBg="bg-brand-50"
      iconColor="text-brand-600"
      bullets={[
        "Personalised review of your lab values by an MD physician",
        "Tailored next steps for any flagged markers",
        "Prescription if clinically appropriate",
        "Free follow-up within 7 days"
      ]}
      primaryCta="Find a slot today"
    />
  );
}

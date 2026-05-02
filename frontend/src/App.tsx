import { Navigate, Route, Routes } from "react-router-dom";
import AppShell from "@/components/layout/AppShell";
import Home from "@/pages/Home";
import Health from "@/pages/Health";
import Improve from "@/pages/Improve";
import Profile from "@/pages/Profile";
import MedicalReports from "@/pages/MedicalReports";
import ReportDetail from "@/pages/ReportDetail";
import MarkerDetail from "@/pages/MarkerDetail";
import Consultation from "@/pages/actions/Consultation";
import Dietician from "@/pages/actions/Dietician";
import DietPlan from "@/pages/actions/DietPlan";
import WalkPath from "@/pages/actions/WalkPath";

export default function App() {
  return (
    <AppShell>
      <Routes>
        <Route path="/" element={<Navigate to="/home" replace />} />
        <Route path="/home" element={<Home />} />
        <Route path="/health" element={<Health />} />
        <Route path="/improve" element={<Improve />} />
        <Route path="/profile" element={<Profile />} />
        <Route path="/health/reports" element={<MedicalReports />} />
        <Route path="/health/reports/:id" element={<ReportDetail />} />
        <Route path="/health/markers/:marker" element={<MarkerDetail />} />
        <Route path="/actions/consultation" element={<Consultation />} />
        <Route path="/actions/dietician" element={<Dietician />} />
        <Route path="/actions/diet" element={<DietPlan />} />
        <Route path="/actions/walk" element={<WalkPath />} />
        <Route path="*" element={<Navigate to="/home" replace />} />
      </Routes>
    </AppShell>
  );
}

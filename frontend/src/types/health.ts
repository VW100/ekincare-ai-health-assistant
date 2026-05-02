export type ObservationStatus = "normal" | "low" | "high" | "critical";

export interface Observation {
  marker: string;
  display_name: string;
  value: number;
  unit: string;
  status: ObservationStatus;
  ref_low: number | null;
  ref_high: number | null;
}

export interface ReportListItem {
  id: number;
  name: string;
  taken_on: string;
  lab_name: string | null;
  observation_count: number;
  abnormal_count: number;
}

export interface ReportDetailDto {
  id: number;
  name: string;
  taken_on: string;
  lab_name: string | null;
  observations: Observation[];
}

export type ActionType = "diet" | "exercise" | "consultation" | "dietician";

export interface ActionItem {
  type: ActionType;
  text: string;
  cta: string;
}

export interface ChartPoint {
  date: string;
  value: number;
  status: ObservationStatus;
}

export type TrendFlag = "improving" | "worsening" | "stable" | "in_range" | "insufficient";

export interface ForecastInfo {
  flag?: TrendFlag;
  direction?: "rising" | "falling" | "stable";
  eta_in_range?: string | null;
  eta_target?: number | null;
  r_squared?: number;
}

export interface ChartSeries {
  marker: string;
  display_name: string;
  unit: string;
  ref_low: number | null;
  ref_high: number | null;
  points: ChartPoint[];
  forecast?: ForecastInfo;
}

export interface AnalysisPayload {
  summary: string;
  insights: string[];
  trends: string[];
  questions: string[];
  actions: ActionItem[];
  chart_series: ChartSeries[];
  has_trend_data: boolean;
  forecasts?: Record<string, ForecastInfo & { display_name?: string }>;
  guidelines_used?: string[];
}

export interface ChatMessageDto {
  role: "user" | "assistant";
  content: string;
  suggested_actions?: ActionItem[];
  attachment?: { kind: "image"; url: string };
}

export interface ChatReply {
  reply: string;
  follow_up_count: number;
  suggested_actions: ActionItem[];
  guidelines_used?: string[];
}

export interface ImageReply {
  reply: string;
  kind: "meal" | "report" | "unclear";
  observations: string[];
  suggested_actions: ActionItem[];
}

export interface ConsentStatus {
  granted: boolean;
  granted_at?: string | null;
  version?: string | null;
}

export interface AnalysisJobDto {
  id: number;
  status: "pending" | "running" | "completed" | "failed";
  report_id: number;
  error_class: string | null;
  error_message: string | null;
  started_at: string | null;
  finished_at: string | null;
}

export interface MarkerDetailDto {
  marker: string;
  display_name: string;
  what_is_it: string;
  history: Array<{
    date: string; value: number; unit: string; status: ObservationStatus;
    ref_low: number | null; ref_high: number | null;
  }>;
  forecast: (ForecastInfo & { marker?: string; display_name?: string; slope_per_day?: number }) | null;
  guidelines: Array<{ source: string; text: string }>;
}

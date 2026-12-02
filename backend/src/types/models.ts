export type UserRole = 'admin' | 'employee';

export type DayKey =
  | 'monday'
  | 'tuesday'
  | 'wednesday'
  | 'thursday'
  | 'friday'
  | 'saturday'
  | 'sunday';

export type DayType = 'weekday' | 'saturday' | 'sunday' | 'holiday';

export type PunchAction =
  | 'clockIn'
  | 'lunchStart'
  | 'lunchEnd'
  | 'snackStart'
  | 'snackEnd'
  | 'clockOut';

export type RecordStatus = 'open' | 'concluded';

export type RecurrenceType = 'once' | 'weekly' | 'biweekly' | 'monthly';

export type CompensationStatus = 'pending' | 'approved' | 'rejected';

export interface Employee {
  id: string;
  fullName: string;
  username: string;
  passwordHash: string;
  role: UserRole;
  active: boolean;
  monthlySalary: number;
  weeklyHours: number;
  workScheduleId: string | null;
  hasFaceEnrolled: boolean;
  faceDescriptor: number[] | null;
  faceThumbnailBase64?: string | null;
  faceUpdatedAt?: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface DaySchedule {
  enabled: boolean;
  startTime: string | null; // HH:mm
  endTime: string | null; // HH:mm
  lunchMinutes: number;
}

export interface WorkSchedule {
  id: string;
  name: string;
  days: Record<DayKey, DaySchedule>;
  createdAt: string;
  updatedAt: string;
}

export interface ScheduleAssignment {
  id: string;
  employeeId: string;
  workScheduleId: string;
  recurrence: RecurrenceType;
  startDate: string; // YYYY-MM-DD
  endDate: string | null; // YYYY-MM-DD
  notes?: string | null;
  createdAt: string;
}

export interface TimeRecord {
  id: string;
  employeeId: string;
  employeeName: string;
  date: string; // YYYY-MM-DD
  clockIn: string | null; // HH:mm
  lunchStart: string | null;
  lunchEnd: string | null;
  snackStart: string | null;
  snackEnd: string | null;
  clockOut: string | null;
  workedMinutes: number;
  overtimeMinutes: number;
  overtimeValue: number;
  dayType: DayType;
  status: RecordStatus;
  isManual: boolean;
  facialVerified: boolean;
  facialScore: number | null;
  facialLog?: Record<string, { score: number; at: string }> | null;
  notes?: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface CompensationRequest {
  id: string;
  employeeId: string;
  employeeName: string;
  date: string; // YYYY-MM-DD
  hours: number;
  reason: string;
  status: CompensationStatus;
  reviewedBy?: string | null;
  reviewedAt?: string | null;
  createdAt: string;
}

export interface CompanyDayHours {
  enabled: boolean;
  openTime: string | null; // HH:mm
  closeTime: string | null; // HH:mm
}

export interface Holiday {
  id: string;
  name: string;
  date: string; // YYYY-MM-DD
  recurring: boolean;
  scope: 'national' | 'municipal' | 'state';
}

export interface CompanySettings {
  id: string;
  companyName: string;
  facialThreshold: number; // default 65
  weeklyHours: Record<DayKey, CompanyDayHours>;
  holidays: Holiday[];
  updatedAt: string;
}

export interface DatabaseSnapshot {
  employees: Employee[];
  workSchedules: WorkSchedule[];
  scheduleAssignments: ScheduleAssignment[];
  timeRecords: TimeRecord[];
  compensationRequests: CompensationRequest[];
  companySettings: CompanySettings;
}

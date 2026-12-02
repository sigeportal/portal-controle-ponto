import {
  CompanySettings,
  CompensationRequest,
  DayKey,
  DayType,
  Employee,
  Holiday,
  ScheduleAssignment,
  TimeRecord,
  WorkSchedule,
} from '../types/models';

const DAY_KEYS_BY_JS_DAY: DayKey[] = [
  'sunday',
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
];

export function parseTimeToMinutes(time: string | null | undefined): number | null {
  if (!time) return null;
  const trimmed = time.trim();
  if (!trimmed || trimmed === '-') return null;
  const match = /^(\d{1,2}):(\d{2})$/.exec(trimmed);
  if (!match) return null;
  const hours = Number(match[1]);
  const minutes = Number(match[2]);
  if (hours < 0 || hours > 23 || minutes < 0 || minutes > 59) return null;
  return hours * 60 + minutes;
}

export function formatMinutes(totalMinutes: number): string {
  const safe = Math.max(0, Math.round(totalMinutes));
  const h = Math.floor(safe / 60);
  const m = safe % 60;
  return `${h}h ${m}min`;
}

export function parseFormattedMinutes(text: string | null | undefined): number {
  if (!text) return 0;
  const trimmed = text.trim();
  if (!trimmed || trimmed === '-') return 0;
  const match = /(\d+)h\s*(\d+)min/i.exec(trimmed);
  if (!match) return 0;
  return Number(match[1]) * 60 + Number(match[2]);
}

export function getDayKey(dateStr: string): DayKey {
  const [y, m, d] = dateStr.split('-').map(Number);
  const dt = new Date(Date.UTC(y, m - 1, d, 12, 0, 0));
  return DAY_KEYS_BY_JS_DAY[dt.getUTCDay()];
}

export function isHolidayDate(dateStr: string, holidays: Holiday[]): Holiday | null {
  const mmdd = dateStr.slice(5); // MM-DD
  for (const h of holidays) {
    if (h.date === dateStr) return h;
    if (h.recurring && h.date.slice(5) === mmdd) return h;
  }
  return null;
}

export function getDayType(dateStr: string, holidays: Holiday[]): DayType {
  if (isHolidayDate(dateStr, holidays)) return 'holiday';
  const dayKey = getDayKey(dateStr);
  if (dayKey === 'sunday') return 'sunday';
  if (dayKey === 'saturday') return 'saturday';
  return 'weekday';
}

export function doesAssignmentCoverDate(
  assignment: ScheduleAssignment,
  dateStr: string
): boolean {
  if (dateStr < assignment.startDate) return false;
  if (assignment.endDate && dateStr > assignment.endDate) return false;

  if (assignment.recurrence === 'once') {
    return dateStr === assignment.startDate;
  }

  const [sy, sm, sd] = assignment.startDate.split('-').map(Number);
  const [ty, tm, td] = dateStr.split('-').map(Number);
  const startUtc = Date.UTC(sy, sm - 1, sd);
  const targetUtc = Date.UTC(ty, tm - 1, td);
  const diffDays = Math.round((targetUtc - startUtc) / (1000 * 60 * 60 * 24));

  if (diffDays < 0) return false;

  if (assignment.recurrence === 'weekly') {
    return diffDays % 7 === 0;
  }
  if (assignment.recurrence === 'biweekly') {
    return diffDays % 14 === 0;
  }
  if (assignment.recurrence === 'monthly') {
    return sd === td;
  }
  return false;
}

export function resolveScheduleForEmployeeOnDate(
  employee: Employee,
  dateStr: string,
  schedules: WorkSchedule[],
  assignments: ScheduleAssignment[]
): WorkSchedule | null {
  // Check explicit calendar assignment for that date (latest created wins)
  const matchingAssignments = assignments
    .filter((a) => a.employeeId === employee.id && doesAssignmentCoverDate(a, dateStr))
    .sort((a, b) => b.createdAt.localeCompare(a.createdAt));

  for (const a of matchingAssignments) {
    const found = schedules.find((s) => s.id === a.workScheduleId);
    if (found) return found;
  }

  if (employee.workScheduleId) {
    return schedules.find((s) => s.id === employee.workScheduleId) ?? null;
  }

  return null;
}

export function calculateExpectedMinutes(
  dateStr: string,
  dayType: DayType,
  companySettings: CompanySettings,
  schedule: WorkSchedule | null
): number {
  if (dayType === 'holiday' || dayType === 'sunday') {
    return 0;
  }

  const dayKey = getDayKey(dateStr);

  if (schedule) {
    const dayCfg = schedule.days[dayKey];
    if (!dayCfg || !dayCfg.enabled) return 0;
    const start = parseTimeToMinutes(dayCfg.startTime);
    const end = parseTimeToMinutes(dayCfg.endTime);
    if (start === null || end === null || end <= start) return 0;
    return Math.max(0, end - start - (dayCfg.lunchMinutes || 0));
  }

  const companyDay = companySettings.weeklyHours[dayKey];
  if (!companyDay || !companyDay.enabled) return 0;
  const open = parseTimeToMinutes(companyDay.openTime);
  const close = parseTimeToMinutes(companyDay.closeTime);
  if (open === null || close === null || close <= open) return 0;

  if (dayKey === 'saturday') {
    return Math.max(0, close - open);
  }
  return Math.max(0, close - open - 120);
}

export function calculateRates(monthlySalary: number, weeklyHours: number) {
  const normalHourlyRate =
    weeklyHours > 0 && monthlySalary > 0 ? monthlySalary / (weeklyHours * 4.33) : 0;
  return {
    normalHourlyRate,
    overtime50Rate: normalHourlyRate * 1.5,
    overtime100Rate: normalHourlyRate * 2.0,
  };
}

export function calculateOvertimeValue(
  overtimeMinutes: number,
  dayType: DayType,
  monthlySalary: number,
  weeklyHours: number
): number {
  if (overtimeMinutes <= 0 || monthlySalary <= 0 || weeklyHours <= 0) return 0;
  const { overtime50Rate, overtime100Rate } = calculateRates(monthlySalary, weeklyHours);
  const rate = dayType === 'sunday' || dayType === 'holiday' ? overtime100Rate : overtime50Rate;
  return Math.round(((overtimeMinutes / 60) * rate) * 100) / 100;
}

export function calculateWorkedMinutes(input: {
  clockIn: string | null;
  lunchStart: string | null;
  lunchEnd: string | null;
  snackStart: string | null;
  snackEnd: string | null;
  clockOut: string | null;
}): number {
  const cin = parseTimeToMinutes(input.clockIn);
  const cout = parseTimeToMinutes(input.clockOut);
  if (cin === null || cout === null) return 0;

  let gross = cout - cin;
  if (gross < 0) {
    // Overnight shift safety
    gross += 24 * 60;
  }

  const ls = parseTimeToMinutes(input.lunchStart);
  const le = parseTimeToMinutes(input.lunchEnd);
  let lunchDuration = 0;
  if (ls !== null && le !== null && le > ls) {
    lunchDuration = le - ls;
  }

  const ss = parseTimeToMinutes(input.snackStart);
  const se = parseTimeToMinutes(input.snackEnd);
  let snackDuration = 0;
  if (ss !== null && se !== null && se > ss) {
    snackDuration = se - ss;
  }

  return Math.max(0, gross - lunchDuration - snackDuration);
}

export function computeRecordMetrics(params: {
  record: Pick<
    TimeRecord,
    'date' | 'clockIn' | 'lunchStart' | 'lunchEnd' | 'snackStart' | 'snackEnd' | 'clockOut'
  >;
  employee: Employee;
  companySettings: CompanySettings;
  schedules: WorkSchedule[];
  assignments: ScheduleAssignment[];
}): {
  workedMinutes: number;
  overtimeMinutes: number;
  overtimeValue: number;
  dayType: DayType;
  status: 'open' | 'concluded';
} {
  const { record, employee, companySettings, schedules, assignments } = params;
  const dayType = getDayType(record.date, companySettings.holidays);
  const status: 'open' | 'concluded' =
    parseTimeToMinutes(record.clockIn) !== null && parseTimeToMinutes(record.clockOut) !== null
      ? 'concluded'
      : 'open';

  const workedMinutes = calculateWorkedMinutes(record);

  if (status !== 'concluded') {
    return {
      workedMinutes: 0,
      overtimeMinutes: 0,
      overtimeValue: 0,
      dayType,
      status: 'open',
    };
  }

  const schedule = resolveScheduleForEmployeeOnDate(
    employee,
    record.date,
    schedules,
    assignments
  );
  const expectedMinutes = calculateExpectedMinutes(
    record.date,
    dayType,
    companySettings,
    schedule
  );

  const overtimeMinutes = Math.max(0, workedMinutes - expectedMinutes);
  const overtimeValue = calculateOvertimeValue(
    overtimeMinutes,
    dayType,
    employee.monthlySalary,
    employee.weeklyHours
  );

  return {
    workedMinutes,
    overtimeMinutes,
    overtimeValue,
    dayType,
    status,
  };
}

export function calculateBankHoursMinutes(
  records: TimeRecord[],
  compensationRequests: CompensationRequest[],
  employeeId: string
): number {
  const earnedMinutes = records
    .filter((r) => r.employeeId === employeeId && r.status === 'concluded')
    .reduce((sum, r) => sum + (r.overtimeMinutes || 0), 0);

  const usedMinutes = compensationRequests
    .filter((c) => c.employeeId === employeeId && c.status === 'approved')
    .reduce((sum, c) => sum + Math.round((c.hours || 0) * 60), 0);

  return Math.max(0, earnedMinutes - usedMinutes);
}

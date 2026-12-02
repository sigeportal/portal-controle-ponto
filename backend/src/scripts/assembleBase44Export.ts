import fs from 'fs';
import path from 'path';
import bcrypt from 'bcryptjs';
import {
  DatabaseSnapshot,
  Employee,
  TimeRecord,
  WorkSchedule,
} from '../types/models';
import { buildDefaultCompanySettings } from '../utils/defaults';
import {
  calculateOvertimeValue,
  getDayType,
  parseFormattedMinutes,
} from '../services/TimeCalculationService';

type RawTuple = [
  string, // employeeName
  number, // isManual (1|0)
  string, // date DD/MM/YYYY
  string, // clockIn
  string, // lunchStart
  string, // lunchEnd
  string, // snackStart
  string, // snackEnd
  string, // clockOut
  string, // workedText
  string, // overtimeText
  string, // status
  number // facialVerified (1|0)
];

function brDateToIso(brDate: string): string {
  const [dd, mm, yyyy] = brDate.split('/');
  return `${yyyy}-${mm}-${dd}`;
}

function cleanTime(val: string): string | null {
  if (!val || val.trim() === '-') return null;
  return val.trim();
}

export function assembleBase44Snapshot(): DatabaseSnapshot {
  const now = '2026-12-02T16:52:00.000Z';
  const companySettings = buildDefaultCompanySettings();

  const workSchedules: WorkSchedule[] = [
    {
      id: 'sched-escala-caixa',
      name: 'Escala caixa',
      days: {
        monday: { enabled: true, startTime: '08:00', endTime: '18:00', lunchMinutes: 120 },
        tuesday: { enabled: true, startTime: '08:00', endTime: '18:00', lunchMinutes: 120 },
        wednesday: { enabled: true, startTime: '08:00', endTime: '18:00', lunchMinutes: 120 },
        thursday: { enabled: true, startTime: '08:00', endTime: '18:00', lunchMinutes: 120 },
        friday: { enabled: true, startTime: '08:00', endTime: '18:00', lunchMinutes: 120 },
        saturday: { enabled: true, startTime: '08:00', endTime: '12:00', lunchMinutes: 0 },
        sunday: { enabled: false, startTime: null, endTime: null, lunchMinutes: 0 },
      },
      createdAt: now,
      updatedAt: now,
    },
    {
      id: 'sched-comercial',
      name: 'Comercial',
      days: {
        monday: { enabled: true, startTime: '07:00', endTime: '17:00', lunchMinutes: 120 },
        tuesday: { enabled: true, startTime: '07:00', endTime: '17:00', lunchMinutes: 120 },
        wednesday: { enabled: true, startTime: '07:00', endTime: '17:00', lunchMinutes: 120 },
        thursday: { enabled: true, startTime: '07:00', endTime: '17:00', lunchMinutes: 120 },
        friday: { enabled: true, startTime: '07:00', endTime: '17:00', lunchMinutes: 120 },
        saturday: { enabled: true, startTime: '07:00', endTime: '12:00', lunchMinutes: 0 },
        sunday: { enabled: false, startTime: null, endTime: null, lunchMinutes: 0 },
      },
      createdAt: now,
      updatedAt: now,
    },
  ];

  const defaultEmployeeHash = bcrypt.hashSync('1234', 10);
  const adminHash = bcrypt.hashSync('2349', 10);

  const rawEmployees: Array<{
    id: string;
    fullName: string;
    username: string;
    role: 'admin' | 'employee';
    monthlySalary: number;
    weeklyHours: number;
    workScheduleId: string | null;
  }> = [
    { id: 'emp-spherlana', fullName: 'Spherlana', username: 'spherlana', role: 'employee', monthlySalary: 1981, weeklyHours: 42, workScheduleId: null },
    { id: 'emp-mirian', fullName: 'MIRIAN', username: 'mirian', role: 'employee', monthlySalary: 2092, weeklyHours: 42, workScheduleId: null },
    { id: 'emp-erica', fullName: 'ERICA', username: 'erica', role: 'employee', monthlySalary: 2092, weeklyHours: 42, workScheduleId: null },
    { id: 'emp-cintia', fullName: 'Cintia', username: 'cintia', role: 'employee', monthlySalary: 2092, weeklyHours: 42, workScheduleId: null },
    { id: 'emp-ketlin', fullName: 'Ketlin', username: 'ketlin', role: 'employee', monthlySalary: 2092, weeklyHours: 42, workScheduleId: null },
    { id: 'emp-keila', fullName: 'Keila', username: 'keila', role: 'employee', monthlySalary: 2092, weeklyHours: 42, workScheduleId: null },
    { id: 'emp-luzia', fullName: 'Luzia', username: 'luzia', role: 'employee', monthlySalary: 2092, weeklyHours: 42, workScheduleId: null },
    { id: 'emp-gleyce', fullName: 'Gleyce', username: 'gleyce', role: 'employee', monthlySalary: 1981, weeklyHours: 42, workScheduleId: null },
    { id: 'emp-monique', fullName: 'Monique', username: 'monique', role: 'employee', monthlySalary: 2092, weeklyHours: 42, workScheduleId: null },
    { id: 'emp-sonia', fullName: 'Sonia', username: 'sonia', role: 'employee', monthlySalary: 2092, weeklyHours: 42, workScheduleId: null },
    { id: 'emp-rosimeire', fullName: 'Rosimeire', username: 'rosimeire', role: 'employee', monthlySalary: 2092, weeklyHours: 42, workScheduleId: 'sched-comercial' },
    { id: 'emp-admin', fullName: 'admin', username: 'admin', role: 'admin', monthlySalary: 0, weeklyHours: 44, workScheduleId: 'sched-comercial' },
  ];

  // Re-cadastro facial obrigatório na nova arquitetura self-hosted (hasFaceEnrolled: false)
  const employees: Employee[] = rawEmployees.map((item) => ({
    id: item.id,
    fullName: item.fullName,
    username: item.username,
    passwordHash: item.username === 'admin' ? adminHash : defaultEmployeeHash,
    role: item.role,
    active: true,
    monthlySalary: item.monthlySalary,
    weeklyHours: item.weeklyHours,
    workScheduleId: item.workScheduleId,
    hasFaceEnrolled: false,
    faceDescriptor: null,
    faceThumbnailBase64: null,
    faceUpdatedAt: null,
    createdAt: now,
    updatedAt: now,
  }));

  const empByName = new Map<string, Employee>();
  for (const emp of employees) {
    empByName.set(emp.fullName.trim().toLowerCase(), emp);
  }

  const rawRowsPath = path.resolve(process.cwd(), 'data', 'base44_raw_rows.json');
  const rawJson = JSON.parse(fs.readFileSync(rawRowsPath, 'utf-8')) as {
    rows: RawTuple[];
  };

  const timeRecords: TimeRecord[] = rawJson.rows.map((row, idx) => {
    const [
      employeeName,
      isManualNum,
      brDate,
      clockInRaw,
      lunchStartRaw,
      lunchEndRaw,
      snackStartRaw,
      snackEndRaw,
      clockOutRaw,
      workedText,
      overtimeText,
      statusRaw,
      facialVerifiedNum,
    ] = row;

    const isoDate = brDateToIso(brDate);
    const matchedEmp = empByName.get(employeeName.trim().toLowerCase());
    const slug = employeeName.trim().toLowerCase().replace(/[^a-z0-9]+/g, '_');
    const employeeId = matchedEmp ? matchedEmp.id : `historical_${slug}`;

    const workedMinutes = parseFormattedMinutes(workedText);
    const overtimeMinutes = parseFormattedMinutes(overtimeText);
    const dayType = getDayType(isoDate, companySettings.holidays);
    const status = statusRaw === 'Em aberto' ? 'open' : 'concluded';
    const overtimeValue = matchedEmp
      ? calculateOvertimeValue(
          overtimeMinutes,
          dayType,
          matchedEmp.monthlySalary,
          matchedEmp.weeklyHours
        )
      : 0;

    return {
      id: `rec-b44-${String(idx + 1).padStart(4, '0')}`,
      employeeId,
      employeeName,
      date: isoDate,
      clockIn: cleanTime(clockInRaw),
      lunchStart: cleanTime(lunchStartRaw),
      lunchEnd: cleanTime(lunchEndRaw),
      snackStart: cleanTime(snackStartRaw),
      snackEnd: cleanTime(snackEndRaw),
      clockOut: cleanTime(clockOutRaw),
      workedMinutes,
      overtimeMinutes,
      overtimeValue,
      dayType,
      status,
      isManual: isManualNum === 1,
      facialVerified: facialVerifiedNum === 1,
      facialScore: facialVerifiedNum === 1 ? 100 : null,
      facialLog: null,
      notes: isManualNum === 1 ? 'Migrado do Base44 (Manual)' : 'Migrado do Base44',
      createdAt: `${isoDate}T08:00:00.000Z`,
      updatedAt: `${isoDate}T18:00:00.000Z`,
    };
  });

  return {
    employees,
    workSchedules,
    scheduleAssignments: [],
    timeRecords,
    compensationRequests: [],
    companySettings,
  };
}

if (require.main === module) {
  const snapshot = assembleBase44Snapshot();
  const outPath = path.resolve(process.cwd(), 'data', 'base44_migration_data.json');
  fs.writeFileSync(outPath, JSON.stringify(snapshot, null, 2), 'utf-8');
  console.log(
    `Generated ${outPath}: ${snapshot.employees.length} employees, ${snapshot.workSchedules.length} schedules, ${snapshot.timeRecords.length} records.`
  );
}

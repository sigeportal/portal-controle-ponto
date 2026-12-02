import { DayType, Employee, TimeRecord } from '../types/models';
import { formatMinutes } from './TimeCalculationService';

export interface ReportFilter {
  startDate?: string;
  endDate?: string;
  employeeId?: string;
  status?: 'all' | 'open' | 'concluded';
  dayType?: 'all' | DayType;
}

export interface EmployeeReportRow {
  employeeId: string;
  employeeName: string;
  username: string;
  recordsCount: number;
  totalWorkedMinutes: number;
  totalOvertimeMinutes: number;
  totalOvertimeValue: number;
  weekdayMinutes: number;
  saturdayMinutes: number;
  sundayMinutes: number;
  holidayMinutes: number;
  overtimeWeekdayMinutes: number;
  overtimeSaturdayMinutes: number;
  overtimeSundayMinutes: number;
  overtimeHolidayMinutes: number;
}

export interface ReportResult {
  startDate: string;
  endDate: string;
  totalRecords: number;
  totalEmployees: number;
  rows: EmployeeReportRow[];
}

export function filterTimeRecords(
  records: TimeRecord[],
  filter: ReportFilter
): TimeRecord[] {
  return records.filter((r) => {
    if (filter.startDate && r.date < filter.startDate) return false;
    if (filter.endDate && r.date > filter.endDate) return false;
    if (filter.employeeId && filter.employeeId !== 'all' && r.employeeId !== filter.employeeId) {
      return false;
    }
    if (filter.status && filter.status !== 'all' && r.status !== filter.status) {
      return false;
    }
    if (filter.dayType && filter.dayType !== 'all' && r.dayType !== filter.dayType) {
      return false;
    }
    return true;
  });
}

export function buildReport(
  records: TimeRecord[],
  employees: Employee[],
  filter: ReportFilter
): ReportResult {
  const filtered = filterTimeRecords(records, filter);
  const empMap = new Map<string, Employee>();
  for (const e of employees) {
    empMap.set(e.id, e);
  }

  const targetEmployees =
    filter.employeeId && filter.employeeId !== 'all'
      ? employees.filter((e) => e.id === filter.employeeId)
      : employees;

  const rowMap = new Map<string, EmployeeReportRow>();
  for (const emp of targetEmployees) {
    rowMap.set(emp.id, {
      employeeId: emp.id,
      employeeName: emp.fullName,
      username: emp.username,
      recordsCount: 0,
      totalWorkedMinutes: 0,
      totalOvertimeMinutes: 0,
      totalOvertimeValue: 0,
      weekdayMinutes: 0,
      saturdayMinutes: 0,
      sundayMinutes: 0,
      holidayMinutes: 0,
      overtimeWeekdayMinutes: 0,
      overtimeSaturdayMinutes: 0,
      overtimeSundayMinutes: 0,
      overtimeHolidayMinutes: 0,
    });
  }

  for (const rec of filtered) {
    let row = rowMap.get(rec.employeeId);
    if (!row) {
      const emp = empMap.get(rec.employeeId);
      row = {
        employeeId: rec.employeeId,
        employeeName: rec.employeeName,
        username: emp?.username ?? rec.employeeName.toLowerCase(),
        recordsCount: 0,
        totalWorkedMinutes: 0,
        totalOvertimeMinutes: 0,
        totalOvertimeValue: 0,
        weekdayMinutes: 0,
        saturdayMinutes: 0,
        sundayMinutes: 0,
        holidayMinutes: 0,
        overtimeWeekdayMinutes: 0,
        overtimeSaturdayMinutes: 0,
        overtimeSundayMinutes: 0,
        overtimeHolidayMinutes: 0,
      };
      rowMap.set(rec.employeeId, row);
    }

    row.recordsCount += 1;
    row.totalWorkedMinutes += rec.workedMinutes || 0;
    row.totalOvertimeMinutes += rec.overtimeMinutes || 0;
    row.totalOvertimeValue =
      Math.round((row.totalOvertimeValue + (rec.overtimeValue || 0)) * 100) / 100;

    if (rec.dayType === 'weekday') {
      row.weekdayMinutes += rec.workedMinutes || 0;
      row.overtimeWeekdayMinutes += rec.overtimeMinutes || 0;
    } else if (rec.dayType === 'saturday') {
      row.saturdayMinutes += rec.workedMinutes || 0;
      row.overtimeSaturdayMinutes += rec.overtimeMinutes || 0;
    } else if (rec.dayType === 'sunday') {
      row.sundayMinutes += rec.workedMinutes || 0;
      row.overtimeSundayMinutes += rec.overtimeMinutes || 0;
    } else if (rec.dayType === 'holiday') {
      row.holidayMinutes += rec.workedMinutes || 0;
      row.overtimeHolidayMinutes += rec.overtimeMinutes || 0;
    }
  }

  const rows = Array.from(rowMap.values()).sort((a, b) =>
    a.employeeName.localeCompare(b.employeeName, 'pt-BR')
  );

  return {
    startDate: filter.startDate ?? '',
    endDate: filter.endDate ?? '',
    totalRecords: filtered.length,
    totalEmployees: rows.length,
    rows,
  };
}

function csvEscape(value: string | number): string {
  const str = String(value ?? '');
  if (str.includes(',') || str.includes('"') || str.includes('\n')) {
    return `"${str.replace(/"/g, '""')}"`;
  }
  return str;
}

export function buildReportCsv(report: ReportResult): string {
  const header = [
    'Funcionário',
    'Username',
    'Registros',
    'Total Horas',
    'H.E. Total',
    'Valor H.E.',
    'Horas Dias Úteis',
    'Horas Sábado',
    'Horas Domingo',
    'Horas Feriado',
  ].join(',');

  const lines = report.rows.map((r) =>
    [
      csvEscape(r.employeeName),
      csvEscape(r.username),
      r.recordsCount,
      csvEscape(formatMinutes(r.totalWorkedMinutes)),
      csvEscape(formatMinutes(r.totalOvertimeMinutes)),
      csvEscape(`R$ ${r.totalOvertimeValue.toFixed(2)}`),
      csvEscape(formatMinutes(r.weekdayMinutes)),
      csvEscape(formatMinutes(r.saturdayMinutes)),
      csvEscape(formatMinutes(r.sundayMinutes)),
      csvEscape(formatMinutes(r.holidayMinutes)),
    ].join(',')
  );

  return '\uFEFF' + [header, ...lines].join('\r\n');
}

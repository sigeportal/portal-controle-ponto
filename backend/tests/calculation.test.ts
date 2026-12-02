import { describe, expect, it } from 'vitest';
import {
  calculateBankHoursMinutes,
  calculateRates,
  computeRecordMetrics,
  formatMinutes,
} from '../src/services/TimeCalculationService';
import { buildDefaultCompanySettings } from '../src/utils/defaults';
import { Employee } from '../src/types/models';

const baseEmployee: Employee = {
  id: 'emp-test',
  fullName: 'Sonia',
  username: 'sonia',
  passwordHash: 'x',
  role: 'employee',
  active: true,
  monthlySalary: 2092,
  weeklyHours: 42,
  workScheduleId: null,
  hasFaceEnrolled: false,
  faceDescriptor: null,
  createdAt: '2026-01-01T00:00:00Z',
  updatedAt: '2026-01-01T00:00:00Z',
};

describe('TimeCalculationService (paridade Base44)', () => {
  const settings = buildDefaultCompanySettings();

  it('calcula Sonia 01/12/2026 (terça-feira): 8h 30min trabalhado e +0h 30min extra', () => {
    const res = computeRecordMetrics({
      record: {
        date: '2026-12-01',
        clockIn: '09:00',
        lunchStart: '12:30',
        lunchEnd: '14:00',
        snackStart: null,
        snackEnd: null,
        clockOut: '19:00',
      },
      employee: baseEmployee,
      companySettings: settings,
      schedules: [],
      assignments: [],
    });

    expect(res.status).toBe('concluded');
    expect(res.dayType).toBe('weekday');
    expect(formatMinutes(res.workedMinutes)).toBe('8h 30min');
    expect(formatMinutes(res.overtimeMinutes)).toBe('0h 30min');
    expect(res.overtimeValue).toBeCloseTo(8.63, 1);
  });

  it('calcula sábado 28/11/2026 (07:30-15:30): 8h 0min trabalhado e +4h 0min extra', () => {
    const res = computeRecordMetrics({
      record: {
        date: '2026-11-28',
        clockIn: '07:30',
        lunchStart: null,
        lunchEnd: null,
        snackStart: null,
        snackEnd: null,
        clockOut: '15:30',
      },
      employee: baseEmployee,
      companySettings: settings,
      schedules: [],
      assignments: [],
    });

    expect(res.dayType).toBe('saturday');
    expect(formatMinutes(res.workedMinutes)).toBe('8h 0min');
    expect(formatMinutes(res.overtimeMinutes)).toBe('4h 0min');
  });

  it('calcula sábado parcial 28/11/2026 (08:00-11:00): 3h 0min e 0 extra', () => {
    const res = computeRecordMetrics({
      record: {
        date: '2026-11-28',
        clockIn: '08:00',
        lunchStart: null,
        lunchEnd: null,
        snackStart: null,
        snackEnd: null,
        clockOut: '11:00',
      },
      employee: baseEmployee,
      companySettings: settings,
      schedules: [],
      assignments: [],
    });

    expect(formatMinutes(res.workedMinutes)).toBe('3h 0min');
    expect(res.overtimeMinutes).toBe(0);
    expect(res.overtimeValue).toBe(0);
  });

  it('calcula feriado com 100% de acréscimo sobre toda a jornada', () => {
    const res = computeRecordMetrics({
      record: {
        date: '2026-12-25',
        clockIn: '08:00',
        lunchStart: null,
        lunchEnd: null,
        snackStart: null,
        snackEnd: null,
        clockOut: '12:00',
      },
      employee: baseEmployee,
      companySettings: settings,
      schedules: [],
      assignments: [],
    });

    const rates = calculateRates(2092, 42);
    expect(rates.normalHourlyRate).toBeCloseTo(11.5, 2);
    expect(rates.overtime50Rate).toBeCloseTo(17.26, 2);
    expect(rates.overtime100Rate).toBeCloseTo(23.01, 2);

    expect(res.dayType).toBe('holiday');
    expect(res.workedMinutes).toBe(240);
    expect(res.overtimeMinutes).toBe(240);
    expect(res.overtimeValue).toBeCloseTo(4 * rates.overtime100Rate, 1);
  });

  it('abate compensações aprovadas do banco de horas', () => {
    const bank = calculateBankHoursMinutes(
      [
        {
          id: 'r1',
          employeeId: 'emp-1',
          employeeName: 'Ana',
          date: '2026-12-01',
          clockIn: '08:00',
          lunchStart: '12:00',
          lunchEnd: '14:00',
          snackStart: null,
          snackEnd: null,
          clockOut: '20:00',
          workedMinutes: 600,
          overtimeMinutes: 120,
          overtimeValue: 30,
          dayType: 'weekday',
          status: 'concluded',
          isManual: false,
          facialVerified: true,
          facialScore: 90,
          createdAt: '',
          updatedAt: '',
        },
      ],
      [
        {
          id: 'c1',
          employeeId: 'emp-1',
          employeeName: 'Ana',
          date: '2026-12-02',
          hours: 1.5,
          reason: 'Saída antecipada',
          status: 'approved',
          createdAt: '',
        },
      ],
      'emp-1'
    );

    expect(bank).toBe(30);
  });
});

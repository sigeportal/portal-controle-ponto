import { CompanySettings, Holiday } from '../types/models';

export const DEFAULT_BRAZILIAN_HOLIDAYS_2026: Holiday[] = [
  { id: 'hol-01-01', name: 'Confraternização Universal', date: '2026-01-01', recurring: true, scope: 'national' },
  { id: 'hol-04-03', name: 'Sexta-feira Santa', date: '2026-04-03', recurring: false, scope: 'national' },
  { id: 'hol-04-21', name: 'Tiradentes', date: '2026-04-21', recurring: true, scope: 'national' },
  { id: 'hol-05-01', name: 'Dia do Trabalho', date: '2026-05-01', recurring: true, scope: 'national' },
  { id: 'hol-06-04', name: 'Corpus Christi', date: '2026-06-04', recurring: false, scope: 'national' },
  { id: 'hol-09-07', name: 'Independência do Brasil', date: '2026-09-07', recurring: true, scope: 'national' },
  { id: 'hol-10-12', name: 'Nossa Senhora Aparecida', date: '2026-10-12', recurring: true, scope: 'national' },
  { id: 'hol-11-02', name: 'Finados', date: '2026-11-02', recurring: true, scope: 'national' },
  { id: 'hol-11-15', name: 'Proclamação da República', date: '2026-11-15', recurring: true, scope: 'national' },
  { id: 'hol-11-20', name: 'Dia Nacional de Zumbi e da Consciência Negra', date: '2026-11-20', recurring: true, scope: 'national' },
  { id: 'hol-12-25', name: 'Natal', date: '2026-12-25', recurring: true, scope: 'national' },
];

export function buildDefaultCompanySettings(): CompanySettings {
  return {
    id: 'company',
    companyName: 'Inttense',
    facialThreshold: 65,
    weeklyHours: {
      monday: { enabled: true, openTime: '08:00', closeTime: '18:00' },
      tuesday: { enabled: true, openTime: '08:00', closeTime: '18:00' },
      wednesday: { enabled: true, openTime: '08:00', closeTime: '18:00' },
      thursday: { enabled: true, openTime: '08:00', closeTime: '18:00' },
      friday: { enabled: true, openTime: '08:00', closeTime: '18:00' },
      saturday: { enabled: true, openTime: '08:00', closeTime: '12:00' },
      sunday: { enabled: false, openTime: null, closeTime: null },
    },
    holidays: DEFAULT_BRAZILIAN_HOLIDAYS_2026,
    updatedAt: new Date().toISOString(),
  };
}

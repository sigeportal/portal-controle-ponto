import { Router } from 'express';
import { v4 as uuidv4 } from 'uuid';
import { z } from 'zod';
import { DataStore } from '../repositories/DataStore';
import {
  AuthenticatedRequest,
  createAuthMiddleware,
  sanitizeEmployee,
} from '../middleware/auth';
import {
  FaceRecognitionService,
  FaceValidationError,
} from '../services/FaceRecognitionService';
import {
  calculateBankHoursMinutes,
  computeRecordMetrics,
  getDayKey,
  isHolidayDate,
  resolveScheduleForEmployeeOnDate,
} from '../services/TimeCalculationService';
import { PunchAction, TimeRecord } from '../types/models';
import {
  getBrazilDateAndTime,
  getMonthRange,
  getWeekRange,
} from '../utils/dateUtils';

const punchSchema = z.object({
  action: z.enum([
    'clockIn',
    'lunchStart',
    'lunchEnd',
    'snackStart',
    'snackEnd',
    'clockOut',
  ]),
  imageBase64: z.string().min(8, 'Foto facial é obrigatória para registrar o ponto.'),
});

const compensationSchema = z.object({
  date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Data inválida (YYYY-MM-DD).'),
  hours: z.number().positive('Horas deve ser maior que zero.').max(24),
  reason: z.string().trim().min(3, 'Informe o motivo da solicitação.').max(300),
});

function getAvailableActions(todayRecord: TimeRecord | null): PunchAction[] {
  if (!todayRecord) {
    return ['clockIn'];
  }
  if (todayRecord.status === 'concluded') {
    return [];
  }
  if (todayRecord.lunchStart && !todayRecord.lunchEnd) {
    return ['lunchEnd'];
  }
  if (todayRecord.snackStart && !todayRecord.snackEnd) {
    return ['snackEnd'];
  }

  const actions: PunchAction[] = [];
  if (!todayRecord.lunchStart) actions.push('lunchStart');
  if (!todayRecord.snackStart) actions.push('snackStart');
  actions.push('clockOut');
  return actions;
}

export function createMeRoutes(
  store: DataStore,
  faceService: FaceRecognitionService
): Router {
  const router = Router();
  const { requireAuth } = createAuthMiddleware(store);

  router.use(requireAuth);

  router.get('/dashboard', async (req: AuthenticatedRequest, res) => {
    try {
      const user = req.currentUser!;
      const { date: today } = getBrazilDateAndTime();
      const monthStr = today.slice(0, 7);
      const { startDate: monthStart, endDate: monthEnd } = getMonthRange(monthStr);
      const { startDate: weekStart, endDate: weekEnd } = getWeekRange(today);

      const [allRecords, allRequests, settings] = await Promise.all([
        store.listTimeRecords(),
        store.listCompensationRequests(),
        store.getCompanySettings(),
      ]);

      const myRecords = allRecords
        .filter((r) => r.employeeId === user.id)
        .sort((a, b) => {
          const dCmp = b.date.localeCompare(a.date);
          if (dCmp !== 0) return dCmp;
          return b.createdAt.localeCompare(a.createdAt);
        });

      const todayRecord =
        myRecords.find((r) => r.date === today && r.status === 'open') ??
        myRecords.find((r) => r.date === today) ??
        null;

      const todayWorkedMinutes = myRecords
        .filter((r) => r.date === today)
        .reduce((sum, r) => sum + (r.workedMinutes || 0), 0);

      const weekWorkedMinutes = myRecords
        .filter((r) => r.date >= weekStart && r.date <= weekEnd)
        .reduce((sum, r) => sum + (r.workedMinutes || 0), 0);

      const monthRecords = myRecords.filter(
        (r) => r.date >= monthStart && r.date <= monthEnd
      );
      const monthWorkedMinutes = monthRecords.reduce(
        (sum, r) => sum + (r.workedMinutes || 0),
        0
      );
      const monthOvertimeMinutes = monthRecords.reduce(
        (sum, r) => sum + (r.overtimeMinutes || 0),
        0
      );
      const monthOvertimeValue =
        Math.round(
          monthRecords.reduce((sum, r) => sum + (r.overtimeValue || 0), 0) * 100
        ) / 100;

      const myRequests = allRequests
        .filter((c) => c.employeeId === user.id)
        .sort((a, b) => b.createdAt.localeCompare(a.createdAt));

      const bankHoursMinutes = calculateBankHoursMinutes(
        allRecords,
        allRequests,
        user.id
      );

      res.json({
        user: sanitizeEmployee(user),
        companyName: settings.companyName,
        today,
        todayRecord,
        availableActions: getAvailableActions(todayRecord),
        bankHoursMinutes,
        kpis: {
          todayWorkedMinutes,
          weekWorkedMinutes,
          monthWorkedMinutes,
          monthOvertimeMinutes,
          monthOvertimeValue,
        },
        compensationRequests: myRequests,
        recentRecords: myRecords.slice(0, 30),
      });
    } catch (err) {
      console.error('Dashboard error:', err);
      res.status(500).json({ error: 'Erro ao carregar painel do funcionário.' });
    }
  });

  router.post('/punch', async (req: AuthenticatedRequest, res) => {
    try {
      const parsed = punchSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0].message });
        return;
      }

      const user = req.currentUser!;
      if (!user.hasFaceEnrolled || !user.faceDescriptor?.length) {
        res.status(400).json({
          error:
            'Seu rosto ainda não foi cadastrado. Solicite o cadastro ao administrador.',
        });
        return;
      }

      const settings = await store.getCompanySettings();
      const verify = await faceService.verifyAgainstStored(
        parsed.data.imageBase64,
        user.faceDescriptor,
        settings.facialThreshold
      );

      if (!verify.matched) {
        res.status(403).json({
          error: `Reconhecimento facial não confirmado (similaridade ${verify.score}%, mínimo ${settings.facialThreshold}%).`,
          verification: verify,
        });
        return;
      }

      const { date: today, time: nowTime, iso } = getBrazilDateAndTime();
      const [allRecords, schedules, assignments] = await Promise.all([
        store.listTimeRecords(),
        store.listWorkSchedules(),
        store.listScheduleAssignments(),
      ]);

      const todayRecord =
        allRecords.find(
          (r) => r.employeeId === user.id && r.date === today && r.status === 'open'
        ) ??
        allRecords.find((r) => r.employeeId === user.id && r.date === today) ??
        null;

      const allowed = getAvailableActions(todayRecord);
      const action = parsed.data.action;

      if (!allowed.includes(action)) {
        res.status(409).json({
          error: 'Esta ação de ponto não está disponível para o estado atual de hoje.',
          availableActions: allowed,
        });
        return;
      }

      let record: TimeRecord;
      if (action === 'clockIn') {
        record = {
          id: `rec-${uuidv4()}`,
          employeeId: user.id,
          employeeName: user.fullName,
          date: today,
          clockIn: nowTime,
          lunchStart: null,
          lunchEnd: null,
          snackStart: null,
          snackEnd: null,
          clockOut: null,
          workedMinutes: 0,
          overtimeMinutes: 0,
          overtimeValue: 0,
          dayType: 'weekday',
          status: 'open',
          isManual: false,
          facialVerified: true,
          facialScore: verify.score,
          facialLog: {
            [action]: { score: verify.score, at: iso },
          },
          notes: null,
          createdAt: iso,
          updatedAt: iso,
        };
      } else {
        record = {
          ...todayRecord!,
          [action]: nowTime,
          facialVerified: true,
          facialScore: verify.score,
          facialLog: {
            ...(todayRecord!.facialLog ?? {}),
            [action]: { score: verify.score, at: iso },
          },
          updatedAt: iso,
        };
      }

      const metrics = computeRecordMetrics({
        record,
        employee: user,
        companySettings: settings,
        schedules,
        assignments,
      });

      record = { ...record, ...metrics };
      await store.saveTimeRecord(record);

      res.status(action === 'clockIn' ? 201 : 200).json({
        record,
        verification: verify,
        availableActions: getAvailableActions(record),
      });
    } catch (err) {
      if (err instanceof FaceValidationError) {
        res.status(err.statusCode).json({ error: err.message });
        return;
      }
      console.error('Punch error:', err);
      res.status(500).json({ error: 'Erro ao registrar batida de ponto.' });
    }
  });

  router.get('/schedule', async (req: AuthenticatedRequest, res) => {
    try {
      const user = req.currentUser!;
      const { date: today } = getBrazilDateAndTime();
      const month =
        typeof req.query.month === 'string' && /^\d{4}-\d{2}$/.test(req.query.month)
          ? req.query.month
          : today.slice(0, 7);

      const [year, mon] = month.split('-').map(Number);
      const lastDay = new Date(Date.UTC(year, mon, 0)).getUTCDate();

      const [schedules, assignments, settings] = await Promise.all([
        store.listWorkSchedules(),
        store.listScheduleAssignments(),
        store.getCompanySettings(),
      ]);

      const days = [];
      for (let d = 1; d <= lastDay; d++) {
        const dateStr = `${year}-${String(mon).padStart(2, '0')}-${String(d).padStart(2, '0')}`;
        const dayKey = getDayKey(dateStr);
        const holiday = isHolidayDate(dateStr, settings.holidays);
        const schedule = resolveScheduleForEmployeeOnDate(
          user,
          dateStr,
          schedules,
          assignments
        );

        let enabled = false;
        let startTime: string | null = null;
        let endTime: string | null = null;
        let lunchMinutes = 0;

        if (!holiday && schedule) {
          const dayCfg = schedule.days[dayKey];
          enabled = Boolean(dayCfg?.enabled);
          startTime = dayCfg?.startTime ?? null;
          endTime = dayCfg?.endTime ?? null;
          lunchMinutes = dayCfg?.lunchMinutes ?? 0;
        }

        days.push({
          date: dateStr,
          dayKey,
          isHoliday: Boolean(holiday),
          holidayName: holiday?.name ?? null,
          scheduleId: schedule?.id ?? null,
          scheduleName: schedule?.name ?? null,
          enabled,
          startTime,
          endTime,
          lunchMinutes,
        });
      }

      res.json({ month, days });
    } catch (err) {
      console.error('My schedule error:', err);
      res.status(500).json({ error: 'Erro ao carregar minha escala.' });
    }
  });

  router.post('/compensation-requests', async (req: AuthenticatedRequest, res) => {
    try {
      const parsed = compensationSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0].message });
        return;
      }

      const user = req.currentUser!;
      const [allRecords, allRequests] = await Promise.all([
        store.listTimeRecords(),
        store.listCompensationRequests(),
      ]);

      const bankMinutes = calculateBankHoursMinutes(allRecords, allRequests, user.id);
      const requestedMinutes = Math.round(parsed.data.hours * 60);
      if (requestedMinutes > bankMinutes) {
        res.status(400).json({
          error: 'Saldo de banco de horas insuficiente para esta solicitação.',
        });
        return;
      }

      const newRequest = {
        id: `comp-${uuidv4()}`,
        employeeId: user.id,
        employeeName: user.fullName,
        date: parsed.data.date,
        hours: parsed.data.hours,
        reason: parsed.data.reason,
        status: 'pending' as const,
        reviewedBy: null,
        reviewedAt: null,
        createdAt: new Date().toISOString(),
      };

      await store.saveCompensationRequest(newRequest);
      res.status(201).json({ request: newRequest });
    } catch (err) {
      console.error('Compensation request error:', err);
      res.status(500).json({ error: 'Erro ao enviar solicitação de compensação.' });
    }
  });

  return router;
}

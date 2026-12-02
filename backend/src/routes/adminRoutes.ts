import { Router } from 'express';
import bcrypt from 'bcryptjs';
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
  calculateRates,
  computeRecordMetrics,
} from '../services/TimeCalculationService';
import {
  buildReport,
  buildReportCsv,
  filterTimeRecords,
} from '../services/ReportService';
import {
  DayKey,
  DaySchedule,
  Employee,
  ScheduleAssignment,
  TimeRecord,
  WorkSchedule,
} from '../types/models';
import {
  addDaysIso,
  getBrazilDateAndTime,
  getMonthRange,
} from '../utils/dateUtils';

const nullableTime = z
  .string()
  .regex(/^\d{2}:\d{2}$/, 'Horário deve estar no formato HH:mm')
  .nullable()
  .optional();

const manualRecordSchema = z.object({
  adminPassword: z.string().min(1, 'Senha do administrador obrigatória.'),
  employeeId: z.string().min(1, 'Selecione o funcionário.'),
  date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Data inválida.'),
  correctionType: z.enum(['clockInOnly', 'clockOutOnly', 'both']),
  clockIn: nullableTime,
  clockOut: nullableTime,
  lunchStart: nullableTime,
  lunchEnd: nullableTime,
  snackStart: nullableTime,
  snackEnd: nullableTime,
  notes: z.string().max(300).nullable().optional(),
});

const editRecordSchema = z.object({
  clockIn: z.string().regex(/^\d{2}:\d{2}$/, 'Entrada obrigatória (HH:mm).'),
  clockOut: nullableTime,
  lunchStart: nullableTime,
  lunchEnd: nullableTime,
  snackStart: nullableTime,
  snackEnd: nullableTime,
  notes: z.string().max(300).nullable().optional(),
});

const createEmployeeSchema = z.object({
  fullName: z.string().trim().min(2, 'Nome completo obrigatório.'),
  username: z
    .string()
    .trim()
    .min(2, 'Login obrigatório.')
    .transform((v) => v.toLowerCase()),
  password: z.string().min(3, 'Senha deve ter ao menos 3 caracteres.'),
  monthlySalary: z.number().min(0).default(0),
  weeklyHours: z.number().positive().max(80).default(44),
  role: z.enum(['admin', 'employee']).default('employee'),
});

const updateEmployeeSchema = z.object({
  fullName: z.string().trim().min(2),
  username: z
    .string()
    .trim()
    .min(2)
    .transform((v) => v.toLowerCase()),
  password: z.string().optional(),
  role: z.enum(['admin', 'employee']),
  active: z.boolean(),
  monthlySalary: z.number().min(0),
  weeklyHours: z.number().positive().max(80),
});

const dayScheduleSchema = z.object({
  enabled: z.boolean(),
  startTime: nullableTime,
  endTime: nullableTime,
  lunchMinutes: z.number().min(0).max(360).default(60),
});

const scheduleSchema = z.object({
  name: z.string().trim().min(2, 'Nome da escala obrigatório.'),
  days: z.object({
    monday: dayScheduleSchema,
    tuesday: dayScheduleSchema,
    wednesday: dayScheduleSchema,
    thursday: dayScheduleSchema,
    friday: dayScheduleSchema,
    saturday: dayScheduleSchema,
    sunday: dayScheduleSchema,
  }),
});

const assignmentSchema = z.object({
  employeeId: z.string().min(1),
  workScheduleId: z.string().min(1),
  recurrence: z.enum(['once', 'weekly', 'biweekly', 'monthly']),
  startDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  endDate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).nullable().optional(),
  notes: z.string().max(300).nullable().optional(),
});

const copyWeekSchema = z.object({
  sourceWeekMonday: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  targetWeekMonday: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
});

const settingsSchema = z.object({
  companyName: z.string().trim().min(1, 'Nome da empresa obrigatório.'),
  facialThreshold: z.number().min(40).max(95),
  weeklyHours: z.object({
    monday: z.object({ enabled: z.boolean(), openTime: nullableTime, closeTime: nullableTime }),
    tuesday: z.object({ enabled: z.boolean(), openTime: nullableTime, closeTime: nullableTime }),
    wednesday: z.object({ enabled: z.boolean(), openTime: nullableTime, closeTime: nullableTime }),
    thursday: z.object({ enabled: z.boolean(), openTime: nullableTime, closeTime: nullableTime }),
    friday: z.object({ enabled: z.boolean(), openTime: nullableTime, closeTime: nullableTime }),
    saturday: z.object({ enabled: z.boolean(), openTime: nullableTime, closeTime: nullableTime }),
    sunday: z.object({ enabled: z.boolean(), openTime: nullableTime, closeTime: nullableTime }),
  }),
  holidays: z.array(
    z.object({
      id: z.string().min(1),
      name: z.string().trim().min(1),
      date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
      recurring: z.boolean(),
      scope: z.enum(['national', 'municipal', 'state']),
    })
  ),
});

export function createAdminRoutes(
  store: DataStore,
  faceService: FaceRecognitionService
): Router {
  const router = Router();
  const { requireAuth, requireAdmin } = createAuthMiddleware(store);

  router.use(requireAuth, requireAdmin);

  router.get('/overview', async (_req, res) => {
    try {
      const { date: today } = getBrazilDateAndTime();
      const { startDate: monthStart, endDate: monthEnd } = getMonthRange(
        today.slice(0, 7)
      );

      const [employees, records, compRequests] = await Promise.all([
        store.listEmployees(),
        store.listTimeRecords(),
        store.listCompensationRequests(),
      ]);

      const monthRecords = records.filter(
        (r) => r.date >= monthStart && r.date <= monthEnd
      );
      const monthOvertimeMinutes = monthRecords.reduce(
        (sum, r) => sum + (r.overtimeMinutes || 0),
        0
      );
      const monthOvertimeValue =
        Math.round(
          monthRecords.reduce((sum, r) => sum + (r.overtimeValue || 0), 0) * 100
        ) / 100;

      const openTodayCount = records.filter(
        (r) => r.date === today && r.status === 'open'
      ).length;
      const pendingRequestsCount = compRequests.filter(
        (c) => c.status === 'pending'
      ).length;

      res.json({
        totalEmployees: employees.length,
        monthRecordsCount: monthRecords.length,
        monthOvertimeMinutes,
        monthOvertimeValue,
        openTodayCount,
        pendingRequestsCount,
      });
    } catch (err) {
      console.error('Overview error:', err);
      res.status(500).json({ error: 'Erro ao carregar indicadores administrativos.' });
    }
  });

  // --- TIME RECORDS ---
  router.get('/records', async (req, res) => {
    try {
      const records = await store.listTimeRecords();
      const filtered = filterTimeRecords(records, {
        employeeId:
          typeof req.query.employeeId === 'string' ? req.query.employeeId : undefined,
        startDate:
          typeof req.query.startDate === 'string' ? req.query.startDate : undefined,
        endDate:
          typeof req.query.endDate === 'string' ? req.query.endDate : undefined,
        status:
          req.query.status === 'open' || req.query.status === 'concluded'
            ? req.query.status
            : 'all',
      }).sort((a, b) => {
        const dCmp = b.date.localeCompare(a.date);
        if (dCmp !== 0) return dCmp;
        return (b.clockIn ?? '').localeCompare(a.clockIn ?? '');
      });

      res.json({ total: filtered.length, records: filtered });
    } catch (err) {
      console.error('List records error:', err);
      res.status(500).json({ error: 'Erro ao listar registros de ponto.' });
    }
  });

  router.post('/records/manual', async (req: AuthenticatedRequest, res) => {
    try {
      const parsed = manualRecordSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0].message });
        return;
      }

      const data = parsed.data;
      const passwordOk = await bcrypt.compare(
        data.adminPassword,
        req.currentUser!.passwordHash
      );
      if (!passwordOk) {
        res.status(401).json({ error: 'Senha de administrador incorreta.' });
        return;
      }

      const employee = await store.getEmployeeById(data.employeeId);
      if (!employee) {
        res.status(404).json({ error: 'Funcionário não encontrado.' });
        return;
      }

      const [allRecords, settings, schedules, assignments] = await Promise.all([
        store.listTimeRecords(),
        store.getCompanySettings(),
        store.listWorkSchedules(),
        store.listScheduleAssignments(),
      ]);

      const nowIso = new Date().toISOString();
      let existing = allRecords.find(
        (r) => r.employeeId === employee.id && r.date === data.date
      );

      if (data.correctionType === 'clockOutOnly') {
        if (!data.clockOut) {
          res.status(400).json({ error: 'Informe o horário de saída.' });
          return;
        }
        if (!existing) {
          res.status(404).json({
            error:
              'Não há registro aberto nesta data para corrigir apenas a saída.',
          });
          return;
        }
        existing = {
          ...existing,
          clockOut: data.clockOut,
          lunchStart: data.lunchStart ?? existing.lunchStart,
          lunchEnd: data.lunchEnd ?? existing.lunchEnd,
          snackStart: data.snackStart ?? existing.snackStart,
          snackEnd: data.snackEnd ?? existing.snackEnd,
          notes: data.notes ?? existing.notes,
          isManual: true,
          updatedAt: nowIso,
        };
      } else {
        if (!data.clockIn) {
          res.status(400).json({ error: 'Informe o horário de entrada.' });
          return;
        }
        if (data.correctionType === 'both' && !data.clockOut) {
          res.status(400).json({ error: 'Informe o horário de saída.' });
          return;
        }
        existing = {
          id: existing?.id ?? `rec-${uuidv4()}`,
          employeeId: employee.id,
          employeeName: employee.fullName,
          date: data.date,
          clockIn: data.clockIn,
          lunchStart: data.lunchStart ?? null,
          lunchEnd: data.lunchEnd ?? null,
          snackStart: data.snackStart ?? null,
          snackEnd: data.snackEnd ?? null,
          clockOut: data.correctionType === 'both' ? data.clockOut ?? null : null,
          workedMinutes: 0,
          overtimeMinutes: 0,
          overtimeValue: 0,
          dayType: 'weekday',
          status: 'open',
          isManual: true,
          facialVerified: existing?.facialVerified ?? false,
          facialScore: existing?.facialScore ?? null,
          facialLog: existing?.facialLog ?? null,
          notes: data.notes ?? null,
          createdAt: existing?.createdAt ?? nowIso,
          updatedAt: nowIso,
        };
      }

      const metrics = computeRecordMetrics({
        record: existing,
        employee,
        companySettings: settings,
        schedules,
        assignments,
      });

      const saved: TimeRecord = { ...existing, ...metrics };
      await store.saveTimeRecord(saved);
      res.status(201).json({ record: saved });
    } catch (err) {
      console.error('Manual record error:', err);
      res.status(500).json({ error: 'Erro ao salvar registro manual.' });
    }
  });

  router.put('/records/:id', async (req, res) => {
    try {
      const existing = await store.getTimeRecordById(req.params.id);
      if (!existing) {
        res.status(404).json({ error: 'Registro não encontrado.' });
        return;
      }

      const parsed = editRecordSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0].message });
        return;
      }

      const employee =
        (await store.getEmployeeById(existing.employeeId)) ??
        ({
          id: existing.employeeId,
          fullName: existing.employeeName,
          username: existing.employeeName.toLowerCase(),
          passwordHash: '',
          role: 'employee',
          active: true,
          monthlySalary: 0,
          weeklyHours: 44,
          workScheduleId: null,
          hasFaceEnrolled: false,
          faceDescriptor: null,
          createdAt: existing.createdAt,
          updatedAt: existing.updatedAt,
        } satisfies Employee);

      const [settings, schedules, assignments] = await Promise.all([
        store.getCompanySettings(),
        store.listWorkSchedules(),
        store.listScheduleAssignments(),
      ]);

      const updatedBase: TimeRecord = {
        ...existing,
        clockIn: parsed.data.clockIn,
        clockOut: parsed.data.clockOut ?? null,
        lunchStart: parsed.data.lunchStart ?? null,
        lunchEnd: parsed.data.lunchEnd ?? null,
        snackStart: parsed.data.snackStart ?? null,
        snackEnd: parsed.data.snackEnd ?? null,
        notes: parsed.data.notes ?? existing.notes ?? null,
        isManual: true,
        updatedAt: new Date().toISOString(),
      };

      const metrics = computeRecordMetrics({
        record: updatedBase,
        employee,
        companySettings: settings,
        schedules,
        assignments,
      });

      const updated: TimeRecord = { ...updatedBase, ...metrics };
      await store.saveTimeRecord(updated);
      res.json({ record: updated });
    } catch (err) {
      console.error('Update record error:', err);
      res.status(500).json({ error: 'Erro ao atualizar registro.' });
    }
  });

  router.delete('/records/:id', async (req, res) => {
    try {
      const existing = await store.getTimeRecordById(req.params.id);
      if (!existing) {
        res.status(404).json({ error: 'Registro não encontrado.' });
        return;
      }
      await store.deleteTimeRecord(req.params.id);
      res.json({ deleted: true });
    } catch (err) {
      console.error('Delete record error:', err);
      res.status(500).json({ error: 'Erro ao excluir registro.' });
    }
  });

  // --- EMPLOYEES ---
  router.get('/employees', async (_req, res) => {
    try {
      const { date: today } = getBrazilDateAndTime();
      const { startDate: monthStart, endDate: monthEnd } = getMonthRange(
        today.slice(0, 7)
      );

      const [employees, records, schedules] = await Promise.all([
        store.listEmployees(),
        store.listTimeRecords(),
        store.listWorkSchedules(),
      ]);

      const scheduleMap = new Map(schedules.map((s) => [s.id, s.name]));

      const enriched = employees
        .map((emp) => {
          const empMonth = records.filter(
            (r) =>
              r.employeeId === emp.id && r.date >= monthStart && r.date <= monthEnd
          );
          const monthWorkedMinutes = empMonth.reduce(
            (sum, r) => sum + (r.workedMinutes || 0),
            0
          );
          const monthOvertimeMinutes = empMonth.reduce(
            (sum, r) => sum + (r.overtimeMinutes || 0),
            0
          );
          const monthOvertimeValue =
            Math.round(
              empMonth.reduce((sum, r) => sum + (r.overtimeValue || 0), 0) * 100
            ) / 100;
          const rates = calculateRates(emp.monthlySalary, emp.weeklyHours);

          return {
            ...sanitizeEmployee(emp),
            workScheduleName: emp.workScheduleId
              ? scheduleMap.get(emp.workScheduleId) ?? null
              : null,
            monthWorkedMinutes,
            monthOvertimeMinutes,
            monthOvertimeValue,
            rates,
          };
        })
        .sort((a, b) => a.fullName.localeCompare(b.fullName, 'pt-BR'));

      res.json({ employees: enriched });
    } catch (err) {
      console.error('List employees error:', err);
      res.status(500).json({ error: 'Erro ao listar funcionários.' });
    }
  });

  router.post('/employees', async (req, res) => {
    try {
      const parsed = createEmployeeSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0].message });
        return;
      }

      const existing = await store.getEmployeeByUsername(parsed.data.username);
      if (existing) {
        res.status(409).json({ error: 'Este login já está em uso.' });
        return;
      }

      const now = new Date().toISOString();
      const emp: Employee = {
        id: `emp-${uuidv4()}`,
        fullName: parsed.data.fullName,
        username: parsed.data.username,
        passwordHash: await bcrypt.hash(parsed.data.password, 10),
        role: parsed.data.role,
        active: true,
        monthlySalary: parsed.data.monthlySalary,
        weeklyHours: parsed.data.weeklyHours,
        workScheduleId: null,
        hasFaceEnrolled: false,
        faceDescriptor: null,
        faceThumbnailBase64: null,
        faceUpdatedAt: null,
        createdAt: now,
        updatedAt: now,
      };

      await store.saveEmployee(emp);
      res.status(201).json({ employee: sanitizeEmployee(emp) });
    } catch (err) {
      console.error('Create employee error:', err);
      res.status(500).json({ error: 'Erro ao cadastrar funcionário.' });
    }
  });

  router.put('/employees/:id', async (req, res) => {
    try {
      const existing = await store.getEmployeeById(req.params.id);
      if (!existing) {
        res.status(404).json({ error: 'Funcionário não encontrado.' });
        return;
      }

      const parsed = updateEmployeeSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0].message });
        return;
      }

      if (parsed.data.username !== existing.username) {
        const collision = await store.getEmployeeByUsername(parsed.data.username);
        if (collision && collision.id !== existing.id) {
          res.status(409).json({ error: 'Este login já está em uso.' });
          return;
        }
      }

      const passwordHash =
        parsed.data.password && parsed.data.password.trim().length > 0
          ? await bcrypt.hash(parsed.data.password.trim(), 10)
          : existing.passwordHash;

      const updated: Employee = {
        ...existing,
        fullName: parsed.data.fullName,
        username: parsed.data.username,
        passwordHash,
        role: parsed.data.role,
        active: parsed.data.active,
        monthlySalary: parsed.data.monthlySalary,
        weeklyHours: parsed.data.weeklyHours,
        updatedAt: new Date().toISOString(),
      };

      await store.saveEmployee(updated);
      res.json({ employee: sanitizeEmployee(updated) });
    } catch (err) {
      console.error('Update employee error:', err);
      res.status(500).json({ error: 'Erro ao atualizar funcionário.' });
    }
  });

  router.put('/employees/:id/schedule', async (req, res) => {
    try {
      const existing = await store.getEmployeeById(req.params.id);
      if (!existing) {
        res.status(404).json({ error: 'Funcionário não encontrado.' });
        return;
      }

      const workScheduleId =
        typeof req.body.workScheduleId === 'string' &&
        req.body.workScheduleId.trim().length > 0
          ? req.body.workScheduleId.trim()
          : null;

      if (workScheduleId) {
        const sched = await store.getWorkScheduleById(workScheduleId);
        if (!sched) {
          res.status(404).json({ error: 'Horário de trabalho não encontrado.' });
          return;
        }
      }

      const updated: Employee = {
        ...existing,
        workScheduleId,
        updatedAt: new Date().toISOString(),
      };
      await store.saveEmployee(updated);
      res.json({ employee: sanitizeEmployee(updated) });
    } catch (err) {
      console.error('Assign schedule error:', err);
      res.status(500).json({ error: 'Erro ao atribuir horário.' });
    }
  });

  router.post('/employees/:id/face', async (req, res) => {
    try {
      const existing = await store.getEmployeeById(req.params.id);
      if (!existing) {
        res.status(404).json({ error: 'Funcionário não encontrado.' });
        return;
      }

      const imageBase64 = String(req.body?.imageBase64 ?? '');
      const thumbnailBase64 =
        typeof req.body?.thumbnailBase64 === 'string' &&
        req.body.thumbnailBase64.length < 30000
          ? req.body.thumbnailBase64
          : null;

      const extracted = await faceService.extractDescriptor(imageBase64);
      const now = new Date().toISOString();

      const updated: Employee = {
        ...existing,
        hasFaceEnrolled: true,
        faceDescriptor: extracted.descriptor,
        faceThumbnailBase64: thumbnailBase64,
        faceUpdatedAt: now,
        updatedAt: now,
      };

      await store.saveEmployee(updated);
      res.json({
        employee: sanitizeEmployee(updated),
        detectionScore: extracted.detectionScore,
      });
    } catch (err) {
      if (err instanceof FaceValidationError) {
        res.status(err.statusCode).json({ error: err.message });
        return;
      }
      console.error('Enroll face error:', err);
      res.status(500).json({ error: 'Erro ao cadastrar biometria facial.' });
    }
  });

  router.delete('/employees/:id', async (req: AuthenticatedRequest, res) => {
    try {
      const id = String(req.params.id);
      if (id === req.currentUser!.id) {
        res
          .status(400)
          .json({ error: 'Não é possível excluir o administrador logado.' });
        return;
      }
      const existing = await store.getEmployeeById(id);
      if (!existing) {
        res.status(404).json({ error: 'Funcionário não encontrado.' });
        return;
      }
      await store.deleteEmployee(id);
      res.json({ deleted: true });
    } catch (err) {
      console.error('Delete employee error:', err);
      res.status(500).json({ error: 'Erro ao excluir funcionário.' });
    }
  });

  // --- WORK SCHEDULES ---
  router.get('/schedules', async (_req, res) => {
    try {
      const [schedules, employees] = await Promise.all([
        store.listWorkSchedules(),
        store.listEmployees(),
      ]);

      const enriched = schedules.map((s) => ({
        ...s,
        assignedEmployeesCount: employees.filter((e) => e.workScheduleId === s.id)
          .length,
      }));
      res.json({ schedules: enriched });
    } catch (err) {
      console.error('List schedules error:', err);
      res.status(500).json({ error: 'Erro ao listar horários.' });
    }
  });

  router.post('/schedules', async (req, res) => {
    try {
      const parsed = scheduleSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0].message });
        return;
      }

      const now = new Date().toISOString();
      const days = {} as Record<DayKey, DaySchedule>;
      for (const [key, val] of Object.entries(parsed.data.days)) {
        days[key as DayKey] = {
          enabled: val.enabled,
          startTime: val.startTime ?? null,
          endTime: val.endTime ?? null,
          lunchMinutes: val.lunchMinutes ?? 0,
        };
      }

      const schedule: WorkSchedule = {
        id: `sched-${uuidv4()}`,
        name: parsed.data.name,
        days,
        createdAt: now,
        updatedAt: now,
      };
      await store.saveWorkSchedule(schedule);
      res.status(201).json({ schedule });
    } catch (err) {
      console.error('Create schedule error:', err);
      res.status(500).json({ error: 'Erro ao criar horário.' });
    }
  });

  router.put('/schedules/:id', async (req, res) => {
    try {
      const existing = await store.getWorkScheduleById(req.params.id);
      if (!existing) {
        res.status(404).json({ error: 'Horário não encontrado.' });
        return;
      }

      const parsed = scheduleSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0].message });
        return;
      }

      const days = {} as Record<DayKey, DaySchedule>;
      for (const [key, val] of Object.entries(parsed.data.days)) {
        days[key as DayKey] = {
          enabled: val.enabled,
          startTime: val.startTime ?? null,
          endTime: val.endTime ?? null,
          lunchMinutes: val.lunchMinutes ?? 0,
        };
      }

      const updated: WorkSchedule = {
        ...existing,
        name: parsed.data.name,
        days,
        updatedAt: new Date().toISOString(),
      };
      await store.saveWorkSchedule(updated);
      res.json({ schedule: updated });
    } catch (err) {
      console.error('Update schedule error:', err);
      res.status(500).json({ error: 'Erro ao atualizar horário.' });
    }
  });

  router.delete('/schedules/:id', async (req, res) => {
    try {
      const existing = await store.getWorkScheduleById(req.params.id);
      if (!existing) {
        res.status(404).json({ error: 'Horário não encontrado.' });
        return;
      }
      await store.deleteWorkSchedule(req.params.id);
      res.json({ deleted: true });
    } catch (err) {
      console.error('Delete schedule error:', err);
      res.status(500).json({ error: 'Erro ao excluir horário.' });
    }
  });

  // --- SCHEDULE ASSIGNMENTS ---
  router.get('/assignments', async (_req, res) => {
    try {
      const [assignments, employees, schedules] = await Promise.all([
        store.listScheduleAssignments(),
        store.listEmployees(),
        store.listWorkSchedules(),
      ]);
      const empMap = new Map(employees.map((e) => [e.id, e.fullName]));
      const schedMap = new Map(schedules.map((s) => [s.id, s.name]));

      const enriched = assignments.map((a) => ({
        ...a,
        employeeName: empMap.get(a.employeeId) ?? 'Funcionário',
        workScheduleName: schedMap.get(a.workScheduleId) ?? 'Escala',
      }));
      res.json({ assignments: enriched });
    } catch (err) {
      console.error('List assignments error:', err);
      res.status(500).json({ error: 'Erro ao listar atribuições de escala.' });
    }
  });

  router.post('/assignments', async (req, res) => {
    try {
      const parsed = assignmentSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0].message });
        return;
      }

      const assignment: ScheduleAssignment = {
        id: `assign-${uuidv4()}`,
        employeeId: parsed.data.employeeId,
        workScheduleId: parsed.data.workScheduleId,
        recurrence: parsed.data.recurrence,
        startDate: parsed.data.startDate,
        endDate: parsed.data.endDate ?? null,
        notes: parsed.data.notes ?? null,
        createdAt: new Date().toISOString(),
      };
      await store.saveScheduleAssignment(assignment);
      res.status(201).json({ assignment });
    } catch (err) {
      console.error('Create assignment error:', err);
      res.status(500).json({ error: 'Erro ao criar atribuição.' });
    }
  });

  router.post('/assignments/copy-week', async (req, res) => {
    try {
      const parsed = copyWeekSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0].message });
        return;
      }

      const { sourceWeekMonday, targetWeekMonday } = parsed.data;
      const sourceWeekEnd = addDaysIso(sourceWeekMonday, 6);
      const assignments = await store.listScheduleAssignments();

      const sourceItems = assignments.filter(
        (a) => a.startDate >= sourceWeekMonday && a.startDate <= sourceWeekEnd
      );

      const [sy, sm, sd] = sourceWeekMonday.split('-').map(Number);
      const [ty, tm, td] = targetWeekMonday.split('-').map(Number);
      const diffDays = Math.round(
        (Date.UTC(ty, tm - 1, td) - Date.UTC(sy, sm - 1, sd)) /
          (1000 * 60 * 60 * 24)
      );

      const created: ScheduleAssignment[] = [];
      for (const item of sourceItems) {
        const copy: ScheduleAssignment = {
          ...item,
          id: `assign-${uuidv4()}`,
          startDate: addDaysIso(item.startDate, diffDays),
          endDate: item.endDate ? addDaysIso(item.endDate, diffDays) : null,
          createdAt: new Date().toISOString(),
        };
        await store.saveScheduleAssignment(copy);
        created.push(copy);
      }

      res.json({ copiedCount: created.length, assignments: created });
    } catch (err) {
      console.error('Copy week error:', err);
      res.status(500).json({ error: 'Erro ao copiar escalas da semana.' });
    }
  });

  router.delete('/assignments/:id', async (req, res) => {
    try {
      const existing = await store.getScheduleAssignmentById(req.params.id);
      if (!existing) {
        res.status(404).json({ error: 'Atribuição não encontrada.' });
        return;
      }
      await store.deleteScheduleAssignment(req.params.id);
      res.json({ deleted: true });
    } catch (err) {
      console.error('Delete assignment error:', err);
      res.status(500).json({ error: 'Erro ao excluir atribuição.' });
    }
  });

  // --- COMPENSATION REQUESTS ---
  router.get('/compensation-requests', async (_req, res) => {
    try {
      const requests = await store.listCompensationRequests();
      requests.sort((a, b) => b.createdAt.localeCompare(a.createdAt));
      res.json({ requests });
    } catch (err) {
      console.error('List compensation requests error:', err);
      res.status(500).json({ error: 'Erro ao listar solicitações.' });
    }
  });

  router.put('/compensation-requests/:id/status', async (req: AuthenticatedRequest, res) => {
    try {
      const status = req.body?.status;
      if (status !== 'approved' && status !== 'rejected') {
        res.status(400).json({ error: 'Status deve ser approved ou rejected.' });
        return;
      }

      const existing = await store.getCompensationRequestById(
        String(req.params.id)
      );
      if (!existing) {
        res.status(404).json({ error: 'Solicitação não encontrada.' });
        return;
      }

      const updated = {
        ...existing,
        status,
        reviewedBy: req.currentUser!.fullName,
        reviewedAt: new Date().toISOString(),
      };
      await store.saveCompensationRequest(updated);
      res.json({ request: updated });
    } catch (err) {
      console.error('Review compensation error:', err);
      res.status(500).json({ error: 'Erro ao atualizar solicitação.' });
    }
  });

  // --- REPORTS ---
  router.get('/reports', async (req, res) => {
    try {
      const [records, employees] = await Promise.all([
        store.listTimeRecords(),
        store.listEmployees(),
      ]);

      const report = buildReport(records, employees, {
        startDate:
          typeof req.query.startDate === 'string' ? req.query.startDate : undefined,
        endDate:
          typeof req.query.endDate === 'string' ? req.query.endDate : undefined,
        employeeId:
          typeof req.query.employeeId === 'string' ? req.query.employeeId : undefined,
        status:
          req.query.status === 'open' || req.query.status === 'concluded'
            ? req.query.status
            : 'all',
        dayType:
          req.query.dayType === 'weekday' ||
          req.query.dayType === 'saturday' ||
          req.query.dayType === 'sunday' ||
          req.query.dayType === 'holiday'
            ? req.query.dayType
            : 'all',
      });

      res.json(report);
    } catch (err) {
      console.error('Report error:', err);
      res.status(500).json({ error: 'Erro ao gerar relatório.' });
    }
  });

  router.get('/reports/csv', async (req, res) => {
    try {
      const [records, employees] = await Promise.all([
        store.listTimeRecords(),
        store.listEmployees(),
      ]);

      const startDate =
        typeof req.query.startDate === 'string' ? req.query.startDate : '';
      const endDate =
        typeof req.query.endDate === 'string' ? req.query.endDate : '';

      const report = buildReport(records, employees, {
        startDate: startDate || undefined,
        endDate: endDate || undefined,
        employeeId:
          typeof req.query.employeeId === 'string' ? req.query.employeeId : undefined,
        status:
          req.query.status === 'open' || req.query.status === 'concluded'
            ? req.query.status
            : 'all',
        dayType:
          req.query.dayType === 'weekday' ||
          req.query.dayType === 'saturday' ||
          req.query.dayType === 'sunday' ||
          req.query.dayType === 'holiday'
            ? req.query.dayType
            : 'all',
      });

      const csv = buildReportCsv(report);
      const filename = `relatorio_horas_trabalhadas_${startDate || 'inicio'}_${endDate || 'fim'}.csv`;
      res.setHeader('Content-Type', 'text/csv; charset=utf-8');
      res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
      res.send(csv);
    } catch (err) {
      console.error('Report CSV error:', err);
      res.status(500).json({ error: 'Erro ao exportar CSV.' });
    }
  });

  // --- COMPANY SETTINGS ---
  router.get('/settings', async (_req, res) => {
    try {
      const settings = await store.getCompanySettings();
      res.json({ settings });
    } catch (err) {
      console.error('Get settings error:', err);
      res.status(500).json({ error: 'Erro ao buscar configurações.' });
    }
  });

  router.put('/settings', async (req, res) => {
    try {
      const parsed = settingsSchema.safeParse(req.body);
      if (!parsed.success) {
        res.status(400).json({ error: parsed.error.issues[0].message });
        return;
      }

      const weeklyHours = {} as Record<
        DayKey,
        { enabled: boolean; openTime: string | null; closeTime: string | null }
      >;
      for (const [k, v] of Object.entries(parsed.data.weeklyHours)) {
        weeklyHours[k as DayKey] = {
          enabled: v.enabled,
          openTime: v.openTime ?? null,
          closeTime: v.closeTime ?? null,
        };
      }

      const updated = {
        id: 'company',
        companyName: parsed.data.companyName,
        facialThreshold: parsed.data.facialThreshold,
        weeklyHours,
        holidays: parsed.data.holidays,
        updatedAt: new Date().toISOString(),
      };
      await store.saveCompanySettings(updated);
      res.json({ settings: updated });
    } catch (err) {
      console.error('Update settings error:', err);
      res.status(500).json({ error: 'Erro ao salvar configurações.' });
    }
  });

  return router;
}

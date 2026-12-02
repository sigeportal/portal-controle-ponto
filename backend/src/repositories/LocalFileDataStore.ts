import fs from 'fs';
import path from 'path';
import bcrypt from 'bcryptjs';
import {
  CompanySettings,
  CompensationRequest,
  DatabaseSnapshot,
  Employee,
  ScheduleAssignment,
  TimeRecord,
  WorkSchedule,
} from '../types/models';
import { DataStore } from './DataStore';
import { buildDefaultCompanySettings } from '../utils/defaults';

export class LocalFileDataStore implements DataStore {
  private dbPath: string;
  private migrationPath: string;
  private data: DatabaseSnapshot | null = null;
  private writeQueue: Promise<void> = Promise.resolve();

  constructor(options?: { dbPath?: string; migrationPath?: string }) {
    this.dbPath =
      options?.dbPath ?? path.resolve(process.cwd(), 'data', 'local_db.json');
    this.migrationPath =
      options?.migrationPath ??
      path.resolve(process.cwd(), 'data', 'base44_migration_data.json');
  }

  getKind(): 'local' | 'firestore' {
    return 'local';
  }

  async init(): Promise<void> {
    if (this.data) return;

    const dir = path.dirname(this.dbPath);
    if (!fs.existsSync(dir)) {
      fs.mkdirSync(dir, { recursive: true });
    }

    if (fs.existsSync(this.dbPath)) {
      const raw = fs.readFileSync(this.dbPath, 'utf-8');
      this.data = JSON.parse(raw) as DatabaseSnapshot;
      return;
    }

    if (fs.existsSync(this.migrationPath)) {
      const raw = fs.readFileSync(this.migrationPath, 'utf-8');
      const parsed = JSON.parse(raw) as DatabaseSnapshot;
      this.data = parsed;
      await this.flush();
      return;
    }

    // Minimal fallback if migration file has not been generated yet
    const now = new Date().toISOString();
    const adminHash = bcrypt.hashSync('2349', 10);
    this.data = {
      employees: [
        {
          id: 'emp-admin',
          fullName: 'admin',
          username: 'admin',
          passwordHash: adminHash,
          role: 'admin',
          active: true,
          monthlySalary: 0,
          weeklyHours: 44,
          workScheduleId: null,
          hasFaceEnrolled: false,
          faceDescriptor: null,
          faceThumbnailBase64: null,
          faceUpdatedAt: null,
          createdAt: now,
          updatedAt: now,
        },
      ],
      workSchedules: [],
      scheduleAssignments: [],
      timeRecords: [],
      compensationRequests: [],
      companySettings: buildDefaultCompanySettings(),
    };
    await this.flush();
  }

  private ensureData(): DatabaseSnapshot {
    if (!this.data) {
      throw new Error('LocalFileDataStore not initialized. Call init() first.');
    }
    return this.data;
  }

  private async flush(): Promise<void> {
    const snapshot = this.ensureData();
    this.writeQueue = this.writeQueue.then(async () => {
      const dir = path.dirname(this.dbPath);
      if (!fs.existsSync(dir)) {
        fs.mkdirSync(dir, { recursive: true });
      }
      fs.writeFileSync(this.dbPath, JSON.stringify(snapshot, null, 2), 'utf-8');
    });
    await this.writeQueue;
  }

  async listEmployees(): Promise<Employee[]> {
    return [...this.ensureData().employees];
  }

  async getEmployeeById(id: string): Promise<Employee | null> {
    return this.ensureData().employees.find((e) => e.id === id) ?? null;
  }

  async getEmployeeByUsername(username: string): Promise<Employee | null> {
    const normalized = username.trim().toLowerCase();
    return (
      this.ensureData().employees.find(
        (e) => e.username.trim().toLowerCase() === normalized
      ) ?? null
    );
  }

  async saveEmployee(employee: Employee): Promise<void> {
    const db = this.ensureData();
    const idx = db.employees.findIndex((e) => e.id === employee.id);
    if (idx >= 0) {
      db.employees[idx] = employee;
    } else {
      db.employees.push(employee);
    }
    await this.flush();
  }

  async deleteEmployee(id: string): Promise<void> {
    const db = this.ensureData();
    db.employees = db.employees.filter((e) => e.id !== id);
    await this.flush();
  }

  async listWorkSchedules(): Promise<WorkSchedule[]> {
    return [...this.ensureData().workSchedules];
  }

  async getWorkScheduleById(id: string): Promise<WorkSchedule | null> {
    return this.ensureData().workSchedules.find((s) => s.id === id) ?? null;
  }

  async saveWorkSchedule(schedule: WorkSchedule): Promise<void> {
    const db = this.ensureData();
    const idx = db.workSchedules.findIndex((s) => s.id === schedule.id);
    if (idx >= 0) {
      db.workSchedules[idx] = schedule;
    } else {
      db.workSchedules.push(schedule);
    }
    await this.flush();
  }

  async deleteWorkSchedule(id: string): Promise<void> {
    const db = this.ensureData();
    db.workSchedules = db.workSchedules.filter((s) => s.id !== id);
    db.employees = db.employees.map((e) =>
      e.workScheduleId === id ? { ...e, workScheduleId: null } : e
    );
    await this.flush();
  }

  async listScheduleAssignments(): Promise<ScheduleAssignment[]> {
    return [...this.ensureData().scheduleAssignments];
  }

  async getScheduleAssignmentById(id: string): Promise<ScheduleAssignment | null> {
    return (
      this.ensureData().scheduleAssignments.find((a) => a.id === id) ?? null
    );
  }

  async saveScheduleAssignment(assignment: ScheduleAssignment): Promise<void> {
    const db = this.ensureData();
    const idx = db.scheduleAssignments.findIndex((a) => a.id === assignment.id);
    if (idx >= 0) {
      db.scheduleAssignments[idx] = assignment;
    } else {
      db.scheduleAssignments.push(assignment);
    }
    await this.flush();
  }

  async deleteScheduleAssignment(id: string): Promise<void> {
    const db = this.ensureData();
    db.scheduleAssignments = db.scheduleAssignments.filter((a) => a.id !== id);
    await this.flush();
  }

  async listTimeRecords(): Promise<TimeRecord[]> {
    return [...this.ensureData().timeRecords];
  }

  async getTimeRecordById(id: string): Promise<TimeRecord | null> {
    return this.ensureData().timeRecords.find((r) => r.id === id) ?? null;
  }

  async saveTimeRecord(record: TimeRecord): Promise<void> {
    const db = this.ensureData();
    const idx = db.timeRecords.findIndex((r) => r.id === record.id);
    if (idx >= 0) {
      db.timeRecords[idx] = record;
    } else {
      db.timeRecords.push(record);
    }
    await this.flush();
  }

  async deleteTimeRecord(id: string): Promise<void> {
    const db = this.ensureData();
    db.timeRecords = db.timeRecords.filter((r) => r.id !== id);
    await this.flush();
  }

  async listCompensationRequests(): Promise<CompensationRequest[]> {
    return [...this.ensureData().compensationRequests];
  }

  async getCompensationRequestById(id: string): Promise<CompensationRequest | null> {
    return (
      this.ensureData().compensationRequests.find((c) => c.id === id) ?? null
    );
  }

  async saveCompensationRequest(req: CompensationRequest): Promise<void> {
    const db = this.ensureData();
    const idx = db.compensationRequests.findIndex((c) => c.id === req.id);
    if (idx >= 0) {
      db.compensationRequests[idx] = req;
    } else {
      db.compensationRequests.push(req);
    }
    await this.flush();
  }

  async getCompanySettings(): Promise<CompanySettings> {
    return { ...this.ensureData().companySettings };
  }

  async saveCompanySettings(settings: CompanySettings): Promise<void> {
    const db = this.ensureData();
    db.companySettings = settings;
    await this.flush();
  }

  async importSnapshot(snapshot: DatabaseSnapshot, overwrite = false): Promise<void> {
    const db = this.ensureData();
    if (overwrite) {
      this.data = snapshot;
      await this.flush();
      return;
    }

    for (const emp of snapshot.employees) {
      if (!db.employees.some((e) => e.id === emp.id || e.username === emp.username)) {
        db.employees.push(emp);
      }
    }
    for (const sched of snapshot.workSchedules) {
      if (!db.workSchedules.some((s) => s.id === sched.id || s.name === sched.name)) {
        db.workSchedules.push(sched);
      }
    }
    for (const assign of snapshot.scheduleAssignments) {
      if (!db.scheduleAssignments.some((a) => a.id === assign.id)) {
        db.scheduleAssignments.push(assign);
      }
    }
    for (const rec of snapshot.timeRecords) {
      if (!db.timeRecords.some((r) => r.id === rec.id)) {
        db.timeRecords.push(rec);
      }
    }
    for (const comp of snapshot.compensationRequests) {
      if (!db.compensationRequests.some((c) => c.id === comp.id)) {
        db.compensationRequests.push(comp);
      }
    }
    if (!db.companySettings?.companyName) {
      db.companySettings = snapshot.companySettings;
    }
    await this.flush();
  }
}

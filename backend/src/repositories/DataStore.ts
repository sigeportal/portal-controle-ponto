import {
  CompanySettings,
  CompensationRequest,
  DatabaseSnapshot,
  Employee,
  ScheduleAssignment,
  TimeRecord,
  WorkSchedule,
} from '../types/models';

export interface DataStore {
  init(): Promise<void>;
  getKind(): 'local' | 'firestore';

  // Employees
  listEmployees(): Promise<Employee[]>;
  getEmployeeById(id: string): Promise<Employee | null>;
  getEmployeeByUsername(username: string): Promise<Employee | null>;
  saveEmployee(employee: Employee): Promise<void>;
  deleteEmployee(id: string): Promise<void>;

  // Work Schedules
  listWorkSchedules(): Promise<WorkSchedule[]>;
  getWorkScheduleById(id: string): Promise<WorkSchedule | null>;
  saveWorkSchedule(schedule: WorkSchedule): Promise<void>;
  deleteWorkSchedule(id: string): Promise<void>;

  // Schedule Assignments
  listScheduleAssignments(): Promise<ScheduleAssignment[]>;
  getScheduleAssignmentById(id: string): Promise<ScheduleAssignment | null>;
  saveScheduleAssignment(assignment: ScheduleAssignment): Promise<void>;
  deleteScheduleAssignment(id: string): Promise<void>;

  // Time Records
  listTimeRecords(): Promise<TimeRecord[]>;
  getTimeRecordById(id: string): Promise<TimeRecord | null>;
  saveTimeRecord(record: TimeRecord): Promise<void>;
  deleteTimeRecord(id: string): Promise<void>;

  // Compensation Requests
  listCompensationRequests(): Promise<CompensationRequest[]>;
  getCompensationRequestById(id: string): Promise<CompensationRequest | null>;
  saveCompensationRequest(req: CompensationRequest): Promise<void>;

  // Company Settings
  getCompanySettings(): Promise<CompanySettings>;
  saveCompanySettings(settings: CompanySettings): Promise<void>;

  // Bulk seed
  importSnapshot(snapshot: DatabaseSnapshot, overwrite?: boolean): Promise<void>;
}

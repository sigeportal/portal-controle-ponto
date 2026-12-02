import { applicationDefault, cert, getApps, initializeApp } from 'firebase-admin/app';
import { Firestore, getFirestore } from 'firebase-admin/firestore';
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

export class FirestoreDataStore implements DataStore {
  private db!: Firestore;
  private initialized = false;

  getKind(): 'local' | 'firestore' {
    return 'firestore';
  }

  async init(): Promise<void> {
    if (this.initialized) return;

    if (getApps().length === 0) {
      const saJson = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
      if (saJson) {
        initializeApp({
          credential: cert(JSON.parse(saJson)),
        });
      } else {
        initializeApp({
          credential: applicationDefault(),
        });
      }
    }

    this.db = getFirestore();
    this.db.settings({ ignoreUndefinedProperties: true });
    this.initialized = true;
  }

  async listEmployees(): Promise<Employee[]> {
    const snap = await this.db.collection('employees').get();
    return snap.docs.map((d) => d.data() as Employee);
  }

  async getEmployeeById(id: string): Promise<Employee | null> {
    const doc = await this.db.collection('employees').doc(id).get();
    return doc.exists ? (doc.data() as Employee) : null;
  }

  async getEmployeeByUsername(username: string): Promise<Employee | null> {
    const normalized = username.trim().toLowerCase();
    const snap = await this.db
      .collection('employees')
      .where('username', '==', normalized)
      .limit(1)
      .get();
    if (!snap.empty) {
      return snap.docs[0].data() as Employee;
    }
    // Fallback case-insensitive scan if needed
    const all = await this.listEmployees();
    return all.find((e) => e.username.trim().toLowerCase() === normalized) ?? null;
  }

  async saveEmployee(employee: Employee): Promise<void> {
    await this.db.collection('employees').doc(employee.id).set(employee);
  }

  async deleteEmployee(id: string): Promise<void> {
    await this.db.collection('employees').doc(id).delete();
  }

  async listWorkSchedules(): Promise<WorkSchedule[]> {
    const snap = await this.db.collection('work_schedules').get();
    return snap.docs.map((d) => d.data() as WorkSchedule);
  }

  async getWorkScheduleById(id: string): Promise<WorkSchedule | null> {
    const doc = await this.db.collection('work_schedules').doc(id).get();
    return doc.exists ? (doc.data() as WorkSchedule) : null;
  }

  async saveWorkSchedule(schedule: WorkSchedule): Promise<void> {
    await this.db.collection('work_schedules').doc(schedule.id).set(schedule);
  }

  async deleteWorkSchedule(id: string): Promise<void> {
    await this.db.collection('work_schedules').doc(id).delete();
    const emps = await this.db
      .collection('employees')
      .where('workScheduleId', '==', id)
      .get();
    if (!emps.empty) {
      const batch = this.db.batch();
      for (const doc of emps.docs) {
        batch.update(doc.ref, { workScheduleId: null });
      }
      await batch.commit();
    }
  }

  async listScheduleAssignments(): Promise<ScheduleAssignment[]> {
    const snap = await this.db.collection('schedule_assignments').get();
    return snap.docs.map((d) => d.data() as ScheduleAssignment);
  }

  async getScheduleAssignmentById(id: string): Promise<ScheduleAssignment | null> {
    const doc = await this.db.collection('schedule_assignments').doc(id).get();
    return doc.exists ? (doc.data() as ScheduleAssignment) : null;
  }

  async saveScheduleAssignment(assignment: ScheduleAssignment): Promise<void> {
    await this.db
      .collection('schedule_assignments')
      .doc(assignment.id)
      .set(assignment);
  }

  async deleteScheduleAssignment(id: string): Promise<void> {
    await this.db.collection('schedule_assignments').doc(id).delete();
  }

  async listTimeRecords(): Promise<TimeRecord[]> {
    const snap = await this.db.collection('time_records').get();
    return snap.docs.map((d) => d.data() as TimeRecord);
  }

  async getTimeRecordById(id: string): Promise<TimeRecord | null> {
    const doc = await this.db.collection('time_records').doc(id).get();
    return doc.exists ? (doc.data() as TimeRecord) : null;
  }

  async saveTimeRecord(record: TimeRecord): Promise<void> {
    await this.db.collection('time_records').doc(record.id).set(record);
  }

  async deleteTimeRecord(id: string): Promise<void> {
    await this.db.collection('time_records').doc(id).delete();
  }

  async listCompensationRequests(): Promise<CompensationRequest[]> {
    const snap = await this.db.collection('compensation_requests').get();
    return snap.docs.map((d) => d.data() as CompensationRequest);
  }

  async getCompensationRequestById(id: string): Promise<CompensationRequest | null> {
    const doc = await this.db.collection('compensation_requests').doc(id).get();
    return doc.exists ? (doc.data() as CompensationRequest) : null;
  }

  async saveCompensationRequest(req: CompensationRequest): Promise<void> {
    await this.db.collection('compensation_requests').doc(req.id).set(req);
  }

  async getCompanySettings(): Promise<CompanySettings> {
    const doc = await this.db.collection('settings').doc('company').get();
    if (doc.exists) {
      return doc.data() as CompanySettings;
    }
    const defaults = buildDefaultCompanySettings();
    await this.saveCompanySettings(defaults);
    return defaults;
  }

  async saveCompanySettings(settings: CompanySettings): Promise<void> {
    await this.db.collection('settings').doc('company').set(settings);
  }

  async importSnapshot(snapshot: DatabaseSnapshot, overwrite = false): Promise<void> {
    const writeChunked = async <T extends { id: string }>(
      collectionName: string,
      items: T[]
    ) => {
      const CHUNK_SIZE = 400;
      for (let i = 0; i < items.length; i += CHUNK_SIZE) {
        const batch = this.db.batch();
        const slice = items.slice(i, i + CHUNK_SIZE);
        for (const item of slice) {
          const ref = this.db.collection(collectionName).doc(item.id);
          if (overwrite) {
            batch.set(ref, item);
          } else {
            batch.set(ref, item, { merge: true });
          }
        }
        await batch.commit();
      }
    };

    await writeChunked('employees', snapshot.employees);
    await writeChunked('work_schedules', snapshot.workSchedules);
    await writeChunked('schedule_assignments', snapshot.scheduleAssignments);
    await writeChunked('time_records', snapshot.timeRecords);
    await writeChunked('compensation_requests', snapshot.compensationRequests);
    await this.db
      .collection('settings')
      .doc('company')
      .set(snapshot.companySettings, { merge: !overwrite });
  }
}

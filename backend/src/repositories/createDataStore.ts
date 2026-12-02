import { DataStore } from './DataStore';
import { FirestoreDataStore } from './FirestoreDataStore';
import { LocalFileDataStore } from './LocalFileDataStore';

export function createDataStore(options?: {
  dbPath?: string;
  migrationPath?: string;
}): DataStore {
  const mode = process.env.DATA_STORE?.trim().toLowerCase();
  const isCloudRun = Boolean(process.env.K_SERVICE);

  if (mode === 'firestore' || (isCloudRun && mode !== 'local')) {
    return new FirestoreDataStore();
  }

  return new LocalFileDataStore(options);
}

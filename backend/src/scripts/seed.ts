import 'dotenv/config';
import fs from 'fs';
import path from 'path';
import { createDataStore } from '../repositories/createDataStore';
import { DatabaseSnapshot } from '../types/models';
import { assembleBase44Snapshot } from './assembleBase44Export';

async function main() {
  const overwrite = process.argv.includes('--overwrite');
  const migrationPath = path.resolve(
    process.cwd(),
    'data',
    'base44_migration_data.json'
  );

  let snapshot: DatabaseSnapshot;
  if (fs.existsSync(migrationPath)) {
    snapshot = JSON.parse(fs.readFileSync(migrationPath, 'utf-8')) as DatabaseSnapshot;
  } else {
    snapshot = assembleBase44Snapshot();
    fs.writeFileSync(migrationPath, JSON.stringify(snapshot, null, 2), 'utf-8');
  }

  const store = createDataStore();
  await store.init();
  await store.importSnapshot(snapshot, overwrite);

  const employees = await store.listEmployees();
  const schedules = await store.listWorkSchedules();
  const records = await store.listTimeRecords();
  const settings = await store.getCompanySettings();

  console.log(
    `Seed concluído (${store.getKind()}): empresa=${settings.companyName}, funcionários=${employees.length}, horários=${schedules.length}, registros=${records.length}`
  );
}

main().catch((err) => {
  console.error('Erro no seed:', err);
  process.exit(1);
});

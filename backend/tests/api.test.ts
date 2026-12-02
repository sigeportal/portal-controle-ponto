import fs from 'fs';
import os from 'os';
import path from 'path';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import { LocalFileDataStore } from '../src/repositories/LocalFileDataStore';
import { FaceRecognitionService } from '../src/services/FaceRecognitionService';

describe('API PontoApp Integration', () => {
  let tmpDir: string;
  let app: ReturnType<typeof createApp>;
  let adminToken: string;
  let employeeToken: string;
  let soniaId: string;

  beforeAll(async () => {
    process.env.FACE_ENGINE_MODE = 'mock';
    tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'ponto-test-'));
    const dbPath = path.join(tmpDir, 'local_db.json');
    const migrationPath = path.resolve(
      process.cwd(),
      'data',
      'base44_migration_data.json'
    );

    const store = new LocalFileDataStore({ dbPath, migrationPath });
    await store.init();
    const faceService = new FaceRecognitionService();
    app = createApp(store, faceService);

    const adminLogin = await request(app)
      .post('/api/auth/login')
      .send({ username: 'admin', password: '2349' });
    expect(adminLogin.status).toBe(200);
    adminToken = adminLogin.body.token;

    const empLogin = await request(app)
      .post('/api/auth/login')
      .send({ username: 'sonia', password: '1234' });
    expect(empLogin.status).toBe(200);
    employeeToken = empLogin.body.token;
    soniaId = empLogin.body.user.id;
  });

  afterAll(() => {
    delete process.env.FACE_ENGINE_MODE;
    if (tmpDir && fs.existsSync(tmpDir)) {
      fs.rmSync(tmpDir, { recursive: true, force: true });
    }
  });

  it('carrega os 12 funcionários e 500 registros migrados do Base44', async () => {
    const empRes = await request(app)
      .get('/api/admin/employees')
      .set('Authorization', `Bearer ${adminToken}`);
    expect(empRes.status).toBe(200);
    expect(empRes.body.employees.length).toBe(12);

    const recRes = await request(app)
      .get('/api/admin/records')
      .set('Authorization', `Bearer ${adminToken}`);
    expect(recRes.status).toBe(200);
    expect(recRes.body.total).toBe(500);
  });

  it('bloqueia acesso de funcionário comum às rotas admin', async () => {
    const res = await request(app)
      .get('/api/admin/employees')
      .set('Authorization', `Bearer ${employeeToken}`);
    expect(res.status).toBe(403);
  });

  it('cadastra rosto, valida erros faciais e registra batida flexível com reconhecimento facial', async () => {
    // Rejeita sem rosto
    const noFace = await request(app)
      .post(`/api/admin/employees/${soniaId}/face`)
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ imageBase64: 'MOCK_NO_FACE_PAYLOAD' });
    expect(noFace.status).toBe(422);

    // Cadastra rosto A
    const enroll = await request(app)
      .post(`/api/admin/employees/${soniaId}/face`)
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ imageBase64: 'MOCK_FACE_A_PAYLOAD' });
    expect(enroll.status).toBe(200);
    expect(enroll.body.employee.hasFaceEnrolled).toBe(true);

    // Rejeita rosto B (outro funcionário)
    const wrongFace = await request(app)
      .post('/api/me/punch')
      .set('Authorization', `Bearer ${employeeToken}`)
      .send({ action: 'clockIn', imageBase64: 'MOCK_FACE_B_PAYLOAD' });
    expect(wrongFace.status).toBe(403);

    // Aceita rosto A para Entrada
    const dashBefore = await request(app)
      .get('/api/me/dashboard')
      .set('Authorization', `Bearer ${employeeToken}`);
    expect(dashBefore.status).toBe(200);

    // Se hoje já tiver registro aberto migrado (02/12/2026), testa a próxima ação disponível
    const actions: string[] = dashBefore.body.availableActions;
    expect(actions.length).toBeGreaterThan(0);

    const punch = await request(app)
      .post('/api/me/punch')
      .set('Authorization', `Bearer ${employeeToken}`)
      .send({ action: actions[0], imageBase64: 'MOCK_FACE_A_PAYLOAD' });
    expect([200, 201]).toContain(punch.status);
    expect(punch.body.verification.matched).toBe(true);
    expect(punch.body.record.facialVerified).toBe(true);
  });

  it('exige senha do administrador para correção manual de ponto e exporta CSV', async () => {
    const wrongPwd = await request(app)
      .post('/api/admin/records/manual')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({
        adminPassword: 'errada',
        employeeId: soniaId,
        date: '2026-11-01',
        correctionType: 'both',
        clockIn: '08:00',
        clockOut: '17:00',
      });
    expect(wrongPwd.status).toBe(401);

    const okManual = await request(app)
      .post('/api/admin/records/manual')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({
        adminPassword: '2349',
        employeeId: soniaId,
        date: '2026-11-01',
        correctionType: 'both',
        clockIn: '08:00',
        clockOut: '17:00',
        lunchStart: '12:00',
        lunchEnd: '13:00',
      });
    expect(okManual.status).toBe(201);
    expect(okManual.body.record.isManual).toBe(true);

    const csvRes = await request(app)
      .get('/api/admin/reports/csv?startDate=2026-11-01&endDate=2026-12-02')
      .set('Authorization', `Bearer ${adminToken}`);
    expect(csvRes.status).toBe(200);
    expect(csvRes.text).toContain('Funcionário,Username,Registros,Total Horas');
  });
});

import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import { DataStore } from './repositories/DataStore';
import { FaceRecognitionService } from './services/FaceRecognitionService';
import { createAuthRoutes } from './routes/authRoutes';
import { createMeRoutes } from './routes/meRoutes';
import { createAdminRoutes } from './routes/adminRoutes';

export function createApp(
  store: DataStore,
  faceService: FaceRecognitionService
) {
  const app = express();

  app.use(helmet());
  app.use(
    cors({
      origin: process.env.CORS_ORIGIN || '*',
    })
  );
  app.use(express.json({ limit: '10mb' }));
  if (process.env.NODE_ENV !== 'test') {
    app.use(morgan('tiny'));
  }

  app.get('/api/health', (_req, res) => {
    res.json({
      status: 'ok',
      dataStore: store.getKind(),
      faceEngine: faceService.getBackendName(),
      timestamp: new Date().toISOString(),
    });
  });

  app.use('/api/auth', createAuthRoutes(store));
  app.use('/api/me', createMeRoutes(store, faceService));
  app.use('/api/admin', createAdminRoutes(store, faceService));

  return app;
}

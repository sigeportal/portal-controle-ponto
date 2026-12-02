import 'dotenv/config';
import { createDataStore } from './repositories/createDataStore';
import { FaceRecognitionService } from './services/FaceRecognitionService';
import { createApp } from './app';

async function bootstrap() {
  const store = createDataStore();
  await store.init();

  const faceService = new FaceRecognitionService();
  // Preload facial models on startup unless disabled
  if (process.env.PRELOAD_FACE_MODELS !== 'false') {
    faceService
      .init()
      .then(() =>
        console.log(
          `Motor facial carregado (${faceService.getBackendName()}).`
        )
      )
      .catch((err) =>
        console.warn('Aviso ao pré-carregar modelos faciais:', err)
      );
  }

  const app = createApp(store, faceService);
  const port = Number(process.env.PORT || 8080);

  app.listen(port, '0.0.0.0', () => {
    console.log(
      `PontoApp API ouvindo na porta ${port} (DataStore: ${store.getKind()})`
    );
  });
}

bootstrap().catch((err) => {
  console.error('Falha fatal ao iniciar servidor:', err);
  process.exit(1);
});

import { describe, expect, it } from 'vitest';
import { PNG } from 'pngjs';
import {
  FaceRecognitionService,
  FaceValidationError,
} from '../src/services/FaceRecognitionService';

function createBlankPngBase64(width = 160, height = 160): string {
  const png = new PNG({ width, height });
  for (let i = 0; i < png.data.length; i += 4) {
    png.data[i] = 240;
    png.data[i + 1] = 240;
    png.data[i + 2] = 240;
    png.data[i + 3] = 255;
  }
  const buf = PNG.sync.write(png);
  return buf.toString('base64');
}

describe('FaceRecognitionService', () => {
  it('inicializa modelos reais do @vladmandic/face-api e rejeita imagem sem rosto', async () => {
    const prevMode = process.env.FACE_ENGINE_MODE;
    delete process.env.FACE_ENGINE_MODE;
    try {
      const svc = new FaceRecognitionService();
      await svc.init();
      expect(['wasm', 'cpu']).toContain(svc.getBackendName());

      const blank = createBlankPngBase64();
      await expect(svc.extractDescriptor(blank)).rejects.toThrow(
        FaceValidationError
      );
    } finally {
      if (prevMode !== undefined) process.env.FACE_ENGINE_MODE = prevMode;
    }
  }, 30000);

  it('compara embeddings e calcula score coerente com o limiar', () => {
    const svc = new FaceRecognitionService();
    const vecA = Array.from({ length: 128 }, () => 0.1);
    const vecSame = Array.from({ length: 128 }, () => 0.1);
    const vecFar = Array.from({ length: 128 }, () => -0.5);

    const matchSame = svc.compareDescriptors(vecA, vecSame, 65);
    expect(matchSame.matched).toBe(true);
    expect(matchSame.score).toBe(100);

    const matchFar = svc.compareDescriptors(vecA, vecFar, 65);
    expect(matchFar.matched).toBe(false);
    expect(matchFar.score).toBeLessThan(65);
  });
});

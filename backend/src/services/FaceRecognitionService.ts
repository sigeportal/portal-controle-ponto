import path from 'path';
import jpeg from 'jpeg-js';
import { PNG } from 'pngjs';

export class FaceValidationError extends Error {
  public readonly statusCode: number;
  constructor(message: string, statusCode = 422) {
    super(message);
    this.name = 'FaceValidationError';
    this.statusCode = statusCode;
  }
}

export interface DecodedRgbImage {
  width: number;
  height: number;
  rgb: Uint8Array;
}

export interface FaceExtractionResult {
  descriptor: number[];
  detectionScore: number;
}

export interface FaceVerifyResult {
  matched: boolean;
  score: number;
  distance: number;
  detectionScore: number;
}

interface FaceApiRuntime {
  tf: any;
  nets: {
    ssdMobilenetv1: { loadFromDisk(dir: string): Promise<void> };
    faceLandmark68Net: { loadFromDisk(dir: string): Promise<void> };
    faceRecognitionNet: { loadFromDisk(dir: string): Promise<void> };
  };
  SsdMobilenetv1Options: new (opts: { minConfidence?: number }) => any;
  detectAllFaces(input: any, options?: any): {
    withFaceLandmarks(): {
      withFaceDescriptors(): Promise<
        Array<{
          detection: {
            score: number;
            box: { x: number; y: number; width: number; height: number };
          };
          descriptor: Float32Array;
        }>
      >;
    };
  };
}

export class FaceRecognitionService {
  private faceapi: FaceApiRuntime | null = null;
  private initPromise: Promise<void> | null = null;
  private backendName: 'wasm' | 'cpu' | 'mock' = 'wasm';

  private isMockMode(): boolean {
    return process.env.FACE_ENGINE_MODE?.trim().toLowerCase() === 'mock';
  }

  public getBackendName(): string {
    return this.isMockMode() ? 'mock' : this.backendName;
  }

  public async init(): Promise<void> {
    if (this.isMockMode()) {
      this.backendName = 'mock';
      return;
    }
    if (this.faceapi) return;
    if (this.initPromise) return this.initPromise;

    this.initPromise = this.loadEngine().catch((err) => {
      this.initPromise = null;
      throw err;
    });
    return this.initPromise;
  }

  private async loadEngine(): Promise<void> {
    const faceApiRoot = path.dirname(
      require.resolve('@vladmandic/face-api/package.json')
    );
    const modelPath = path.join(faceApiRoot, 'model');

    let runtime: FaceApiRuntime;
    try {
      // eslint-disable-next-line @typescript-eslint/no-require-imports
      runtime = require(path.join(faceApiRoot, 'dist', 'face-api.node-wasm.js'));
      // eslint-disable-next-line @typescript-eslint/no-require-imports
      const wasmBackend = require('@tensorflow/tfjs-backend-wasm');
      const wasmDir =
        path.dirname(require.resolve('@tensorflow/tfjs-backend-wasm/package.json')) +
        path.sep +
        'dist' +
        path.sep;
      if (typeof wasmBackend.setWasmPaths === 'function') {
        wasmBackend.setWasmPaths(wasmDir);
      }
      await runtime.tf.setBackend('wasm');
      await runtime.tf.ready();
      this.backendName = 'wasm';
    } catch (wasmErr) {
      console.warn(
        'WASM face backend failed, falling back to CPU backend:',
        wasmErr
      );
      // eslint-disable-next-line @typescript-eslint/no-require-imports
      runtime = require(path.join(faceApiRoot, 'dist', 'face-api.node-wasm.js'));
      // eslint-disable-next-line @typescript-eslint/no-require-imports
      require('@tensorflow/tfjs-backend-cpu');
      await runtime.tf.setBackend('cpu');
      await runtime.tf.ready();
      this.backendName = 'cpu';
    }

    await runtime.nets.ssdMobilenetv1.loadFromDisk(modelPath);
    await runtime.nets.faceLandmark68Net.loadFromDisk(modelPath);
    await runtime.nets.faceRecognitionNet.loadFromDisk(modelPath);

    this.faceapi = runtime;
  }

  public decodeImageBase64(imageBase64: string): DecodedRgbImage {
    if (!imageBase64 || typeof imageBase64 !== 'string') {
      throw new FaceValidationError('Imagem facial não enviada.', 400);
    }

    const cleaned = imageBase64.replace(/^data:image\/[a-zA-Z0-9+.-]+;base64,/, '').trim();
    const buffer = Buffer.from(cleaned, 'base64');
    if (buffer.length < 16) {
      throw new FaceValidationError('Imagem enviada está vazia ou inválida.', 400);
    }

    let width = 0;
    let height = 0;
    let rgba: Uint8Array;

    // Detect PNG magic bytes: 89 50 4E 47
    if (
      buffer[0] === 0x89 &&
      buffer[1] === 0x50 &&
      buffer[2] === 0x4e &&
      buffer[3] === 0x47
    ) {
      const png = PNG.sync.read(buffer);
      width = png.width;
      height = png.height;
      rgba = png.data;
    } else {
      const decoded = jpeg.decode(buffer, { useTArray: true, formatAsRGBA: true });
      width = decoded.width;
      height = decoded.height;
      rgba = decoded.data;
    }

    if (width <= 0 || height <= 0) {
      throw new FaceValidationError('Dimensões da imagem inválidas.', 400);
    }

    // Resize down to max 640px width in pure JS (bilinear-ish nearest sample) to bound CPU/WASM time
    const maxWidth = 640;
    if (width > maxWidth) {
      const scale = maxWidth / width;
      const targetW = maxWidth;
      const targetH = Math.max(1, Math.round(height * scale));
      const rgb = new Uint8Array(targetW * targetH * 3);
      for (let ty = 0; ty < targetH; ty++) {
        const sy = Math.min(height - 1, Math.floor(ty / scale));
        for (let tx = 0; tx < targetW; tx++) {
          const sx = Math.min(width - 1, Math.floor(tx / scale));
          const srcIdx = (sy * width + sx) * 4;
          const dstIdx = (ty * targetW + tx) * 3;
          rgb[dstIdx] = rgba[srcIdx];
          rgb[dstIdx + 1] = rgba[srcIdx + 1];
          rgb[dstIdx + 2] = rgba[srcIdx + 2];
        }
      }
      return { width: targetW, height: targetH, rgb };
    }

    const rgb = new Uint8Array(width * height * 3);
    for (let i = 0, j = 0; i < rgba.length; i += 4, j += 3) {
      rgb[j] = rgba[i];
      rgb[j + 1] = rgba[i + 1];
      rgb[j + 2] = rgba[i + 2];
    }
    return { width, height, rgb };
  }

  public async extractDescriptor(imageBase64: string): Promise<FaceExtractionResult> {
    if (this.isMockMode()) {
      return this.mockExtractDescriptor(imageBase64);
    }

    await this.init();
    const api = this.faceapi!;
    const { width, height, rgb } = this.decodeImageBase64(imageBase64);

    let tensor: any = null;
    try {
      tensor = api.tf.tensor3d(rgb, [height, width, 3], 'int32');
      const options = new api.SsdMobilenetv1Options({ minConfidence: 0.45 });
      const detections = await api
        .detectAllFaces(tensor, options)
        .withFaceLandmarks()
        .withFaceDescriptors();

      if (detections.length === 0) {
        throw new FaceValidationError(
          'Nenhum rosto detectado. Posicione o rosto dentro do círculo em local bem iluminado.'
        );
      }

      if (detections.length > 1) {
        throw new FaceValidationError(
          'Mais de um rosto detectado na câmera. Apenas o funcionário deve aparecer.'
        );
      }

      const best = detections[0];
      const detScore = best.detection.score;
      if (detScore < 0.65) {
        throw new FaceValidationError(
          'Rosto pouco nítido ou iluminação insuficiente. Tente novamente.'
        );
      }

      const box = best.detection.box;
      const centerX = box.x + box.width / 2;
      const centerY = box.y + box.height / 2;

      if (
        box.width < width * 0.14 ||
        centerX < width * 0.15 ||
        centerX > width * 0.85 ||
        centerY < height * 0.12 ||
        centerY > height * 0.88
      ) {
        throw new FaceValidationError(
          'Aproxime e centralize o rosto dentro do círculo.'
        );
      }

      return {
        descriptor: Array.from(best.descriptor),
        detectionScore: Math.round(detScore * 100),
      };
    } finally {
      if (tensor) {
        tensor.dispose();
      }
    }
  }

  public compareDescriptors(
    storedDescriptor: number[],
    liveDescriptor: number[],
    thresholdPercent: number,
    detectionScore = 100
  ): FaceVerifyResult {
    if (
      !Array.isArray(storedDescriptor) ||
      !Array.isArray(liveDescriptor) ||
      storedDescriptor.length !== liveDescriptor.length ||
      storedDescriptor.length === 0
    ) {
      throw new FaceValidationError('Vetor biométrico inválido para comparação.');
    }

    let sumSq = 0;
    for (let i = 0; i < storedDescriptor.length; i++) {
      const diff = storedDescriptor[i] - liveDescriptor[i];
      sumSq += diff * diff;
    }
    const distance = Math.sqrt(sumSq);
    const score = Math.round(
      Math.max(0, Math.min(100, (1 - distance / 1.55) * 100))
    );

    return {
      matched: score >= thresholdPercent,
      score,
      distance: Math.round(distance * 1000) / 1000,
      detectionScore,
    };
  }

  public async verifyAgainstStored(
    imageBase64: string,
    storedDescriptor: number[],
    thresholdPercent: number
  ): Promise<FaceVerifyResult> {
    const extracted = await this.extractDescriptor(imageBase64);
    return this.compareDescriptors(
      storedDescriptor,
      extracted.descriptor,
      thresholdPercent,
      extracted.detectionScore
    );
  }

  private mockExtractDescriptor(imageBase64: string): FaceExtractionResult {
    if (!imageBase64 || imageBase64.trim().length < 8) {
      throw new FaceValidationError('Imagem facial inválida.');
    }
    if (imageBase64.includes('MOCK_NO_FACE')) {
      throw new FaceValidationError(
        'Nenhum rosto detectado. Posicione o rosto dentro do círculo em local bem iluminado.'
      );
    }
    if (imageBase64.includes('MOCK_MULTI_FACE')) {
      throw new FaceValidationError(
        'Mais de um rosto detectado na câmera. Apenas o funcionário deve aparecer.'
      );
    }
    if (imageBase64.includes('MOCK_LOW_QUALITY')) {
      throw new FaceValidationError(
        'Rosto pouco nítido ou iluminação insuficiente. Tente novamente.'
      );
    }
    // Deterministic 128-dim embedding based on tag
    const seed = imageBase64.includes('MOCK_FACE_B') ? 0.5 : 0.1;
    const descriptor = Array.from({ length: 128 }, (_, i) =>
      i % 2 === 0 ? seed : -seed * 0.5
    );
    return { descriptor, detectionScore: 98 };
  }
}

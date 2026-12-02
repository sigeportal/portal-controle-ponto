import 'dart:convert';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import '../theme/app_theme.dart';

class FacialCaptureResult {
  final String imageBase64;
  final String thumbnailBase64;

  const FacialCaptureResult({
    required this.imageBase64,
    required this.thumbnailBase64,
  });
}

class FacialCaptureDialog extends StatefulWidget {
  const FacialCaptureDialog({
    super.key,
    required this.title,
    required this.buttonLabel,
    required this.onCaptured,
  });

  final String title;
  final String buttonLabel;
  final Future<String?> Function(FacialCaptureResult result) onCaptured;

  static Future<String?> show(
    BuildContext context, {
    required String title,
    required String buttonLabel,
    required Future<String?> Function(FacialCaptureResult result) onCaptured,
  }) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => FacialCaptureDialog(
        title: title,
        buttonLabel: buttonLabel,
        onCaptured: onCaptured,
      ),
    );
  }

  @override
  State<FacialCaptureDialog> createState() => _FacialCaptureDialogState();
}

class _FacialCaptureDialogState extends State<FacialCaptureDialog> {
  CameraController? _controller;
  bool _initializing = true;
  bool _processing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _initializing = false;
          _error = 'Nenhuma câmera encontrada neste dispositivo.';
        });
        return;
      }

      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final ctrl = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _controller = ctrl;
        _initializing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _error =
            'Não foi possível acessar a câmera. Verifique as permissões do navegador ou do sistema.';
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _captureAndSend() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || _processing) return;

    setState(() {
      _processing = true;
      _error = null;
    });

    try {
      final file = await ctrl.takePicture();
      final bytes = await file.readAsBytes();
      final processed = _encodeResized(bytes);

      final successMsg = await widget.onCaptured(processed);
      if (!mounted) return;
      Navigator.of(context).pop(successMsg ?? 'ok');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _processing = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  FacialCaptureResult _encodeResized(Uint8List rawBytes) {
    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) {
      return FacialCaptureResult(
        imageBase64: base64Encode(rawBytes),
        thumbnailBase64: '',
      );
    }

    final mainImg = decoded.width > 640
        ? img.copyResize(decoded, width: 640)
        : decoded;
    final mainJpg = img.encodeJpg(mainImg, quality: 82);

    final thumbImg = img.copyResize(decoded, width: 120);
    final thumbJpg = img.encodeJpg(thumbImg, quality: 65);

    return FacialCaptureResult(
      imageBase64: base64Encode(mainJpg),
      thumbnailBase64: base64Encode(thumbJpg),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.face_retouching_natural,
                      color: AppColors.emerald),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _processing ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Posicione o rosto dentro do círculo, em local bem iluminado.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 300,
                  height: 300,
                  color: AppColors.navy,
                  child: _buildPreview(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.redSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: AppColors.red,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed:
                        _processing ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: (_initializing ||
                            _controller == null ||
                            _processing)
                        ? null
                        : _captureAndSend,
                    icon: _processing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.camera_alt_outlined, size: 18),
                    label: Text(
                      _processing ? 'Verificando...' : widget.buttonLabel,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreview() {
    if (_initializing) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.emeraldLight),
            SizedBox(height: 10),
            Text(
              'Iniciando câmera...',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (_controller == null || !_controller!.value.isInitialized) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.videocam_off, color: Colors.white54, size: 42),
            SizedBox(height: 8),
            Text(
              'Câmera indisponível',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: _controller!.value.previewSize?.height ?? 300,
            height: _controller!.value.previewSize?.width ?? 300,
            child: CameraPreview(_controller!),
          ),
        ),
        IgnorePointer(
          child: CustomPaint(
            painter: _FaceCircleOverlayPainter(),
          ),
        ),
      ],
    );
  }
}

class _FaceCircleOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.37;

    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addOval(Rect.fromCircle(center: center, radius: radius))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.emeraldLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

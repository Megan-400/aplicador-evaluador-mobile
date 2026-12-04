import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../../core/theme/app_dimensions.dart';
import '../../../../../core/theme/app_radii.dart';
import '../../../../../core/theme/app_spacing.dart';
import 'student_group_qr_parser.dart';

/// Escanea el código QR compartido por el docente.
/// La pantalla devuelve mediante `Navigator.pop` el folio normalizado.
/// El contenido completo del QR no se almacena ni se registra.
class StudentGroupQrScannerScreen extends StatefulWidget {
  const StudentGroupQrScannerScreen({
    this.parse,
    this.title = 'Escanear código QR',
    super.key,
  });

  /// Si es null se interpreta como folio del alumno
  /// (comportamiento del inicio de sesión).
  final String Function(String rawValue)? parse;
  final String title;

  @override
  State<StudentGroupQrScannerScreen> createState() {
    return _StudentGroupQrScannerScreenState();
  }
}

class _StudentGroupQrScannerScreenState
    extends State<StudentGroupQrScannerScreen>
    with WidgetsBindingObserver {
  late final MobileScannerController _scannerController;

  bool _isProcessing = false;
  bool _isTorchEnabled = false;
  String? _errorMessage;
  String? _lastRejectedValue;
  DateTime? _lastRejectedAt;

  static const Duration _rejectionCooldown = Duration(seconds: 2);

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _scannerController = MobileScannerController(
      facing: CameraFacing.back,
      detectionSpeed: DetectionSpeed.noDuplicates,
      formats: const [BarcodeFormat.qrCode],
      torchEnabled: false,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        if (!_isProcessing) {
          _scannerController.start();
        }

      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _scannerController.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scannerController.dispose();

    super.dispose();
  }

  Future<void> _handleDetection(BarcodeCapture capture) async {
    if (_isProcessing || !mounted) {
      return;
    }

    String? rawValue;

    for (final barcode in capture.barcodes) {
      if (barcode.format != BarcodeFormat.qrCode) {
        continue;
      }

      final value = barcode.rawValue?.trim();

      if (value != null && value.isNotEmpty) {
        rawValue = value;
        break;
      }
    }

    if (rawValue == null) {
      return;
    }

    final now = DateTime.now();

    final recentlyRejected =
        rawValue == _lastRejectedValue &&
        _lastRejectedAt != null &&
        now.difference(_lastRejectedAt!) < _rejectionCooldown;

    if (recentlyRejected) {
      return;
    }

    try {
      final parser = widget.parse;
      final normalizedCode = parser != null
          ? parser(rawValue)
          : StudentGroupQrParser.parse(rawValue).groupFolio;

      if (!mounted) return;

      setState(() {
        _isProcessing = true;
        _errorMessage = null;
      });

      // La cámara solo se detiene después de validar correctamente.
      await _scannerController.stop();

      if (!mounted) return;

      Navigator.of(context).pop(normalizedCode);
    } on FormatException catch (error) {
      _lastRejectedValue = rawValue;
      _lastRejectedAt = now;

      if (!mounted) {
        return;
      }

      final message = error.message.isEmpty
          ? 'Este código QR no pertenece a BigBitByte.'
          : error.message;

      // Evita reconstrucciones continuas mientras la cámara
      // sigue detectando el mismo QR inválido.
      if (_errorMessage != message) {
        setState(() {
          _errorMessage = message;
        });
      }

      _clearRejectedMessageLater(rawValue);
    }
  }

  Future<void> _toggleTorch() async {
    await _scannerController.toggleTorch();

    if (!mounted) {
      return;
    }

    setState(() {
      _isTorchEnabled = !_isTorchEnabled;
    });
  }

  Future<void> _retryCamera() async {
    if (_isProcessing) {
      return;
    }

    setState(() {
      _errorMessage = null;
      _lastRejectedValue = null;
      _lastRejectedAt = null;
    });

    await _scannerController.stop();
    await _scannerController.start();
  }

  void _closeScanner() {
    if (!mounted) {
      return;
    }

    Navigator.of(context).pop();
  }

  Future<void> _clearRejectedMessageLater(String rejectedValue) async {
    await Future<void>.delayed(_rejectionCooldown);

    if (!mounted || _lastRejectedValue != rejectedValue) {
      return;
    }

    setState(() {
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.title),
        leading: IconButton(
          key: const Key('close-group-qr-scanner-button'),
          onPressed: _closeScanner,
          tooltip: 'Cerrar escáner',
          icon: const Icon(Icons.close),
        ),
        actions: [
          IconButton(
            key: const Key('toggle-group-qr-torch-button'),
            onPressed: _isProcessing ? null : _toggleTorch,
            tooltip: _isTorchEnabled ? 'Apagar linterna' : 'Encender linterna',
            icon: Icon(_isTorchEnabled ? Icons.flash_on : Icons.flash_off),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            key: const Key('student-group-mobile-scanner'),
            controller: _scannerController,
            onDetect: _handleDetection,
            errorBuilder: (context, error) {
              return _CameraUnavailableState(
                onRetry: _retryCamera,
                onClose: _closeScanner,
              );
            },
          ),
          const _ScannerOverlay(),
          SafeArea(
            child: Column(
              children: [
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.mobileHorizontal),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(AppRadii.card),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.20),
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.qr_code_scanner,
                          color: colors.primary,
                          size: AppDimensions.iconLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          _isProcessing
                              ? 'Validando código...'
                              : 'Apunta la cámara al QR '
                                    'compartido por tu docente.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        if (_errorMessage != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _errorMessage!,
                              key: const Key('group-qr-error-message'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.errorContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton.icon(
                          key: const Key('return-to-manual-folio-button'),
                          onPressed: _closeScanner,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white),
                          ),
                          icon: const Icon(Icons.keyboard_outlined),
                          label: const Text('Ingresar folio manualmente'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerOverlay extends StatelessWidget {
  const _ScannerOverlay();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(child: CustomPaint(painter: _ScannerOverlayPainter()));
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final shortestSide = size.shortestSide;

    final scanSize = (shortestSide * 0.68).clamp(220.0, 320.0);

    final scanRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.42),
      width: scanSize,
      height: scanSize,
    );

    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(scanRect, const Radius.circular(20)))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withValues(alpha: 0.55),
    );

    final borderPaint = Paint()
      ..color = const Color(0xFF3B82F6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;

    canvas.drawRRect(
      RRect.fromRectAndRadius(scanRect, const Radius.circular(20)),
      borderPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}

class _CameraUnavailableState extends StatelessWidget {
  const _CameraUnavailableState({required this.onRetry, required this.onClose});

  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ColoredBox(
      color: Colors.black,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.mobileHorizontal),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.no_photography_outlined,
                  color: Colors.white,
                  size: 56,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'No fue posible usar la cámara',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Revisa el permiso de cámara o '
                  'ingresa el folio manualmente.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  key: const Key('retry-group-qr-camera-button'),
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar cámara'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  key: const Key('camera-error-manual-entry-button'),
                  onPressed: onClose,
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  child: const Text('Ingresar folio manualmente'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

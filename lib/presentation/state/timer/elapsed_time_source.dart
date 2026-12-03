/// Fuente monotónica de tiempo transcurrido.
/// /// A diferencia del reloj de calendario del dispositivo, no resulta afectada por cambios
/// manuales en la fecha u hora del dispositivo.
abstract interface class ElapsedTimeSource {
  Duration get elapsed;

  void start();

  void stop();

  void reset();
}

/// Implementación basada en [Stopwatch].
class StopwatchElapsedTimeSource implements ElapsedTimeSource {
  final Stopwatch _stopwatch = Stopwatch();

  @override
  Duration get elapsed => _stopwatch.elapsed;

  @override
  void start() {
    _stopwatch.start();
  }

  @override
  void stop() {
    _stopwatch.stop();
  }

  @override
  void reset() {
    _stopwatch.reset();
  }
}

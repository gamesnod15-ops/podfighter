import 'package:flutter/foundation.dart';

class PerformanceMetrics {
  final int fps;
  final double gpuTime;
  final double cpuTime;
  final double memoryMB;
  final DateTime timestamp;
  final String deviceInfo;

  PerformanceMetrics({
    required this.fps,
    required this.gpuTime,
    required this.cpuTime,
    required this.memoryMB,
    required this.timestamp,
    required this.deviceInfo,
  });

  @override
  String toString() {
    return 'FPS: $fps | GPU: ${gpuTime.toStringAsFixed(2)}ms | CPU: ${cpuTime.toStringAsFixed(2)}ms | Memory: ${memoryMB.toStringAsFixed(1)}MB';
  }
}

class PerformanceService {
  static final PerformanceService _instance = PerformanceService._internal();
  final List<PerformanceMetrics> _metricsHistory = [];
  int _frameCount = 0;
  DateTime _lastFpsCheck = DateTime.now();
  int _currentFps = 0;
  bool _isRecording = false;

  PerformanceService._internal();

  factory PerformanceService() {
    return _instance;
  }

  void startRecording() {
    _isRecording = true;
    _frameCount = 0;
    _lastFpsCheck = DateTime.now();
    if (kDebugMode) {
      print('[Performance] Recording started');
    }
  }

  void stopRecording() {
    _isRecording = false;
    if (kDebugMode) {
      print('[Performance] Recording stopped. Total frames: $_frameCount');
      printStats();
    }
  }

  void recordFrame(Duration frameTime) {
    if (!_isRecording) return;

    _frameCount++;
    final now = DateTime.now();
    final elapsed = now.difference(_lastFpsCheck).inMilliseconds;

    if (elapsed >= 1000) {
      _currentFps = (_frameCount * 1000 / elapsed).round();
      _frameCount = 0;
      _lastFpsCheck = now;

      if (kDebugMode) {
        print(
          '[Performance] Current FPS: $_currentFps | Frame time: ${frameTime.inMilliseconds}ms',
        );
      }
    }
  }

  void printStats() {
    if (_metricsHistory.isEmpty) {
      debugPrint('[Performance] No metrics recorded');
      return;
    }

    final avgFps =
        _metricsHistory.map((m) => m.fps).reduce((a, b) => a + b) ~/
        _metricsHistory.length;
    final maxGpuTime = _metricsHistory
        .map((m) => m.gpuTime)
        .reduce((a, b) => a > b ? a : b);
    final avgMemory =
        _metricsHistory.map((m) => m.memoryMB).reduce((a, b) => a + b) /
        _metricsHistory.length;

    debugPrint('''
╔════════════════════════════════════════╗
║        Performance Statistics          ║
╠════════════════════════════════════════╣
║ Average FPS:         $avgFps
║ Peak GPU Time:       ${maxGpuTime.toStringAsFixed(2)}ms
║ Average Memory:      ${avgMemory.toStringAsFixed(1)}MB
║ Samples:             ${_metricsHistory.length}
╚════════════════════════════════════════╝
    ''');
  }

  int get currentFps => _currentFps;
  bool get isRecording => _isRecording;
  List<PerformanceMetrics> get metricsHistory =>
      List.unmodifiable(_metricsHistory);
}

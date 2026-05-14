import 'dart:async';
import 'package:flutter/material.dart';
import 'package:proximity_sensor/proximity_sensor.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'rest_timer_screen.dart';
import 'workout_summary_screen.dart';

class PushupWorkoutScreen extends StatefulWidget {
  final int repsPerSet;
  final int totalSets;
  final int restSeconds;

  const PushupWorkoutScreen({
    super.key,
    required this.repsPerSet,
    required this.totalSets,
    required this.restSeconds,
  });

  @override
  State<PushupWorkoutScreen> createState() => _PushupWorkoutScreenState();
}

class _PushupWorkoutScreenState extends State<PushupWorkoutScreen> {
  int _currentSet = 1;
  int _currentReps = 0;
  bool _isWorkoutActive = false;
  bool _isCountdownActive = true;
  int _countdown = 5;
  Timer? _countdownTimer;

  StreamSubscription<int>? _proximitySubscription;
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;

  // Detection state
  bool _isNear = false;
  DateTime _lastRepTime = DateTime.now();

  // Accelerometer-based detection (primary)
  final List<double> _zHistory = [];
  double _zBaseline = 0;
  bool _impactDetected = false;
  String _detectionSource = '';

  // Statistics
  final DateTime _workoutStartTime = DateTime.now();
  final List<int> _repsPerSetCompleted = [];
  final List<Duration> _setDurations = [];
  DateTime _setStartTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _startCountdown();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _proximitySubscription?.cancel();
    _accelerometerSubscription?.cancel();
    WakelockPlus.disable();
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _countdown--;
      });
      if (_countdown <= 0) {
        timer.cancel();
        setState(() {
          _isCountdownActive = false;
        });
        _startWorkout();
      }
    });
  }

  void _startWorkout() {
    setState(() {
      _isWorkoutActive = true;
      _setStartTime = DateTime.now();
    });
    _startSensorListening();
  }

  void _startSensorListening() {
    // Listen to proximity sensor
    _proximitySubscription?.cancel();
    _proximitySubscription = ProximitySensor.events.listen(_onProximityData);

    // Also listen to accelerometer as backup
    _accelerometerSubscription?.cancel();
    _accelerometerSubscription =
        accelerometerEventStream(samplingPeriod: const Duration(milliseconds: 50))
            .listen(_onAccelerometerData);
  }

  void _onProximityData(int event) {
    if (!_isWorkoutActive) return;

    bool isNearNow = event > 0;

    if (isNearNow == _isNear) return;

    final now = DateTime.now();

    // Proximity: count when body approaches then moves away
    if (_isNear && !isNearNow) {
      if (now.difference(_lastRepTime).inMilliseconds > 1000) {
        _lastRepTime = now;
        _detectionSource = 'Proximidade';
        _countRep();
      }
    }

    setState(() {
      _isNear = isNearNow;
    });
  }

  void _onAccelerometerData(AccelerometerEvent event) {
    if (!_isWorkoutActive) return;

    // Primary detection: when phone is on the floor during push-ups,
    // the Z-axis picks up vibration from body impact near the phone.
    // We detect a spike (impact going down) followed by stabilization (going up).

    double z = event.z;

    _zHistory.add(z);
    if (_zHistory.length > 15) _zHistory.removeAt(0);
    if (_zHistory.length < 8) {
      _zBaseline = z;
      return;
    }

    // Calculate smoothed Z and variance to detect impact vibration
    double avg = _zHistory.reduce((a, b) => a + b) / _zHistory.length;
    double variance = _zHistory.map((v) => (v - avg) * (v - avg)).reduce((a, b) => a + b) / _zHistory.length;

    final now = DateTime.now();
    if (now.difference(_lastRepTime).inMilliseconds < 1200) return;

    // Detect vibration/impact: variance spikes when the floor shakes
    // from the push-up movement nearby
    if (variance > 1.5 && !_impactDetected) {
      _impactDetected = true;
    }

    // After impact, wait for stabilization (variance drops) to count rep
    if (_impactDetected && variance < 0.5) {
      _impactDetected = false;
      _lastRepTime = now;
      _detectionSource = 'Movimento';
      _countRep();
    }
  }

  void _countRep() {
    if (!_isWorkoutActive) return;

    setState(() {
      _currentReps++;
    });

    if (_currentReps >= widget.repsPerSet) {
      _completeSet();
    }
  }

  void _completeSet() {
    _proximitySubscription?.cancel();
    _accelerometerSubscription?.cancel();
    final setDuration = DateTime.now().difference(_setStartTime);
    _repsPerSetCompleted.add(_currentReps);
    _setDurations.add(setDuration);

    if (_currentSet >= widget.totalSets) {
      setState(() {
        _isWorkoutActive = false;
      });
      _showSummary();
    } else {
      setState(() {
        _isWorkoutActive = false;
      });
      _showRestTimer();
    }
  }

  void _showRestTimer() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RestTimerScreen(
          restSeconds: widget.restSeconds,
          currentSet: _currentSet,
          totalSets: widget.totalSets,
        ),
      ),
    ).then((_) {
      setState(() {
        _currentSet++;
        _currentReps = 0;
        _setStartTime = DateTime.now();
        _isWorkoutActive = true;
      });
      _startSensorListening();
    });
  }

  void _showSummary() {
    final totalDuration = DateTime.now().difference(_workoutStartTime);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => WorkoutSummaryScreen(
          exerciseType: 'Flexão Inteligente',
          repsPerSet: _repsPerSetCompleted,
          setDurations: _setDurations,
          totalDuration: totalDuration,
          targetRepsPerSet: widget.repsPerSet,
          targetSets: widget.totalSets,
        ),
      ),
    );
  }

  void _manualCount() {
    _countRep();
  }

  void _skipSet() {
    _completeSet();
  }

  @override
  Widget build(BuildContext context) {
    if (_isCountdownActive) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Flexão Inteligente'),
          centerTitle: true,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.phone_android, size: 64, color: Colors.blueAccent),
              const SizedBox(height: 24),
              const Text(
                'Posicione o celular no chão\ncom a tela para cima',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 40),
              Text(
                '$_countdown',
                style: const TextStyle(
                  fontSize: 72,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueAccent,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Preparando...',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    final progress = _currentReps / widget.repsPerSet;

    return Scaffold(
      appBar: AppBar(
        title: Text('Série $_currentSet de ${widget.totalSets}'),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: _skipSet,
            child: const Text('Pular'),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.pan_tool,
                size: 48,
                color: Colors.blueAccent,
              ),
              const SizedBox(height: 8),
              const Text(
                'FLEXÃO INTELIGENTE',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: 200,
                height: 200,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 200,
                      height: 200,
                      child: CircularProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        strokeWidth: 12,
                        backgroundColor: Colors.grey.shade800,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.blueAccent,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$_currentReps',
                          style: const TextStyle(
                            fontSize: 64,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'de ${widget.repsPerSet}',
                          style: const TextStyle(
                            fontSize: 18,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: (_isNear || _impactDetected)
                      ? Colors.green.withOpacity(0.2)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Text(
                      _impactDetected
                          ? '💪 Movimento detectado!'
                          : _isNear
                              ? '⬇️ Proximidade detectada'
                              : 'Faça flexões perto do celular',
                      style: TextStyle(
                        fontSize: 16,
                        color: (_isNear || _impactDetected) ? Colors.green : Colors.grey,
                      ),
                    ),
                    if (_detectionSource.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Última: $_detectionSource',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 32),
              OutlinedButton.icon(
                onPressed: _isWorkoutActive ? _manualCount : null,
                icon: const Icon(Icons.add),
                label: const Text('Contar Manualmente'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Série $_currentSet / ${widget.totalSets}',
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

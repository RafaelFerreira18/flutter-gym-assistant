import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'rest_timer_screen.dart';
import 'workout_summary_screen.dart';

class SquatWorkoutScreen extends StatefulWidget {
  final int repsPerSet;
  final int totalSets;
  final int restSeconds;

  const SquatWorkoutScreen({
    super.key,
    required this.repsPerSet,
    required this.totalSets,
    required this.restSeconds,
  });

  @override
  State<SquatWorkoutScreen> createState() => _SquatWorkoutScreenState();
}

class _SquatWorkoutScreenState extends State<SquatWorkoutScreen> {
  int _currentSet = 1;
  int _currentReps = 0;
  bool _isWorkoutActive = false;
  bool _isWorkoutComplete = false;

  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;

  // Squat detection state
  final List<double> _zHistory = [];
  bool _goingDown = false;
  bool _wasStable = true;
  DateTime _lastRepTime = DateTime.now();
  double _peakDiff = 0;

  // Statistics
  final DateTime _workoutStartTime = DateTime.now();
  final List<int> _repsPerSetCompleted = [];
  final List<Duration> _setDurations = [];
  DateTime _setStartTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _startWorkout();
  }

  @override
  void dispose() {
    _accelerometerSubscription?.cancel();
    WakelockPlus.disable();
    super.dispose();
  }

  void _startWorkout() {
    setState(() {
      _isWorkoutActive = true;
      _setStartTime = DateTime.now();
    });
    _startSensorListening();
  }

  void _startSensorListening() {
    _accelerometerSubscription?.cancel();
    _accelerometerSubscription =
        accelerometerEventStream(samplingPeriod: const Duration(milliseconds: 50))
            .listen(_onAccelerometerData);
  }

  void _onAccelerometerData(AccelerometerEvent event) {
    if (!_isWorkoutActive) return;

    // Squat detection using smoothed Z-axis values.
    // We keep a rolling window and compare the average to detect
    // a full down-then-up movement cycle.

    double z = event.z;

    // Keep a rolling window of 10 samples (~500ms at 50ms interval)
    _zHistory.add(z);
    if (_zHistory.length > 10) _zHistory.removeAt(0);
    if (_zHistory.length < 5) return;

    // Smoothed value (average of last samples)
    double smoothedZ = _zHistory.reduce((a, b) => a + b) / _zHistory.length;

    // Debounce: minimum 1200ms between reps (a real squat takes ~2s)
    final now = DateTime.now();
    if (now.difference(_lastRepTime).inMilliseconds < 1200) return;

    // Calculate how much Z changed from the start of the window
    double baseline = _zHistory.first;
    double delta = smoothedZ - baseline;

    // Detect significant downward acceleration (going down into squat)
    if (delta < -3.5 && !_goingDown) {
      _goingDown = true;
      _peakDiff = delta;
    }

    // Track deepest point
    if (_goingDown && delta < _peakDiff) {
      _peakDiff = delta;
    }

    // Detect return to upright (standing back up) after going down
    // Requires the movement to have had a significant peak
    if (_goingDown && delta > -1.0 && _peakDiff < -4.0) {
      _goingDown = false;
      _peakDiff = 0;
      _lastRepTime = now;
      _countRep();
    }
  }

  void _countRep() {
    if (!_isWorkoutActive) return;

    setState(() {
      _currentReps++;
    });

    // Check if set is complete
    if (_currentReps >= widget.repsPerSet) {
      _completeSet();
    }
  }

  void _completeSet() {
    _accelerometerSubscription?.cancel();
    final setDuration = DateTime.now().difference(_setStartTime);
    _repsPerSetCompleted.add(_currentReps);
    _setDurations.add(setDuration);

    if (_currentSet >= widget.totalSets) {
      // Workout complete
      setState(() {
        _isWorkoutActive = false;
        _isWorkoutComplete = true;
      });
      _showSummary();
    } else {
      // Rest between sets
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
      // Start next set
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
          exerciseType: 'Agachamento',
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
                Icons.arrow_downward,
                size: 48,
                color: Colors.deepOrange,
              ),
              const SizedBox(height: 8),
              const Text(
                'AGACHAMENTO',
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
                          Colors.deepOrange,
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
              Text(
                _isWorkoutActive
                    ? 'Faça agachamentos com o celular no bolso'
                    : 'Preparando...',
                style: const TextStyle(fontSize: 16, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              // Manual count button as fallback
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

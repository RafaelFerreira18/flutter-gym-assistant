import 'package:flutter/material.dart';
import 'squat_workout_screen.dart';

class WorkoutConfigScreen extends StatefulWidget {
  const WorkoutConfigScreen({super.key});

  @override
  State<WorkoutConfigScreen> createState() => _WorkoutConfigScreenState();
}

class _WorkoutConfigScreenState extends State<WorkoutConfigScreen> {
  int _repsPerSet = 10;
  int _totalSets = 3;
  int _restSeconds = 30;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurar Agachamento'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            const Text(
              'Repetições por série',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  onPressed: () {
                    if (_repsPerSet > 1) {
                      setState(() => _repsPerSet--);
                    }
                  },
                  icon: const Icon(Icons.remove_circle_outline, size: 32),
                ),
                Text(
                  '$_repsPerSet',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() => _repsPerSet++);
                  },
                  icon: const Icon(Icons.add_circle_outline, size: 32),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Total de séries',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  onPressed: () {
                    if (_totalSets > 1) {
                      setState(() => _totalSets--);
                    }
                  },
                  icon: const Icon(Icons.remove_circle_outline, size: 32),
                ),
                Text(
                  '$_totalSets',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() => _totalSets++);
                  },
                  icon: const Icon(Icons.add_circle_outline, size: 32),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Descanso entre séries (segundos)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Slider(
              value: _restSeconds.toDouble(),
              min: 10,
              max: 120,
              divisions: 22,
              label: '${_restSeconds}s',
              onChanged: (value) {
                setState(() => _restSeconds = value.round());
              },
            ),
            Text(
              '$_restSeconds segundos',
              style: const TextStyle(fontSize: 16),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SquatWorkoutScreen(
                        repsPerSet: _repsPerSet,
                        totalSets: _totalSets,
                        restSeconds: _restSeconds,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Iniciar Treino',
                  style: TextStyle(fontSize: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

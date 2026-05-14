import 'package:flutter/material.dart';

class WorkoutSummaryScreen extends StatelessWidget {
  final String exerciseType;
  final List<int> repsPerSet;
  final List<Duration> setDurations;
  final Duration totalDuration;
  final int targetRepsPerSet;
  final int targetSets;

  const WorkoutSummaryScreen({
    super.key,
    required this.exerciseType,
    required this.repsPerSet,
    required this.setDurations,
    required this.totalDuration,
    required this.targetRepsPerSet,
    required this.targetSets,
  });

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '${minutes}m ${seconds}s';
  }

  int get totalReps => repsPerSet.fold(0, (sum, r) => sum + r);
  int get totalTargetReps => targetRepsPerSet * targetSets;
  double get completionRate => totalTargetReps > 0 ? (totalReps / totalTargetReps * 100) : 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Resumo do Treino'),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Center(
              child: Column(
                children: [
                  const Icon(
                    Icons.emoji_events,
                    size: 72,
                    color: Colors.amber,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Treino Concluído!',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    exerciseType,
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Stats cards
            _buildStatCard(
              'Total de Repetições',
              '$totalReps / $totalTargetReps',
              Icons.repeat,
              Colors.deepOrange,
            ),
            const SizedBox(height: 12),
            _buildStatCard(
              'Séries Completadas',
              '${repsPerSet.length} / $targetSets',
              Icons.format_list_numbered,
              Colors.blueAccent,
            ),
            const SizedBox(height: 12),
            _buildStatCard(
              'Tempo Total',
              _formatDuration(totalDuration),
              Icons.timer,
              Colors.green,
            ),
            const SizedBox(height: 12),
            _buildStatCard(
              'Taxa de Conclusão',
              '${completionRate.toStringAsFixed(1)}%',
              Icons.pie_chart,
              Colors.purple,
            ),
            const SizedBox(height: 24),

            // Per-set breakdown
            const Text(
              'Detalhes por Série',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(repsPerSet.length, (index) {
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.deepOrange.withOpacity(0.2),
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.deepOrange,
                      ),
                    ),
                  ),
                  title: Text('${repsPerSet[index]} repetições'),
                  subtitle: Text('Duração: ${_formatDuration(setDurations[index])}'),
                  trailing: Icon(
                    repsPerSet[index] >= targetRepsPerSet
                        ? Icons.check_circle
                        : Icons.remove_circle_outline,
                    color: repsPerSet[index] >= targetRepsPerSet
                        ? Colors.green
                        : Colors.orange,
                  ),
                ),
              );
            }),

            const SizedBox(height: 32),

            // Return button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepOrange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Voltar ao Início',
                  style: TextStyle(fontSize: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(icon, size: 36, color: color),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

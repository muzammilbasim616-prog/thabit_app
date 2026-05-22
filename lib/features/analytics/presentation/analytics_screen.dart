import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../prayers/presentation/qada_screen.dart'; // For pendingQadaProvider
import 'analytics_controller.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingQadaAsync = ref.watch(pendingQadaProvider);
    final consistencyAsync = ref.watch(weeklyConsistencyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Consistency Overview', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            consistencyAsync.when(
              data: (rates) => _buildConsistencyChart(context, rates),
              loading: () => const SizedBox(height: 200, child: Center(child: CircularProgressIndicator())),
              error: (e, __) => SizedBox(height: 200, child: Center(child: Text('Error: $e'))),
            ),
            const SizedBox(height: 32),
            Text('Prayer Stats', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            pendingQadaAsync.when(
              data: (qadaList) => _buildStatCard(
                context, 
                title: 'Pending Qada', 
                value: qadaList.length.toString(), 
                icon: Icons.restore, 
                color: Colors.orange,
              ),
              loading: () => const CircularProgressIndicator(),
              error: (_, __) => const Text('Error loading stats'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConsistencyChart(BuildContext context, List<double> rates) {
    final today = DateTime.now();
    final days = List.generate(7, (i) => DateFormat('E').format(today.subtract(Duration(days: 6 - i))));

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: 100,
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (value >= 0 && value < days.length) {
                    return Text(days[value.toInt()]);
                  }
                  return const Text('');
                },
              ),
            ),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(7, (i) => _makeGroupData(i, rates[i], context)),
        ),
      ),
    );
  }

  BarChartGroupData _makeGroupData(int x, double y, BuildContext context) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: Theme.of(context).colorScheme.primary,
          width: 16,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }

  Widget _buildStatCard(BuildContext context, {required String title, required String value, required IconData icon, required Color color}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                Text(title, style: const TextStyle(fontSize: 14, color: Colors.grey)),
              ],
            )
          ],
        ),
      ),
    );
  }
}

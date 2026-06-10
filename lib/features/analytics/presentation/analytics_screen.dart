import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'dart:math';

import '../../prayers/presentation/qada_screen.dart'; // For pendingQadaProvider
import 'analytics_controller.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingQadaAsync = ref.watch(pendingQadaProvider);
    final timeRange = ref.watch(analyticsTimeRangeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTimeRangeToggle(context, ref, timeRange),
            const SizedBox(height: 32),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Consistency Trends', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                Text('◁ Swipe for past', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              ],
            ),
            const SizedBox(height: 16),
            
            _buildChartSection(context, timeRange, ref),
            
            const SizedBox(height: 32),
            Text('Overview', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            
            pendingQadaAsync.when(
              data: (qadaList) => _buildStatCard(
                context, 
                title: 'Pending Qada', 
                value: qadaList.length.toString(), 
                icon: Icons.restore, 
                color: Colors.orange,
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const Text('Error loading stats'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeRangeToggle(BuildContext context, WidgetRef ref, AnalyticsTimeRange currentRange) {
    return Center(
      child: SegmentedButton<AnalyticsTimeRange>(
        segments: const [
          ButtonSegment(
            value: AnalyticsTimeRange.week,
            label: Text('Last 7 Days'),
          ),
          ButtonSegment(
            value: AnalyticsTimeRange.month,
            label: Text('Last 30 Days'),
          ),
        ],
        selected: {currentRange},
        onSelectionChanged: (Set<AnalyticsTimeRange> newSelection) {
          ref.read(analyticsTimeRangeProvider.notifier).state = newSelection.first;
        },
      ),
    );
  }

  Widget _buildChartSection(
    BuildContext context, 
    AnalyticsTimeRange timeRange, 
    WidgetRef ref
  ) {
    return Card(
      elevation: 2,
      shadowColor: Theme.of(context).colorScheme.shadow.withAlpha(50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLegendItem(context, 'Habits', Theme.of(context).colorScheme.primary),
                const SizedBox(width: 24),
                _buildLegendItem(context, 'Prayers', Colors.teal),
              ],
            ),
            const SizedBox(height: 32),
            SizedBox(
              height: 220,
              child: PageView.builder(
                reverse: true, // Swipe left to go back in time
                itemBuilder: (context, offset) {
                  final habitAsync = ref.watch(habitConsistencyProvider(offset));
                  final prayerAsync = ref.watch(prayerConsistencyProvider(offset));

                  if (habitAsync.isLoading || prayerAsync.isLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  
                  if (habitAsync.hasError || prayerAsync.hasError) {
                    return const Center(child: Text('Error loading chart data'));
                  }
                  
                  final habitRates = habitAsync.value ?? [];
                  final prayerRates = prayerAsync.value ?? [];
                  
                  if (habitRates.isEmpty && prayerRates.isEmpty) {
                    return const Center(child: Text('No data'));
                  }

                  return _buildLineChart(context, timeRange, habitRates, prayerRates, offset);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(BuildContext context, String label, Color color) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildLineChart(BuildContext context, AnalyticsTimeRange timeRange, List<double> habitRates, List<double> prayerRates, int offset) {
    final isWeek = timeRange == AnalyticsTimeRange.week;
    
    // Calculate the end date and days count for this specific page offset
    DateTime endDate;
    int daysCount;
    if (isWeek) {
      daysCount = 7;
      final now = DateTime.now();
      final currentSunday = now.add(Duration(days: 7 - now.weekday));
      endDate = currentSunday.subtract(Duration(days: offset * daysCount));
    } else {
      final now = DateTime.now();
      final targetMonth = DateTime(now.year, now.month - offset, 1);
      final nextMonth = DateTime(targetMonth.year, targetMonth.month + 1, 1);
      endDate = nextMonth.subtract(const Duration(days: 1));
      daysCount = endDate.day;
    }
    
    final limit = min(daysCount, min(habitRates.length, prayerRates.length));

    final habitSpots = <FlSpot>[];
    final prayerSpots = <FlSpot>[];

    for (int i = 0; i < limit; i++) {
      if (habitRates[i] < 0) {
        habitSpots.add(FlSpot.nullSpot);
      } else {
        habitSpots.add(FlSpot(i.toDouble(), habitRates[i]));
      }

      if (prayerRates[i] < 0) {
        prayerSpots.add(FlSpot.nullSpot);
      } else {
        prayerSpots.add(FlSpot(i.toDouble(), prayerRates[i]));
      }
    }

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (daysCount - 1).toDouble(),
        minY: 0,
        maxY: 100,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 25,
          getDrawingHorizontalLine: (value) => FlLine(
            color: Theme.of(context).colorScheme.outlineVariant.withAlpha(100),
            strokeWidth: 1,
            dashArray: [5, 5]
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 25,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                if (value == 0 || value == 100) return const SizedBox.shrink();
                return Text('${value.toInt()}%', style: TextStyle(color: Colors.grey.shade600, fontSize: 12));
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: isWeek ? 1 : 6,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= daysCount) return const SizedBox.shrink();
                
                final date = DateTime(endDate.year, endDate.month, endDate.day).subtract(Duration(days: daysCount - 1 - index));
                
                Widget text;
                if (isWeek) {
                  text = Text(DateFormat('E').format(date), style: TextStyle(color: Colors.grey.shade600, fontSize: 12));
                } else {
                  text = Text(DateFormat('d MMM').format(date), style: TextStyle(color: Colors.grey.shade600, fontSize: 10));
                }
                
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: text,
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: habitSpots,
            isCurved: true,
            color: Theme.of(context).colorScheme.primary,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(show: isWeek),
            belowBarData: BarAreaData(
              show: true,
              color: Theme.of(context).colorScheme.primary.withAlpha(20),
            ),
          ),
          LineChartBarData(
            spots: prayerSpots,
            isCurved: true,
            color: Colors.teal,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(show: isWeek),
            belowBarData: BarAreaData(
              show: true,
              color: Colors.teal.withAlpha(20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, {required String title, required String value, required IconData icon, required Color color}) {
    return Card(
      elevation: 2,
      shadowColor: Theme.of(context).colorScheme.shadow.withAlpha(50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withAlpha(25),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(width: 24),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                Text(title, style: TextStyle(fontSize: 15, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
              ],
            )
          ],
        ),
      ),
    );
  }
}

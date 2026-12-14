import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_keys.dart';
import '../../core/utils/formatters.dart';
import '../../models/daily_stats.dart';
import '../../services/stats_service.dart';
import '../../widgets/common_widgets.dart';

/// Statistiques du restaurant sur 7 jours (maquette 15).
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  late final Stream<List<DailyStats>> _stream = context
      .read<StatsService>()
      .parJour(jours: 7);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistiques')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          StreamBody<List<DailyStats>>(
            stream: _stream,
            builder: (context, days) {
              final commandes = days.fold<int>(0, (s, d) => s + d.commandes);
              final servis = days.fold<int>(0, (s, d) => s + d.servis);
              final annulees = days.fold<int>(0, (s, d) => s + d.annulees);
              final midi = days.fold<int>(0, (s, d) => s + d.servisMidi);
              final soir = days.fold<int>(0, (s, d) => s + d.servisSoir);
              final maxValue = math.max(
                1,
                days.fold<int>(
                  0,
                  (m, d) => math.max(m, math.max(d.commandes, d.servis)),
                ),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '7 derniers jours',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          InfoRow(
                            label: 'Repas commandés',
                            value: '$commandes',
                            strong: true,
                          ),
                          InfoRow(
                            label: 'Repas servis',
                            value: '$servis',
                            strong: true,
                          ),
                          InfoRow(
                            label: 'Commandes annulées',
                            value: '$annulees',
                          ),
                          InfoRow(label: 'Servis au déjeuner', value: '$midi'),
                          InfoRow(label: 'Servis au dîner', value: '$soir'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Par jour',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: const [
                      _Legend(color: AppColors.navy, label: 'Commandés'),
                      SizedBox(width: 16),
                      _Legend(color: AppColors.primary, label: 'Servis'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final d in days) _DayBars(day: d, maxValue: maxValue),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _DayBars extends StatelessWidget {
  final DailyStats day;
  final int maxValue;
  const _DayBars({required this.day, required this.maxValue});

  Widget _bar(BuildContext context, int value, Color color) {
    return Row(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) => Align(
              alignment: Alignment.centerLeft,
              child: Container(
                height: 10,
                width: math.max(
                  value == 0 ? 0 : 4,
                  c.maxWidth * value / maxValue,
                ),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 32,
          child: Text(
            '$value',
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final label = isValidDateKey(day.dateKey)
        ? formatDateFr(parseDateKey(day.dateKey))
        : day.dateKey;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                _bar(context, day.commandes, AppColors.navy),
                const SizedBox(height: 4),
                _bar(context, day.servis, AppColors.primary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/date_utils.dart';
import '../../../core/utils/money.dart';
import 'home_providers.dart';

/// "Pengeluaran 7 Hari" line chart, mengikuti dashboard FigCraft.
class WeeklySpendingChart extends ConsumerStatefulWidget {
  const WeeklySpendingChart({super.key});

  @override
  ConsumerState<WeeklySpendingChart> createState() =>
      _WeeklySpendingChartState();
}

class _WeeklySpendingChartState extends ConsumerState<WeeklySpendingChart> {
  SpendingRange _range = SpendingRange.thisWeek;
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = ref.watch(weeklySpendingProvider(_range));
    final today = DateTime.now();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: data.when(
        loading: () => const SizedBox(height: 180),
        error: (error, _) => const SizedBox(
          height: 180,
          child: Center(child: Text('Grafik tidak bisa dimuat.')),
        ),
        data: (spending) {
          final defaultIndex = _range == SpendingRange.thisWeek
              ? today.weekday - 1
              : spending.days.length - 1;
          final index = (_selected != null && _selected! < spending.days.length)
              ? _selected!
              : defaultIndex;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengeluaran 7 Hari',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatRupiah(spending.total),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  DropdownButton<SpendingRange>(
                    value: _range,
                    underline: const SizedBox.shrink(),
                    borderRadius: BorderRadius.circular(16),
                    items: const [
                      DropdownMenuItem(
                        value: SpendingRange.thisWeek,
                        child: Text('Minggu Ini'),
                      ),
                      DropdownMenuItem(
                        value: SpendingRange.last7,
                        child: Text('7 Hari Terakhir'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _range = value;
                        _selected = null;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Semantics(
                label:
                    'Grafik pengeluaran 7 hari, total '
                    '${formatRupiah(spending.total)}',
                child: LayoutBuilder(
                  builder: (context, constraints) => GestureDetector(
                    onTapDown: (details) => _selectAt(
                      details.localPosition,
                      constraints.maxWidth,
                      spending,
                    ),
                    child: SizedBox(
                      height: 160,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _SpendingPainter(
                          days: spending.days,
                          selectedIndex: index,
                          lineColor: theme.colorScheme.primary,
                          gridColor: theme.colorScheme.outlineVariant,
                          bandColor: theme.colorScheme.primary,
                          strokeColor: theme.colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (final day in spending.days)
                    Expanded(
                      child: Text(
                        shortDay(day.date),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: day == spending.days[index]
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant,
                          fontWeight: day == spending.days[index]
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  void _selectAt(Offset position, double width, WeeklySpending spending) {
    final step = _plotStep(width);
    final index = ((position.dx - _plotLeft) / step).round().clamp(
      0,
      spending.days.length - 1,
    );
    setState(() => _selected = index);
  }
}

double _plotLeft = 6;
double _plotRight = 6;
double _plotStep(double width) => (width - _plotLeft - _plotRight) / 6;

class _SpendingPainter extends CustomPainter {
  const _SpendingPainter({
    required this.days,
    required this.selectedIndex,
    required this.lineColor,
    required this.gridColor,
    required this.bandColor,
    required this.strokeColor,
  });

  final List<DailySpend> days;
  final int selectedIndex;
  final Color lineColor;
  final Color gridColor;
  final Color bandColor;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    const top = 48.0;
    const bottom = 8.0;
    final plotTop = top;
    final plotBottom = size.height - bottom;
    final maxAmount = days.fold(
      1,
      (max, day) => day.amount > max ? day.amount : max,
    );
    final points = <Offset>[
      for (var index = 0; index < days.length; index++)
        Offset(
          _plotLeft + index * _plotStep(size.width),
          plotBottom -
              (days[index].amount / maxAmount) * (plotBottom - plotTop),
        ),
    ];

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    for (var line = 0; line < 4; line++) {
      final y = plotTop + (plotBottom - plotTop) * line / 3;
      canvas.drawLine(
        Offset(_plotLeft, y),
        Offset(size.width - _plotRight, y),
        gridPaint,
      );
    }

    // Highlight column for the selected day.
    final step = _plotStep(size.width);
    final band = Rect.fromCenter(
      center: Offset(points[selectedIndex].dx, (plotTop + plotBottom) / 2),
      width: step * 0.8,
      height: plotBottom - plotTop,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(band, const Radius.circular(10)),
      Paint()..color = bandColor.withValues(alpha: 0.08),
    );

    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var index = 1; index < points.length; index++) {
      final previous = points[index - 1];
      final current = points[index];
      final midX = (previous.dx + current.dx) / 2;
      path.cubicTo(midX, previous.dy, midX, current.dy, current.dx, current.dy);
    }
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = lineColor;
    canvas.drawCircle(points[selectedIndex], 5, dotPaint);
    canvas.drawCircle(
      points[selectedIndex],
      5,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    _drawTooltip(
      canvas: canvas,
      text: formatRupiah(days[selectedIndex].amount),
      anchor: points[selectedIndex],
      size: size,
      lineColor: lineColor,
      strokeColor: strokeColor,
    );
  }

  void _drawTooltip({
    required Canvas canvas,
    required String text,
    required Offset anchor,
    required Size size,
    required Color lineColor,
    required Color strokeColor,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: strokeColor,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    const padding = EdgeInsets.symmetric(horizontal: 10, vertical: 6);
    final width = painter.width + padding.horizontal;
    final height = painter.height + padding.vertical;
    final rawLeft = anchor.dx - width / 2;
    final left = rawLeft.clamp(0.0, size.width - width);
    final top = (anchor.dy - height - 14).clamp(0.0, size.height - height);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, width, height),
        const Radius.circular(12),
      ),
      Paint()..color = lineColor,
    );
    painter.paint(canvas, Offset(left + padding.left, top + padding.top));
  }

  @override
  bool shouldRepaint(_SpendingPainter oldDelegate) =>
      oldDelegate.days != days ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.lineColor != lineColor;
}

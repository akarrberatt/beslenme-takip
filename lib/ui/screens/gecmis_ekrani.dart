import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../domain/domain.dart';
import '../format.dart';
import '../providers/ui_providers.dart';
import '../strings.dart';
import '../widgets/common.dart';
import '../widgets/durumlar.dart';

class GecmisEkrani extends ConsumerStatefulWidget {
  const GecmisEkrani({super.key});

  @override
  ConsumerState<GecmisEkrani> createState() => _GecmisEkraniState();
}

class _GecmisEkraniState extends ConsumerState<GecmisEkrani> {
  int _gun = 7;
  bool _tablo = false;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final points = ref.watch(historyPointsProvider(_gun));
    final plan = ref.watch(dailyPlanProvider);
    final weights = ref.watch(weightLogsProvider);
    final kayitli = points.where((p) => p.hasEntries).toList();
    final hedef = plan?.targetKcal.toDouble();
    final ortalama =
        kayitli.isEmpty
            ? null
            : kayitli.fold<double>(0, (s, p) => s + p.kcal) / kayitli.length;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: baslikBosluk(context),
        title: Semantics(header: true, child: const Text(S.historyTitle)),
      ),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 7, label: Text(S.days7)),
                ButtonSegment(value: 30, label: Text(S.days30)),
              ],
              selected: {_gun},
              onSelectionChanged: (v) => setState(() => _gun = v.first),
            ),
            const SizedBox(height: 12),
            if (kayitli.isEmpty && weights.isEmpty)
              const BosDurum(
                ikon: Icons.insights_rounded,
                baslik: S.historyEmptyTitle,
                aciklama: S.historyEmptyBody,
              )
            else ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(S.calorieChart, style: tt.titleMedium),
                      ),
                      const SizedBox(height: 12),
                      if (_tablo)
                        _KaloriTablosu(points: points, hedef: hedef)
                      else
                        SizedBox(
                          height: 200,
                          child: _KaloriGrafigi(points: points, hedef: hedef),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        ortalama == null
                            ? S.avgNone
                            : S.avgLine(
                              fmtInt(ortalama),
                              kayitli.length,
                              points.length,
                            ),
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      if (kayitli.isNotEmpty && kayitli.length < 3)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            S.needThreeDays,
                            style: tt.bodyMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      const SizedBox(height: 4),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(S.showTable),
                        value: _tablo,
                        onChanged: (v) => setState(() => _tablo = v),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const _KiloKarti(),
              const SizedBox(height: 8),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final p in points.reversed) _GunSatiri(point: p),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _gunAdi(DateTime d) => fmtDayShort(d);

class _KaloriGrafigi extends StatelessWidget {
  const _KaloriGrafigi({required this.points, required this.hedef});
  final List<DayPoint> points;
  final double? hedef;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final enYuksek = [
      for (final p in points) p.kcal,
      if (hedef != null) hedef!,
      500.0,
    ].reduce((a, b) => a > b ? a : b);
    final ust = (enYuksek * 1.15 / 500).ceil() * 500.0;
    final yedi = points.length <= 7;

    final ozet = StringBuffer();
    for (final p in points) {
      if (!p.hasEntries) continue;
      final durum =
          hedef == null
              ? ''
              : p.kcal > hedef!
              ? ', hedefin üstünde'
              : ', hedefin altında';
      ozet.write('${fmtWeekday(p.date)} ${fmtInt(p.kcal)} kilokalori$durum. ');
    }

    return Semantics(
      label: ozet.isEmpty ? S.avgNone : ozet.toString(),
      child: ExcludeSemantics(
        child: BarChart(
          BarChartData(
            maxY: ust,
            minY: 0,
            alignment: BarChartAlignment.spaceAround,
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: ust / 4,
              getDrawingHorizontalLine:
                  (_) => FlLine(color: cs.outlineVariant, strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 52,
                  interval: ust / 4,
                  getTitlesWidget:
                      (v, meta) => SideTitleWidget(
                        meta: meta,
                        child: Text(
                          fmtInt(v),
                          style: tt.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 24,
                  getTitlesWidget: (v, meta) {
                    final i = v.toInt();
                    if (i < 0 || i >= points.length) {
                      return const SizedBox.shrink();
                    }
                    if (!yedi && i % 5 != 0) return const SizedBox.shrink();
                    final d = points[i].date;
                    return SideTitleWidget(
                      meta: meta,
                      child: Text(
                        yedi ? fmtWeekdayShort(d) : '${d.day}',
                        style: tt.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            extraLinesData: ExtraLinesData(
              horizontalLines: [
                if (hedef != null)
                  HorizontalLine(
                    y: hedef!,
                    color: cs.outline,
                    strokeWidth: 1.5,
                    dashArray: [6, 4],
                    label: HorizontalLineLabel(
                      show: true,
                      alignment: Alignment.topRight,
                      style: tt.labelSmall?.copyWith(color: cs.onSurface),
                      labelResolver: (_) => S.targetLabel(fmtInt(hedef!)),
                    ),
                  ),
              ],
            ),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => cs.inverseSurface,
                getTooltipItem:
                    (group, gi, rod, ri) => BarTooltipItem(
                      '${fmtDayShort(points[group.x].date)} · ${fmtInt(rod.toY)} ${S.kcal}',
                      tt.labelMedium!.copyWith(color: cs.onInverseSurface),
                    ),
              ),
              touchCallback: (event, response) {
                if (event is FlTapUpEvent && response?.spot != null) {
                  final i = response!.spot!.touchedBarGroupIndex;
                  context.push('/gun/${dayKey(points[i].date)}');
                }
              },
            ),
            barGroups: [
              for (var i = 0; i < points.length; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: points[i].kcal,
                      width: yedi ? 20 : 6,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                      color:
                          hedef != null && points[i].kcal > hedef!
                              ? cs.tertiary
                              : cs.primary,
                    ),
                  ],
                ),
            ],
          ),
          duration: sure(context, const Duration(milliseconds: 400)),
        ),
      ),
    );
  }
}

class _KaloriTablosu extends StatelessWidget {
  const _KaloriTablosu({required this.points, required this.hedef});
  final List<DayPoint> points;
  final double? hedef;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (final p in points.reversed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(fmtDayShort(p.date), style: tt.bodyMedium),
                ),
                Text(
                  p.hasEntries ? '${fmtInt(p.kcal)} ${S.kcal}' : S.dayNoRecord,
                  style: tt.bodyMedium?.copyWith(
                    color:
                        !p.hasEntries
                            ? cs.onSurfaceVariant
                            : hedef != null && p.kcal > hedef!
                            ? cs.tertiary
                            : null,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _GunSatiri extends ConsumerWidget {
  const _GunSatiri({required this.point});
  final DayPoint point;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final totals = ref.watch(dayTotalsProvider(point.date));
    final bos = !point.hasEntries;
    return InkWell(
      onTap: () => context.push('/gun/${dayKey(point.date)}'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_gunAdi(point.date), style: tt.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      bos
                          ? S.dayNoRecord
                          : '${S.proteinShort} ${fmtDec(totals.protein)} g · ${S.carbsShort} ${fmtDec(totals.carbs)} g · ${S.fatShort} ${fmtDec(totals.fat)} g',
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (!bos)
                Text('${fmtInt(point.kcal)} ${S.kcal}', style: tt.titleSmall),
              Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _KiloKarti extends ConsumerWidget {
  const _KiloKarti();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final all = ref.watch(weightLogsProvider);
    final today = ref.watch(todayProvider);
    final basla = DateTime(today.year, today.month, today.day - 89);
    final logs = [
      for (final w in all)
        if (!w.date.isBefore(basla)) w,
    ];
    final son = all.isEmpty ? null : all.last;
    double? delta;
    int? gun;
    if (logs.length >= 2) {
      final ilk = logs.first;
      delta = logs.last.kg - ilk.kg;
      gun = logs.last.date.difference(ilk.date).inDays;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(S.weightChart, style: tt.titleMedium),
            ),
            const SizedBox(height: 8),
            if (son == null)
              const BosDurum(
                ikon: Icons.monitor_weight_outlined,
                baslik: S.weightEmptyTitle,
                aciklama: S.weightEmptyBody,
              )
            else ...[
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 12,
                children: [
                  Text(
                    '${fmtDec(son.kg)} ${S.weightSuffix}',
                    style: tt.headlineSmall,
                  ),
                  if (delta != null && gun != null)
                    Text(
                      S.weightChange(fmtSigned(delta), gun),
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (logs.length >= 2)
                SizedBox(
                  height: 160,
                  child: _KiloGrafigi(logs: logs, basla: basla),
                )
              else
                Text(
                  S.weightNeedTwo,
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonal(
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => _kiloDiyalogu(context, ref, today),
                child: const Text(S.addWeight),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KiloGrafigi extends StatelessWidget {
  const _KiloGrafigi({required this.logs, required this.basla});
  final List<WeightLog> logs;
  final DateTime basla;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final spots = [
      for (final w in logs)
        FlSpot(w.date.difference(basla).inDays.toDouble(), w.kg),
    ];
    final minKg = logs.map((w) => w.kg).reduce((a, b) => a < b ? a : b);
    final maxKg = logs.map((w) => w.kg).reduce((a, b) => a > b ? a : b);
    final pay = ((maxKg - minKg) * 0.2).clamp(0.5, 100.0);
    return Semantics(
      label:
          'Kilo grafiği, ${logs.length} kayıt, son değer ${fmtDec(logs.last.kg)} kilogram',
      child: ExcludeSemantics(
        child: LineChart(
          LineChartData(
            minY: minKg - pay,
            maxY: maxKg + pay,
            minX: spots.first.x,
            maxX:
                spots.last.x == spots.first.x
                    ? spots.first.x + 1
                    : spots.last.x,
            gridData: FlGridData(
              drawVerticalLine: false,
              getDrawingHorizontalLine:
                  (_) => FlLine(color: cs.outlineVariant, strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              bottomTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 52,
                  getTitlesWidget:
                      (v, meta) => SideTitleWidget(
                        meta: meta,
                        child: Text(
                          fmtDec(v),
                          style: tt.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => cs.inverseSurface,
                getTooltipItems:
                    (items) => [
                      for (final it in items)
                        LineTooltipItem(
                          '${fmtDayMonth(basla.add(Duration(days: it.x.round())))} · ${fmtDec(it.y)} kg',
                          tt.labelMedium!.copyWith(color: cs.onInverseSurface),
                        ),
                    ],
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: false,
                color: cs.primary,
                barWidth: 3,
                dotData: const FlDotData(show: true),
              ),
            ],
          ),
          duration: sure(context, const Duration(milliseconds: 400)),
        ),
      ),
    );
  }
}

Future<void> _kiloDiyalogu(
  BuildContext context,
  WidgetRef ref,
  DateTime today,
) async {
  final latest = ref.read(latestWeightProvider);
  final profile = ref.read(profileProvider);
  final ctrl = TextEditingController(
    text: fieldNum(latest?.kg ?? profile?.weightKg ?? 70),
  );
  var gun = today;
  String? hata;
  final kaydedildi = await showDialog<bool>(
    context: context,
    builder:
        (ctx) => StatefulBuilder(
          builder:
              (ctx, setState) => AlertDialog(
                title: const Text(S.weightDialogTitle),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: ctrl,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        // '-' bilerek geçer: sessizce yutulmaz, satır içi hata gösterilir.
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,\-]')),
                      ],
                      onChanged:
                          (v) => setState(
                            () =>
                                hata =
                                    v.trim().startsWith('-')
                                        ? S.negativeNotAllowed
                                        : null,
                          ),
                      decoration: InputDecoration(
                        labelText: S.weight,
                        suffixText: S.weightSuffix,
                        errorText: hata,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      icon: const Icon(Icons.event_rounded),
                      label: Text('${S.date}: ${fmtDayMonth(gun)}'),
                      onPressed: () async {
                        final secilen = await showDatePicker(
                          context: ctx,
                          initialDate: gun,
                          firstDate: DateTime(today.year - 2),
                          lastDate: today,
                        );
                        if (secilen != null) {
                          setState(() => gun = dateOnly(secilen));
                        }
                      },
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text(S.cancel),
                  ),
                  FilledButton(
                    onPressed: () async {
                      final kg = parseNum(ctrl.text);
                      if (ctrl.text.trim().startsWith('-')) {
                        setState(() => hata = S.negativeNotAllowed);
                        return;
                      }
                      if (kg == null) {
                        setState(() => hata = S.fieldNumber);
                        return;
                      }
                      try {
                        await ref.read(weightActionsProvider).put(gun, kg);
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } on ValidationException catch (e) {
                        setState(() => hata = e.errors.values.first);
                      }
                    },
                    child: const Text(S.save),
                  ),
                ],
              ),
        ),
  );
  if (kaydedildi == true && context.mounted) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(const SnackBar(content: Text(S.weightSaved)));
  }
}

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:expenses/l10n/l10n.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/db.dart';
import '../../domain/summary.dart';
import '../../providers.dart';
import '../settings/backup_tiles.dart';
import '../../widgets/common.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(fxVersionProvider);
    final month = ref.watch(selectedMonthProvider);
    final base = ref.watch(settingsProvider).baseCurrency;
    final fx = ref.watch(fxProvider);
    final cats = ref.watch(categoryMapProvider);
    final receiptsAsync = ref.watch(monthReceiptsProvider);
    final trendAsync = ref.watch(trendReceiptsProvider);
    final now = DateTime.now();
    final isCurrent = month.year == now.year && month.month == now.month;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.navDashboard),
        actions: [
          IconButton(
            tooltip: context.l10n.export,
            icon: const Icon(Icons.ios_share),
            onPressed: () => context.push('/export'),
          ),
        ],
      ),
      body: receiptsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (receipts) {
          final s = summarise(receipts, baseCurrency: base, perUsd: fx.rates);
          return RefreshIndicator(
            onRefresh: () async {
              if (await fx.refreshIfStale(force: true)) {
                ref.read(fxVersionProvider.notifier).bump();
              }
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                const BackupReminder(),
                Row(
                  children: [
                    IconButton(
                      onPressed: ref.read(selectedMonthProvider.notifier).previous,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        DateFormat.yMMMM().format(month),
                        textAlign: TextAlign.center,
                        style: Samipe.display(26),
                      ),
                    ),
                    IconButton(
                      onPressed: isCurrent ? null : ref.read(selectedMonthProvider.notifier).next,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StatTile(
                        label: context.l10n.spent,
                        value: formatMoney(s.baseTotal, base),
                        caption: context.l10n.receiptCount(s.receiptCount),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatTile(
                        label: context.l10n.taxPaid,
                        value: formatMoney(s.baseTax, base),
                        caption: s.baseTotal > 0
                            ? context.l10n.pctOfSpend((s.baseTax / s.baseTotal * 100).toStringAsFixed(1))
                            : null,
                      ),
                    ),
                  ],
                ),
                if (s.unconverted.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      children: [
                        StatusPill(context.l10n.noRate, tone: PillTone.clarification),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.l10n.noRateBody(s.unconverted.join(', '), base),
                            style: const TextStyle(color: Samipe.muted, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (s.receiptCount == 0)
                  Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: EmptyState(
                      title: context.l10n.noReceiptsMonth,
                      body: context.l10n.noReceiptsMonthBody,
                    ),
                  ),
                if (s.isMultiCurrency) _CurrencySubtotals(s: s),
                if (s.baseByCategory.isNotEmpty)
                  Section(
                    title: context.l10n.byCategory,
                    child: _CategoryBreakdown(s: s, cats: cats),
                  ),
                trendAsync.maybeWhen(
                  data: (all) => Section(
                    title: context.l10n.last6Months(base),
                    child: _TrendChart(
                      data: monthlyTrend(all, end: month, months: 6, baseCurrency: base, perUsd: fx.rates),
                      currency: base,
                      selected: month,
                    ),
                  ),
                  orElse: () => const SizedBox.shrink(),
                ),
                if (s.baseByMerchant.isNotEmpty)
                  Section(
                    title: context.l10n.topMerchants,
                    child: _TopMerchants(s: s),
                  ),
                const SizedBox(height: 24),
                Text(
                  fx.lastUpdated == null
                      ? context.l10n.ratesNotLoadedPull
                      : context.l10n.ratesAttributionUpdated(
                          DateFormat.MMMd().add_jm().format(fx.lastUpdated!),
                        ),
                  style: Samipe.data(size: 11, color: Samipe.subtle),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CurrencySubtotals extends StatelessWidget {
  const _CurrencySubtotals({required this.s});
  final SpendSummary s;

  @override
  Widget build(BuildContext context) {
    final rows = s.byCurrency.values.toList()..sort((a, b) => b.count.compareTo(a.count));
    return Section(
      title: context.l10n.byCurrency,
      child: Card(
        child: Column(
          children: [
            for (final c in rows)
              ListTile(
                dense: true,
                title: Text(c.currency, style: Samipe.data(weight: FontWeight.w500)),
                subtitle: Text(
                  context.l10n.currencyRowSub(
                    context.l10n.receiptCount(c.count),
                    formatMoney(c.tax, c.currency),
                  ),
                ),
                trailing: Text(formatMoney(c.total, c.currency), style: Samipe.data(size: 15)),
              ),
            const Divider(),
            ListTile(
              dense: true,
              title: Text(
                context.l10n.totalIn(s.baseCurrency),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              trailing: Text(
                formatMoney(s.baseTotal, s.baseCurrency),
                style: Samipe.data(size: 15, weight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBreakdown extends StatelessWidget {
  const _CategoryBreakdown({required this.s, required this.cats});
  final SpendSummary s;
  final Map<String, Category> cats;

  @override
  Widget build(BuildContext context) {
    final entries = s.baseByCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    Color colorOf(String id) => Color(cats[id]?.colorValue ?? Samipe.ctl.toARGB32());
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SizedBox(
              height: 180,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 52,
                  sections: [
                    for (final e in entries)
                      PieChartSectionData(
                        value: e.value,
                        color: colorOf(e.key),
                        radius: 28,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (final e in entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(width: 10, height: 10, color: colorOf(e.key)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(cats[e.key]?.name ?? context.l10n.other)),
                    Text(
                      '${(e.value / s.baseTotal * 100).toStringAsFixed(0)}%',
                      style: Samipe.data(color: Samipe.muted),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 100,
                      child: Text(
                        formatMoney(e.value, s.baseCurrency),
                        textAlign: TextAlign.right,
                        style: Samipe.data(),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.data, required this.currency, required this.selected});
  final List<MapEntry<DateTime, double>> data;
  final String currency;
  final DateTime selected;

  @override
  Widget build(BuildContext context) {
    final maxY = data.fold<double>(0, (m, e) => e.value > m ? e.value : m);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
        child: SizedBox(
          height: 180,
          child: BarChart(
            BarChartData(
              // Headroom above the tallest bar so its value label fits.
              maxY: maxY == 0 ? 1 : maxY * 1.3,
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  tooltipMargin: 6,
                  getTooltipColor: (_) => Samipe.green900,
                  getTooltipItem: (group, groupIndex, rod, rodIndex) => BarTooltipItem(
                    formatMoney(rod.toY, currency),
                    Samipe.data(size: 12, color: Colors.white),
                  ),
                ),
              ),
              gridData: FlGridData(
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => const FlLine(color: Samipe.line, strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 48,
                    // Skip the odd top value (the headroom), keep the round steps.
                    getTitlesWidget: (v, meta) => v == meta.max && v != 0
                        ? const SizedBox.shrink()
                        : SideTitleWidget(
                      meta: meta,
                      child: Text(
                        formatMoney(v, currency, compact: true),
                        style: Samipe.data(size: 10, color: Samipe.subtle),
                      ),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (v, meta) {
                      final i = v.toInt();
                      if (i < 0 || i >= data.length) return const SizedBox.shrink();
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(
                          DateFormat.MMM().format(data[i].key).toUpperCase(),
                          style: Samipe.data(size: 10, color: Samipe.subtle),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < data.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: data[i].value,
                        width: 18,
                        color: data[i].key == selected ? Samipe.green700 : Samipe.mint,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopMerchants extends StatelessWidget {
  const _TopMerchants({required this.s});
  final SpendSummary s;
  @override
  Widget build(BuildContext context) {
    final top = (s.baseByMerchant.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).take(5);
    return Card(
      child: Column(
        children: [
          for (final e in top)
            ListTile(
              dense: true,
              title: Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: Text(formatMoney(e.value, s.baseCurrency), style: Samipe.data()),
            ),
        ],
      ),
    );
  }
}

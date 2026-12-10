import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:expenses/l10n/l10n.dart';

import '../../data/db.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import 'receipt_tile.dart';

class ReceiptsListScreen extends ConsumerStatefulWidget {
  const ReceiptsListScreen({super.key});
  @override
  ConsumerState<ReceiptsListScreen> createState() => _ReceiptsListScreenState();
}

class _ReceiptsListScreenState extends ConsumerState<ReceiptsListScreen> {
  String _query = '';
  String? _category;
  bool _needsReviewOnly = false;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(allReceiptsProvider);
    final cats = ref.watch(categoriesProvider).value ?? const <Category>[];
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.navReceipts)),
      body: all.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) {
          final q = _query.toLowerCase();
          final filtered = list.where((r) {
            if (_category != null && r.categoryId != _category) return false;
            if (_needsReviewOnly && !(r.needsReview && r.status == 'accepted')) return false;
            if (q.isNotEmpty && !r.merchant.toLowerCase().contains(q)) return false;
            return true;
          }).toList();

          final groups = <String, List<Receipt>>{};
          for (final r in filtered) {
            groups.putIfAbsent(DateFormat.yMMMM().format(r.purchaseDate), () => []).add(r);
          }

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: TextField(
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: context.l10n.searchMerchants,
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    children: [
                      FilterChip(
                        label: Text(context.l10n.needsCheck),
                        selected: _needsReviewOnly,
                        onSelected: (v) => setState(() => _needsReviewOnly = v),
                      ),
                      const SizedBox(width: 8),
                      for (final c in cats) ...[
                        ChoiceChip(
                          label: Text(c.name),
                          selected: _category == c.id,
                          onSelected: (v) => setState(() => _category = v ? c.id : null),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ),
              if (filtered.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(title: context.l10n.nothingHere, body: context.l10n.nothingHereBody),
                ),
              for (final g in groups.entries) ...[
                SliverToBoxAdapter(
                  child: Padding(padding: const EdgeInsets.fromLTRB(16, 20, 16, 4), child: Eyebrow(g.key)),
                ),
                SliverList.separated(
                  itemCount: g.value.length,
                  itemBuilder: (_, i) => ReceiptTile(receipt: g.value[i]),
                  separatorBuilder: (_, _) => const Divider(indent: 72),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          );
        },
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:expenses/l10n/l10n.dart';

import '../../core/money.dart';
import '../../core/icons.dart';
import '../../core/theme.dart';
import '../../data/db.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

class ReceiptTile extends ConsumerWidget {
  const ReceiptTile({super.key, required this.receipt});
  final Receipt receipt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = receipt;
    final cat = ref.watch(categoryMapProvider)[r.categoryId];
    return ListTile(
      onTap: () => context.push('/receipt/${r.id}'),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          border: Border.all(color: Samipe.line),
          borderRadius: BorderRadius.circular(Samipe.radiusMd),
        ),
        child: Icon(
          cat == null ? Icons.receipt_outlined : iconFor(cat.iconCodePoint),
          color: Samipe.green700,
          size: 20,
        ),
      ),
      title: Text(
        r.merchant.isEmpty ? context.l10n.unknownMerchant : r.merchant,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            DateFormat.MMMd().format(r.purchaseDate).toUpperCase(),
            style: Samipe.data(size: 11, color: Samipe.subtle),
          ),
          if (r.uploadedByEmail != null)
            Text('· ${r.uploadedByEmail}', style: const TextStyle(fontSize: 12, color: Samipe.muted)),
          if (r.status == 'rejected') StatusPill(context.l10n.rejected, tone: PillTone.conflict),
          if (r.duplicateOfId != null && r.status == 'accepted')
            StatusPill(context.l10n.possibleDuplicate, tone: PillTone.awaiting)
          else if (r.needsReview && r.status == 'accepted')
            StatusPill(context.l10n.check, tone: PillTone.clarification),
        ],
      ),
      trailing: Text(formatMoney(r.total, r.currency), style: Samipe.data(size: 14)),
    );
  }
}

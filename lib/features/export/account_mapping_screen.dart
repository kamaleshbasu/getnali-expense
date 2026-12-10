import 'package:expenses/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/icons.dart';
import '../../providers.dart';
import '../../services/export/accounting_export.dart';
import '../../widgets/common.dart';

/// Maps categories to the user's own accounts in one accounting tool.
class AccountMappingScreen extends ConsumerStatefulWidget {
  const AccountMappingScreen({super.key, required this.format});
  final ExportFormat format;

  @override
  ConsumerState<AccountMappingScreen> createState() => _AccountMappingScreenState();
}

class _AccountMappingScreenState extends ConsumerState<AccountMappingScreen> {
  late AccountMapping _m;
  final _fields = <String, TextEditingController>{};
  late final TextEditingController _payment;
  late final TextEditingController _tax;

  String get _key => 'acctmap.${widget.format.name}';

  @override
  void initState() {
    super.initState();
    _m = AccountMapping.fromJson(widget.format, ref.read(sharedPrefsProvider).getString(_key));
    _payment = TextEditingController(text: _m.paymentAccount);
    _tax = TextEditingController(text: _m.taxType);
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    _payment.dispose();
    _tax.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final m = _m.copyWith(
      categoryAccounts: {
        for (final e in _fields.entries)
          if (e.value.text.trim().isNotEmpty) e.key: e.value.text.trim(),
      },
      paymentAccount: _payment.text.trim(),
      taxType: _tax.text.trim(),
    );
    await ref.read(sharedPrefsProvider).setString(_key, m.toJson());
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.format;
    final l = context.l10n;
    final cats = ref.watch(categoriesProvider).value ?? const [];
    final hint = f == ExportFormat.holded ? l.accountHintHolded : l.accountHint;
    return Scaffold(
      appBar: AppBar(
        title: Text('${l.accountMapping} · ${f.label}'),
        actions: [TextButton(onPressed: _save, child: Text(l.save))],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 48),
        children: [
          Section(
            title: l.dateFormatLabel,
            child: DropdownButtonFormField<String>(
              initialValue: _m.dateFormat,
              items: [for (final d in dateFormats) DropdownMenuItem(value: d, child: Text(d))],
              onChanged: (d) => setState(() => _m = _m.copyWith(dateFormat: d)),
            ),
          ),
          if (f.hasPaymentAccount)
            Section(
              title: l.paymentAccount,
              child: TextField(
                controller: _payment,
                decoration: InputDecoration(hintText: hint),
              ),
            ),
          if (f == ExportFormat.xero)
            Section(
              title: l.taxType,
              child: TextField(controller: _tax),
            ),
          if (f.usesAccounts)
            Section(
              title: l.categories,
              child: Column(
                children: [
                  for (final c in cats)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TextField(
                        controller: _fields.putIfAbsent(
                          c.id,
                          () => TextEditingController(text: _m.categoryAccounts[c.id] ?? ''),
                        ),
                        decoration: InputDecoration(
                          labelText: c.name,
                          hintText: f.defaultExpenseAccount.isNotEmpty ? f.defaultExpenseAccount : c.name,
                          prefixIcon: Icon(iconFor(c.iconCodePoint), color: Color(c.colorValue)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

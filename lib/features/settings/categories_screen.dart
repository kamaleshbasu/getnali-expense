import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import 'package:expenses/l10n/l10n.dart';

import '../../core/icons.dart';
import '../../core/theme.dart';
import '../../data/db.dart';
import '../../providers.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  static const _palette = [
    Samipe.green,
    Samipe.coral,
    Samipe.green700,
    Samipe.yellow700,
    Samipe.mint,
    Samipe.green900,
    Samipe.red,
    Samipe.yellow,
    Samipe.muted,
    Samipe.ctl,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider).value ?? const <Category>[];
    final repo = ref.read(repoProvider);

    Future<void> edit(Category? c) async {
      final name = TextEditingController(text: c?.name ?? '');
      var color = c?.colorValue ?? _palette.first.toARGB32();
      var icon = c?.iconCodePoint ?? Icons.label_outline.codePoint;
      final saved = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, set) => AlertDialog(
            title: Text(c == null ? context.l10n.newCategory : context.l10n.editCategory),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  autofocus: true,
                  decoration: InputDecoration(labelText: context.l10n.name),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in _palette)
                      GestureDetector(
                        onTap: () => set(() => color = p.toARGB32()),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: p,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: color == p.toARGB32() ? Samipe.ink : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final ic in categoryIcons)
                      IconButton(
                        isSelected: icon == ic.codePoint,
                        style: IconButton.styleFrom(
                          backgroundColor: icon == ic.codePoint ? Samipe.mint100 : null,
                        ),
                        icon: Icon(ic, color: Samipe.green700),
                        onPressed: () => set(() => icon = ic.codePoint),
                      ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.l10n.cancel)),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.l10n.save)),
            ],
          ),
        ),
      );
      if (saved != true || name.text.trim().isEmpty) return;
      await repo.upsertCategory(
        CategoriesCompanion.insert(
          id: c?.id ?? const Uuid().v4(),
          name: name.text.trim(),
          iconCodePoint: icon,
          colorValue: color,
          isDefault: Value(c?.isDefault ?? false),
          sortOrder: Value(c?.sortOrder ?? cats.length),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.categories)),
      floatingActionButton: FloatingActionButton(onPressed: () => edit(null), child: const Icon(Icons.add)),
      body: ListView.separated(
        itemCount: cats.length,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (_, i) {
          final c = cats[i];
          return ListTile(
            leading: Icon(iconFor(c.iconCodePoint), color: Color(c.colorValue)),
            title: Text(c.name),
            onTap: () => edit(c),
            trailing: c.id == 'other'
                ? null
                : IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: context.l10n.delete,
                    onPressed: () => repo.deleteCategory(c.id),
                  ),
          );
        },
      ),
    );
  }
}

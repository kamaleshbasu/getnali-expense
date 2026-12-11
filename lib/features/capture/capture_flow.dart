import 'dart:typed_data';

import 'package:expenses/l10n/l10n.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/receipt_repository.dart';
import '../../providers.dart';
import '../../services/collab_service.dart';
import '../../services/extraction_service.dart';
import '../../services/llm/llm.dart';
import '../../widgets/common.dart';

enum _Source { camera, library, file }

/// One picked photo or file.
class _Picked {
  _Picked(this.bytes, this.mime, this.source, {this.name, this.lastModified});
  final Uint8List bytes;
  final String mime;
  final String source;
  final String? name;
  final DateTime? lastModified;
}

/// Add-receipt flow: pick a source, pick a destination, read and save.
/// Photos and files can be picked several at a time.
Future<void> startCapture(BuildContext context, WidgetRef ref) async {
  final shared = ref.read(sharedWithMeProvider).value ?? const <Ledger>[];
  final result = await showModalBottomSheet<(_Source, Ledger?)>(
    context: context,
    showDragHandle: true,
    builder: (_) => _CaptureSheet(shared: shared),
  );
  if (result == null || !context.mounted) return;
  final (source, ledger) = result;

  final picked = await _pick(context, source);
  if (picked.isEmpty || !context.mounted) return;

  if (ledger != null) {
    await _submitToLedger(context, ref, ledger, picked);
    return;
  }
  await _extractAll(context, ref, picked);
}

Future<_Picked?> _x(XFile x, String source) async => _Picked(
  await x.readAsBytes(),
  x.mimeType ?? mimeFromExtension(x.name),
  source,
  name: x.name,
  lastModified: await x.lastModified().then<DateTime?>((d) => d, onError: (_) => null),
);

Future<List<_Picked>> _pick(BuildContext context, _Source s) async {
  final picker = ImagePicker();
  switch (s) {
    case _Source.camera:
      // One shot at a time, with the option to take another before reading.
      final out = <_Picked>[];
      while (true) {
        final x = await picker.pickImage(
          source: ImageSource.camera,
          // Full camera resolution; prepare() sizes it for the AI. A 2000px cap
          // here made small print on long receipts unreadable.
          imageQuality: 95,
          requestFullMetadata: false,
        );
        if (x == null) break;
        final p = await _x(x, 'camera');
        if (p != null) out.add(p);
        if (!context.mounted) break;
        final more = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(ctx.l10n.takeAnotherTitle),
            content: Text(ctx.l10n.takeAnotherBody),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.l10n.done)),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.l10n.takeAnother)),
            ],
          ),
        );
        if (more != true) break;
      }
      return out;
    case _Source.library:
      final xs = await picker.pickMultiImage(imageQuality: 95);
      return [for (final x in xs) ?await _x(x, 'library')];
    case _Source.file:
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp', 'heic'],
      );
      final out = <_Picked>[];
      for (final f in files) {
        final mime = mimeFromExtension(f.name);
        out.add(
          _Picked(
            await f.xFile.readAsBytes(),
            mime,
            mime == 'application/pdf' ? 'pdf' : 'file',
            name: f.name,
            lastModified: await f.xFile.lastModified().then<DateTime?>((d) => d, onError: (_) => null),
          ),
        );
      }
      return out;
  }
}

/// Reads each file in turn (one at a time keeps within API rate limits and
/// phone memory), then opens the receipt, or the list when there are several.
Future<void> _extractAll(BuildContext context, WidgetRef ref, List<_Picked> files) async {
  final settings = ref.read(settingsProvider);
  if (!settings.aiConsent.contains(settings.provider)) {
    final ok = await _askConsent(context, settings.provider);
    if (ok != true || !context.mounted) return;
    await ref.read(settingsProvider.notifier).setConsent(settings.provider, true);
  }
  if (!context.mounted) return;

  final progress = ValueNotifier<(int, int)>((1, files.length));
  final nav = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (_) => _ReadingDialog(progress),
  );
  final ids = <String>[];
  var failed = 0;
  String? lastError;
  try {
    for (var i = 0; i < files.length; i++) {
      progress.value = (i + 1, files.length);
      final f = files[i];
      try {
        ids.addAll(
          await ref
              .read(extractionProvider)
              .process(
                f.bytes,
                f.mime,
                origin: ReceiptOrigin(source: f.source),
                fileName: f.name,
                lastModified: f.lastModified,
              ),
        );
      } on MissingApiKeyException {
        rethrow;
      } on MissingConsentException {
        rethrow;
      } catch (e) {
        failed++;
        lastError = '$e';
      }
    }
  } on MissingApiKeyException catch (e) {
    nav.pop();
    if (context.mounted) {
      showSnack(context, e.toString());
      context.go('/settings');
    }
    return;
  } on MissingConsentException catch (e) {
    nav.pop();
    if (context.mounted) showSnack(context, e.toString());
    return;
  }
  nav.pop();
  progress.dispose();
  if (!context.mounted) return;

  final l = context.l10n;
  if (ids.isEmpty) {
    showSnack(context, l.errReadReceipt(lastError ?? ''));
    return;
  }
  if (ids.length == 1 && failed == 0) {
    context.push('/receipt/${ids.single}');
    return;
  }
  final repo = ref.read(repoProvider);
  var needCheck = 0;
  for (final id in ids) {
    if ((await repo.byId(id))?.needsReview ?? false) needCheck++;
  }
  if (!context.mounted) return;
  context.go('/receipts');
  showSnack(
    context,
    [
      l.readCount(ids.length),
      if (needCheck > 0) l.needCheckCount(needCheck),
      if (failed > 0) l.failedCount(failed),
    ].join(' '),
  );
}

Future<void> _submitToLedger(BuildContext context, WidgetRef ref, Ledger ledger, List<_Picked> files) async {
  final collab = ref.read(collabProvider);
  if (collab == null) return;
  var sent = 0;
  try {
    for (final f in files) {
      final doc = await ExtractionService.prepare(f.bytes, f.mime);
      await collab.submit(ledger.id, doc.bytes, doc.mimeType);
      sent++;
    }
    if (context.mounted) {
      showSnack(
        context,
        sent == 1
            ? context.l10n.sentTo(ledger.ownerEmail)
            : context.l10n.sentCountTo(sent, ledger.ownerEmail),
      );
    }
  } catch (e) {
    if (context.mounted) showSnack(context, context.l10n.errSend('$e'));
  }
}

Future<bool?> _askConsent(BuildContext context, LlmProvider p) => showDialog<bool>(
  context: context,
  builder: (ctx) => AlertDialog(
    title: Text(context.l10n.consentDialogTitle(p.companyName)),
    content: Text(context.l10n.consentDialogBody(p.companyName)),
    actions: [
      TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.l10n.notNow)),
      FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.l10n.allow)),
    ],
  ),
);

class _CaptureSheet extends StatefulWidget {
  const _CaptureSheet({required this.shared});
  final List<Ledger> shared;
  @override
  State<_CaptureSheet> createState() => _CaptureSheetState();
}

class _CaptureSheetState extends State<_CaptureSheet> {
  Ledger? _target;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.l10n.addAReceipt, style: Samipe.display(24)),
            if (widget.shared.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<Ledger?>(
                initialValue: _target,
                decoration: InputDecoration(labelText: context.l10n.addTo),
                items: [
                  DropdownMenuItem(value: null, child: Text(context.l10n.myReceipts)),
                  for (final l in widget.shared)
                    DropdownMenuItem(value: l, child: Text(context.l10n.ownersReceipts(l.ownerEmail))),
                ],
                onChanged: (v) => setState(() => _target = v),
              ),
            ],
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(context.l10n.takePhoto),
              onTap: () => Navigator.pop(context, (_Source.camera, _target)),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(context.l10n.choosePhotos),
              onTap: () => Navigator.pop(context, (_Source.library, _target)),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: Text(context.l10n.importFiles),
              onTap: () => Navigator.pop(context, (_Source.file, _target)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadingDialog extends StatelessWidget {
  const _ReadingDialog(this.progress);
  final ValueNotifier<(int, int)> progress;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: AlertDialog(
      content: Row(
        children: [
          const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 16),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: progress,
              builder: (context, p, _) =>
                  Text(p.$2 > 1 ? context.l10n.readingNofM(p.$1, p.$2) : context.l10n.readingReceipt),
            ),
          ),
        ],
      ),
    ),
  );
}

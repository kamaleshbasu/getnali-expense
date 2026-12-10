import 'dart:typed_data';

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

/// Add-receipt flow: pick a source, pick a destination, read and save.
Future<void> startCapture(BuildContext context, WidgetRef ref) async {
  final shared = ref.read(sharedWithMeProvider).value ?? const <Ledger>[];
  final result = await showModalBottomSheet<(_Source, Ledger?)>(
    context: context,
    showDragHandle: true,
    builder: (_) => _CaptureSheet(shared: shared),
  );
  if (result == null || !context.mounted) return;
  final (source, ledger) = result;

  final picked = await _pick(source);
  if (picked == null || !context.mounted) return;
  final (bytes, mime, srcName) = picked;

  if (ledger != null) {
    await _submitToLedger(context, ref, ledger, bytes, mime);
    return;
  }
  await _extractAndOpen(context, ref, bytes, mime, srcName);
}

Future<(Uint8List, String, String)?> _pick(_Source s) async {
  switch (s) {
    case _Source.camera:
    case _Source.library:
      final x = await ImagePicker().pickImage(
        source: s == _Source.camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 90,
        requestFullMetadata: false,
      );
      if (x == null) return null;
      return (await x.readAsBytes(), 'image/jpeg', s == _Source.camera ? 'camera' : 'library');
    case _Source.file:
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp', 'heic'],
      );
      if (files.isEmpty) return null;
      final f = files.first;
      final mime = mimeFromExtension(f.name);
      return (await f.xFile.readAsBytes(), mime, mime == 'application/pdf' ? 'pdf' : 'file');
  }
}

Future<void> _extractAndOpen(
  BuildContext context,
  WidgetRef ref,
  Uint8List bytes,
  String mime,
  String source,
) async {
  final settings = ref.read(settingsProvider);
  if (!settings.aiConsent.contains(settings.provider)) {
    final ok = await _askConsent(context, settings.provider);
    if (ok != true || !context.mounted) return;
    await ref.read(settingsProvider.notifier).setConsent(settings.provider, true);
  }
  if (!context.mounted) return;

  final nav = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (_) => const _ReadingDialog(),
  );
  try {
    final id = await ref
        .read(extractionProvider)
        .process(bytes, mime, origin: ReceiptOrigin(source: source));
    nav.pop();
    if (context.mounted) context.push('/receipt/$id');
  } on MissingApiKeyException catch (e) {
    nav.pop();
    if (context.mounted) {
      showSnack(context, e.toString());
      context.go('/settings');
    }
  } catch (e) {
    nav.pop();
    if (context.mounted) showSnack(context, "Couldn't read that receipt. $e");
  }
}

Future<void> _submitToLedger(
  BuildContext context,
  WidgetRef ref,
  Ledger ledger,
  Uint8List bytes,
  String mime,
) async {
  final collab = ref.read(collabProvider);
  if (collab == null) return;
  try {
    final doc = await ExtractionService.prepare(bytes, mime);
    await collab.submit(ledger.id, doc.bytes, doc.mimeType);
    if (context.mounted) showSnack(context, 'Sent to ${ledger.ownerEmail}.');
  } catch (e) {
    if (context.mounted) showSnack(context, "Couldn't send it. $e");
  }
}

Future<bool?> _askConsent(BuildContext context, LlmProvider p) => showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Send this receipt to ${p.companyName}?'),
        content: Text(
          'To read the items, tax and total, the image or PDF is sent to '
          '${p.companyName} using your API key. It is used only to extract this receipt. '
          'You can switch providers or turn this off in Settings.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Allow')),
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
            Text('Add a receipt', style: Samipe.display(24)),
            if (widget.shared.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<Ledger?>(
                initialValue: _target,
                decoration: const InputDecoration(labelText: 'Add to'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('My receipts')),
                  for (final l in widget.shared)
                    DropdownMenuItem(value: l, child: Text('${l.ownerEmail}\'s receipts')),
                ],
                onChanged: (v) => setState(() => _target = v),
              ),
            ],
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, (_Source.camera, _target)),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose a photo or screenshot'),
              onTap: () => Navigator.pop(context, (_Source.library, _target)),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Import a PDF or file'),
              onTap: () => Navigator.pop(context, (_Source.file, _target)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadingDialog extends StatelessWidget {
  const _ReadingDialog();
  @override
  Widget build(BuildContext context) => const PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(children: [
            SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 16),
            Expanded(child: Text('Reading the receipt…')),
          ]),
        ),
      );
}

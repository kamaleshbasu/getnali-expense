import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

enum PillTone { approved, awaiting, clarification, conflict, neutral }

/// samipe status pill: tinted fill, mono uppercase label.
class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.tone = PillTone.neutral});
  final String label;
  final PillTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      PillTone.approved => (Samipe.mint50, Samipe.green700),
      PillTone.awaiting => (Samipe.coral50, Samipe.coral700),
      PillTone.clarification => (Samipe.yellow50, Samipe.yellow700),
      PillTone.conflict => (Samipe.red50, Samipe.red),
      PillTone.neutral => (Samipe.panel, Samipe.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(label.toUpperCase(),
          style: Samipe.label(color: fg).copyWith(fontSize: 10.5)),
    );
  }
}

/// Mono uppercase label with the coral square.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.accent = false});
  final String text;
  final bool accent;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (accent) ...[
            Container(width: 7, height: 7, color: Samipe.coral),
            const SizedBox(width: 8),
          ],
          Text(text.toUpperCase(), style: Samipe.label()),
        ],
      );
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.caption});
  final String label;
  final String value;
  final String? caption;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Eyebrow(label),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value, style: Samipe.display(28)),
              ),
              if (caption != null) ...[
                const SizedBox(height: 4),
                Text(caption!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Samipe.muted)),
              ],
            ],
          ),
        ),
      );
}

/// Hairline-bordered section with an eyebrow title.
class Section extends StatelessWidget {
  const Section({super.key, required this.title, required this.child, this.trailing});
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(child: Eyebrow(title)),
              ?trailing,
            ]),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.body, this.action});
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _LineReceipt(),
              const SizedBox(height: 20),
              Text(title, style: Samipe.display(24), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(body,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Samipe.muted)),
              if (action != null) ...[const SizedBox(height: 20), action!],
            ],
          ),
        ),
      );
}

/// A receipt drawn in hairlines, with one coral dashed line: samipe's line device.
class _LineReceipt extends StatelessWidget {
  const _LineReceipt();
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(96, 120), painter: _ReceiptPainter());
}

class _ReceiptPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = Samipe.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;
    final line = Paint()
      ..color = Samipe.line2
      ..strokeWidth = 1;
    final path = Path()..moveTo(8, 4);
    path.lineTo(size.width - 8, 4);
    path.lineTo(size.width - 8, size.height - 10);
    for (var x = size.width - 8; x > 8; x -= 10) {
      path.lineTo(x - 5, size.height - 4);
      path.lineTo(x - 10 < 8 ? 8 : x - 10, size.height - 10);
    }
    path.close();
    canvas.drawPath(path, ink);
    for (var y = 22.0; y < 70; y += 12) {
      canvas.drawLine(Offset(18, y), Offset(size.width - 18, y), line);
    }
    final coral = Paint()
      ..color = Samipe.coral
      ..strokeWidth = 1.5;
    for (var x = 18.0; x < size.width - 18; x += 9) {
      canvas.drawLine(Offset(x, 88), Offset((x + 5).clamp(0, size.width - 18), 88), coral);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

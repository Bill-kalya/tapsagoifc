import 'package:flutter/material.dart';
import '../theme.dart';
import 'glass.dart';

/// A glass content card that floats on the app background.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(20)});

  @override
  Widget build(BuildContext context) => Glass(padding: padding, opacity: 0.58, shadow: 0.8, child: child);
}

/// The title row at the top of every page, with an optional action.
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;

  const PageHeader({super.key, required this.title, this.subtitle, this.action});

  @override
  Widget build(BuildContext context) {
    final phone = MediaQuery.sizeOf(context).width < 600;
    return Padding(
      padding: EdgeInsets.only(bottom: phone ? 12 : 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: display(phone ? 28 : 34)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: TextStyle(color: Palette.muted, fontSize: phone ? 14 : 15)),
                ],
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: 12), action!],
        ],
      ),
    );
  }
}

/// Shown when a collection has nothing in it yet.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7), shape: BoxShape.circle, boxShadow: glassShadow(0.6)),
              child: Icon(icon, color: Palette.blue, size: 32),
            ),
            const SizedBox(height: 16),
            Text(title, style: display(24), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Palette.muted, fontSize: 15, height: 1.4),
              ),
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

/// Shown when a Firestore read fails. Says what happened and what to try.
class ErrorState extends StatelessWidget {
  final Object error;
  final String what;

  const ErrorState({super.key, required this.error, required this.what});

  @override
  Widget build(BuildContext context) {
    final denied = error.toString().contains('permission-denied');
    return EmptyState(
      icon: Icons.cloud_off_outlined,
      title: 'Couldn\'t load $what',
      message: denied
          ? 'The database refused the request. Check the Firestore rules are published.'
          : 'Check your connection, then open this page again.',
    );
  }
}

class Loading extends StatelessWidget {
  const Loading({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)));
}

/// A circle with someone's initials, coloured consistently per name.
class InitialsAvatar extends StatelessWidget {
  final String name;
  final double size;

  const InitialsAvatar({super.key, required this.name, this.size = 44});

  static const _fills = [Palette.blue, Palette.pitch, Palette.night];

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'[\s@._]+')).where((p) => p.isNotEmpty).toList();
    final initials =
        parts.isEmpty ? '?' : (parts.length == 1 ? parts.first[0] : parts[0][0] + parts[1][0]).toUpperCase();
    final fill = _fills[name.hashCode.abs() % _fills.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
      child: Text(initials, style: display(size * 0.42, color: Colors.white)),
    );
  }
}

/// A small rounded tag, e.g. a position, role or match type.
class Tag extends StatelessWidget {
  final String text;
  final Color color;
  final Color background;

  const Tag(this.text, {super.key, this.color = Palette.blue, this.background = const Color(0x241B5FD1)});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600)),
    );
  }
}

/// Asks before deleting. Returns true when the person confirms.
Future<bool> confirmDelete(BuildContext context, {required String title, required String message}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message, style: const TextStyle(fontSize: 15, height: 1.4)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Palette.red),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return result == true;
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// A form in a floating dialog, used for every add/edit action in the app.
Future<void> showFormDialog({
  required BuildContext context,
  required String title,
  required String submitLabel,
  required List<Widget> Function(StateSetter setState) fields,
  required Future<void> Function() onSubmit,
}) {
  final formKey = GlobalKey<FormState>();
  var saving = false;
  return showDialog(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final field in fields(setState))
                    Padding(padding: const EdgeInsets.only(bottom: 12), child: field),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: saving
                ? null
                : () async {
                    if (!formKey.currentState!.validate()) return;
                    setState(() => saving = true);
                    try {
                      await onSubmit();
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                    } catch (e) {
                      setState(() => saving = false);
                      if (dialogContext.mounted) showMessage(dialogContext, friendlyError(e));
                    }
                  },
            child: saving
                ? const SizedBox(
                    width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(submitLabel),
          ),
        ],
      ),
    ),
  );
}

String? requiredField(String? value, String what) => (value == null || value.trim().isEmpty) ? 'Enter $what' : null;

String friendlyError(Object e) {
  final s = e.toString();
  if (s.contains('permission-denied')) return 'You don\'t have permission to do that.';
  if (s.contains('unavailable') || s.contains('network')) return 'No connection. Try again when you\'re online.';
  return 'Something went wrong. Try again.';
}

/// Draws a football pitch seen from above: mowing stripes and chalk lines.
class PitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.pitch, Palette.pitchDark],
        ).createShader(rect),
    );

    // Mowing stripes across the pitch.
    const stripes = 12;
    final stripeH = size.height / stripes;
    final stripe = Paint()..color = Colors.white.withValues(alpha: 0.035);
    for (var i = 0; i < stripes; i += 2) {
      canvas.drawRect(Rect.fromLTWH(0, i * stripeH, size.width, stripeH), stripe);
    }

    // Chalk markings, laid out on a portrait pitch that fills the screen.
    final chalk = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final m = size.shortestSide * 0.06;
    final field = Rect.fromLTRB(m, m, size.width - m, size.height - m);
    canvas.drawRect(field, chalk);
    final cy = field.center.dy;
    canvas.drawLine(Offset(field.left, cy), Offset(field.right, cy), chalk);
    final circleR = field.width * 0.16;
    canvas.drawCircle(field.center, circleR.clamp(40, 140), chalk);
    canvas.drawCircle(field.center, 4, chalk..style = PaintingStyle.fill);
    chalk.style = PaintingStyle.stroke;

    final boxW = field.width * 0.58, boxH = field.height * 0.14;
    final sixW = field.width * 0.28, sixH = field.height * 0.05;
    for (final top in [true, false]) {
      final y = top ? field.top : field.bottom;
      final dir = top ? 1 : -1;
      canvas.drawRect(
        Rect.fromLTRB(field.center.dx - boxW / 2, y, field.center.dx + boxW / 2, y + dir * boxH),
        chalk,
      );
      canvas.drawRect(
        Rect.fromLTRB(field.center.dx - sixW / 2, y, field.center.dx + sixW / 2, y + dir * sixH),
        chalk,
      );
      final arcCenter = Offset(field.center.dx, y + dir * boxH * 0.72);
      final arcR = boxH * 0.55;
      canvas.drawArc(
        Rect.fromCircle(center: arcCenter, radius: arcR),
        top ? 0.17 * 3.14159 : 1.17 * 3.14159,
        0.66 * 3.14159,
        false,
        chalk,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

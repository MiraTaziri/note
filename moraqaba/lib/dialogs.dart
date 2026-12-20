import 'package:flutter/material.dart';

void snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<String?> askText(
  BuildContext context, {
  required String title,
  String hint = '',
  String initial = '',
  TextInputType? keyboard,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _AskDialog(
        title: title, hint: hint, initial: initial, keyboard: keyboard),
  );
}

class _AskDialog extends StatefulWidget {
  const _AskDialog({
    required this.title,
    required this.hint,
    required this.initial,
    this.keyboard,
  });

  final String title;
  final String hint;
  final String initial;
  final TextInputType? keyboard;

  @override
  State<_AskDialog> createState() => _AskDialogState();
}

class _AskDialogState extends State<_AskDialog> {
  late final TextEditingController _c =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _c,
        autofocus: true,
        keyboardType: widget.keyboard,
        decoration: InputDecoration(hintText: widget.hint),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _c.text.trim()),
          child: const Text('موافق'),
        ),
      ],
    );
  }
}

Future<bool> confirm(
  BuildContext context,
  String message, {
  String okLabel = 'حذف',
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(okLabel),
        ),
      ],
    ),
  );
  return r ?? false;
}

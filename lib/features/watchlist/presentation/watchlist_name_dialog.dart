import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';

/// Asks for a watchlist name, validating as the user types.
/// Resolves to the trimmed name, or null if cancelled.
Future<String?> showWatchlistNameDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required String? Function(String name) validate,
  String initialName = '',
}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _WatchlistNameDialog(
        title: title,
        confirmLabel: confirmLabel,
        validate: validate,
        initialName: initialName,
      ),
    );

class _WatchlistNameDialog extends StatefulWidget {
  const _WatchlistNameDialog({
    required this.title,
    required this.confirmLabel,
    required this.validate,
    required this.initialName,
  });

  final String title;
  final String confirmLabel;
  final String? Function(String name) validate;
  final String initialName;

  @override
  State<_WatchlistNameDialog> createState() => _WatchlistNameDialogState();
}

class _WatchlistNameDialogState extends State<_WatchlistNameDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.initialName)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.initialName.length);
  bool _edited = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.validate(_name.text) != null) {
      setState(() => _edited = true);
      return;
    }
    Navigator.pop(context, _name.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.validate(_name.text);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _name,
        autofocus: true,
        maxLength: AppConfig.maxWatchlistNameLength,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: 'Name',
          errorText: _edited ? error : null,
        ),
        onChanged: (_) => setState(() => _edited = true),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: error == null ? _submit : null, child: Text(widget.confirmLabel)),
      ],
    );
  }
}

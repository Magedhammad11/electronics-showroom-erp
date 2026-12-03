import 'package:material_ui/material_ui.dart';

import '../../localization/l10n.dart';
import '../../network/api_exception.dart';

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  String? confirmLabel,
  bool destructive = false,
}) async {
  final l = context.l10n;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error)
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel ?? l.confirm),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Asks for a mandatory reason (reject / cancel / adjust...). Returns null if dismissed.
Future<String?> showReasonDialog(
  BuildContext context, {
  required String title,
  String? label,
  String? confirmLabel,
  bool destructive = true,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _ReasonDialog(
      title: title,
      label: label,
      confirmLabel: confirmLabel,
      destructive: destructive,
    ),
  );
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({
    required this.title,
    this.label,
    this.confirmLabel,
    required this.destructive,
  });

  final String title;
  final String? label;
  final String? confirmLabel;
  final bool destructive;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _form = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState?.validate() ?? false) {
      Navigator.pop(context, _controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: TextFormField(
            controller: _controller,
            autofocus: true,
            maxLines: 3,
            decoration: InputDecoration(labelText: widget.label ?? l.reason),
            validator: (v) => (v == null || v.trim().isEmpty) ? l.fieldRequired : null,
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          style: widget.destructive
              ? FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error)
              : null,
          onPressed: _submit,
          child: Text(widget.confirmLabel ?? l.confirm),
        ),
      ],
    );
  }
}

/// Error dialog; shows per-item details for INSUFFICIENT_STOCK / validation.
Future<void> showApiErrorDialog(BuildContext context, Object error) {
  final l = context.l10n;
  final details = error is ApiException ? error.allErrorMessages : const <String>[];
  final insufficient = error is ApiException && error.isInsufficientStock;
  return showDialog<void>(
    context: context,
    builder: (context) {
      final theme = Theme.of(context);
      return AlertDialog(
        icon: Icon(
          insufficient ? Icons.inventory_2_outlined : Icons.error_outline,
          color: theme.colorScheme.error,
          size: 36,
        ),
        title: Text(insufficient ? l.insufficientStockTitle : l.errorTitle),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.errorMessage(error)),
              if (details.isNotEmpty) ...[
                const SizedBox(height: 12),
                ...details.map(
                  (d) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.circle, size: 8, color: theme.colorScheme.error),
                        const SizedBox(width: 8),
                        Expanded(child: Text(d, style: theme.textTheme.bodyMedium)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(context), child: Text(l.ok)),
        ],
      );
    },
  );
}

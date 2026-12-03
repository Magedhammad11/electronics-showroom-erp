import 'package:material_ui/material_ui.dart';

/// − qty + control.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onChanged,
    this.min = 1,
    this.max,
  });

  final int quantity;
  final ValueChanged<int> onChanged;
  final int min;
  final int? max;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: const Key('qty_minus'),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.remove),
            onPressed: quantity > min ? () => onChanged(quantity - 1) : null,
          ),
          SizedBox(
            width: 36,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            key: const Key('qty_plus'),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add),
            onPressed: (max == null || quantity < max!) ? () => onChanged(quantity + 1) : null,
          ),
        ],
      ),
    );
  }
}

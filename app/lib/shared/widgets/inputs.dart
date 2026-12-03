import 'package:material_ui/material_ui.dart';

import '../../constants/app_constants.dart';
import '../../core/utils/debouncer.dart';
import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';

/// Debounced search box.
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.onChanged, this.hint, this.initial});

  final ValueChanged<String> onChanged;
  final String? hint;
  final String? initial;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final _controller = TextEditingController(text: widget.initial);
  final _debouncer = Debouncer(AppDefaults.searchDebounce);

  @override
  void dispose() {
    _debouncer.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: widget.hint ?? context.l10n.search,
        prefixIcon: const Icon(Icons.search),
        isDense: true,
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _controller.clear();
                    widget.onChanged('');
                  },
                ),
        ),
      ),
      onChanged: (v) => _debouncer(() => widget.onChanged(v.trim())),
      onSubmitted: (v) => widget.onChanged(v.trim()),
    );
  }
}

/// Button that shows/edits a date range.
class DateRangeButton extends StatelessWidget {
  const DateRangeButton({super.key, required this.range, required this.onChanged, this.allowClear = true});

  final DateTimeRange? range;
  final ValueChanged<DateTimeRange?> onChanged;
  final bool allowClear;

  @override
  Widget build(BuildContext context) {
    final f = Formatters.of(context);
    final l = context.l10n;
    final label = range == null ? l.dateRange : '${f.date(range!.start)} → ${f.date(range!.end)}';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.date_range),
          label: Text(label),
          onPressed: () async {
            final now = DateTime.now();
            final picked = await showDateRangePicker(
              context: context,
              firstDate: DateTime(now.year - 5),
              lastDate: DateTime(now.year + 1, 12, 31),
              initialDateRange: range,
            );
            if (picked != null) onChanged(picked);
          },
        ),
        if (allowClear && range != null)
          IconButton(
            tooltip: l.clear,
            icon: const Icon(Icons.close),
            onPressed: () => onChanged(null),
          ),
      ],
    );
  }
}

/// Simple dropdown filter with an "All" option (value null).
class FilterDropdown<T> extends StatelessWidget {
  const FilterDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.width = 200,
  });

  final String label;
  final T? value;
  final Map<T, String> items;
  final ValueChanged<T?> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<T?>(
        key: ValueKey(value),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label, isDense: true),
        items: [
          DropdownMenuItem<T?>(value: null, child: Text(context.l10n.all)),
          ...items.entries.map(
            (e) => DropdownMenuItem<T?>(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)),
          ),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

/// Wrap of filters that scrolls horizontally on phones.
class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      ),
    );
  }
}

String? requiredValidator(BuildContext context, String? v) =>
    (v == null || v.trim().isEmpty) ? context.l10n.fieldRequired : null;

String? numberValidator(BuildContext context, String? v, {bool required = true, num min = 0}) {
  final l = context.l10n;
  if (v == null || v.trim().isEmpty) return required ? l.fieldRequired : null;
  final n = num.tryParse(v.trim());
  if (n == null) return l.invalidNumber;
  if (n < min) return l.minValue(min.toString());
  return null;
}

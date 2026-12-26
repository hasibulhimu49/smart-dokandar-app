import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../format.dart';
import '../labels.dart';

/// Allows digits (ASCII or Bangla) and one decimal point.
final numberInput = <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯.]')),
];

/// A form field with its label written above it.
class Labeled extends StatelessWidget {
  const Labeled(
    this.label, {
    super.key,
    required this.child,
    this.required = false,
    this.hint,
  });

  final String label;
  final Widget child;
  final bool required;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: label,
              children: [
                if (required)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(color: AppColors.red),
                  ),
                if (hint != null)
                  TextSpan(
                    text: '  $hint',
                    style: const TextStyle(
                      fontWeight: FontWeight.w400,
                      color: AppColors.muted,
                      fontSize: 13,
                    ),
                  ),
              ],
            ),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

/// Large taka amount input with optional one-tap amounts beneath it.
class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    this.onChanged,
    this.validator,
    this.quick = const [],
    this.fullAmount,
    this.fullLabel = 'পুরো টাকা',
    this.autofocus = false,
    this.hint = '০',
  });

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;

  /// Amounts offered as chips; tapping one replaces the field's value.
  final List<double> quick;
  final double? fullAmount;
  final String fullLabel;
  final bool autofocus;
  final String hint;

  void _set(double v) {
    controller.text = fieldNum(v);
    onChanged?.call(controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final chips = <(String, double)>[
      if (fullAmount != null && fullAmount! > 0)
        ('$fullLabel (${taka(fullAmount!)})', fullAmount!),
      for (final q in quick)
        if (fullAmount == null || q < fullAmount!) (taka(q), q),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: controller,
          autofocus: autofocus,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: numberInput,
          onChanged: onChanged,
          validator: validator,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 14, right: 6),
              child: Text(
                '৳',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              ),
            ),
            prefixIconConstraints: const BoxConstraints(),
          ),
        ),
        if (chips.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final (label, value) in chips)
                ActionChip(label: Text(label), onPressed: () => _set(value)),
            ],
          ),
        ],
      ],
    );
  }
}

/// − value + control for cart quantities.
class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.value,
    required this.unit,
    required this.onChanged,
    this.onTapValue,
  });

  final double value;
  final String unit;
  final ValueChanged<double> onChanged;
  final VoidCallback? onTapValue;

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, VoidCallback? onTap, {bool filled = false}) =>
        SizedBox(
          width: 48,
          height: 48,
          child: filled
              ? IconButton.filled(
                  tooltip: 'বাড়ান',
                  onPressed: onTap,
                  icon: Icon(icon),
                )
              : IconButton.outlined(
                  tooltip: 'কমান',
                  onPressed: onTap,
                  icon: Icon(icon),
                ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.remove, value > 1 ? () => onChanged(value - 1) : null),
        InkWell(
          onTap: onTapValue,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            constraints: const BoxConstraints(minWidth: 84, minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              '${qty(value)} $unit',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        button(Icons.add, () => onChanged(value + 1), filled: true),
      ],
    );
  }
}

class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.controller,
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search, color: AppColors.muted),
      ),
    );
  }
}

/// Single-choice chips: scrolling, wrapped, or one segmented bar.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.wrap = false,
    this.segmented = false,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final bool wrap;

  /// Draws the options as one full-width bar; needs a bounded width.
  final bool segmented;

  @override
  Widget build(BuildContext context) {
    final chips = [
      for (final (value, label) in options)
        ChoiceChip(
          label: Text(label),
          selected: value == selected,
          onSelected: (_) => onSelected(value),
          side: BorderSide(
            color: value == selected ? AppColors.primary : AppColors.border,
          ),
        ),
    ];
    if (wrap) return Wrap(spacing: 8, runSpacing: 4, children: chips);
    if (!segmented) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final c in chips)
              Padding(padding: const EdgeInsets.only(right: 8), child: c),
          ],
        ),
      );
    }
    // A few choices side by side as one bar that fills the width.
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.section,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final (value, label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                child: Material(
                  color: value == selected
                      ? AppColors.primaryDark
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onSelected(value),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 6,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: value == selected
                                ? Colors.white
                                : AppColors.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Full-width selectable row; a group of these works as radio buttons.
class OptionTile extends StatelessWidget {
  const OptionTile({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? AppColors.greenBg : AppColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 22,
                    color: selected ? AppColors.primaryDark : AppColors.muted,
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (subtitle != null)
                        Text(subtitle!, style: AppText.muted),
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected ? AppColors.primary : AppColors.fieldBorder,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cash / mobile banking / bank selector.
class MethodPicker extends StatelessWidget {
  const MethodPicker({super.key, required this.value, required this.onChanged});

  final PayMethod value;
  final ValueChanged<PayMethod> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final m in PayMethod.values)
          OptionTile(
            title: m.label,
            icon: m.icon,
            selected: m == value,
            onTap: () => onChanged(m),
          ),
      ],
    );
  }
}

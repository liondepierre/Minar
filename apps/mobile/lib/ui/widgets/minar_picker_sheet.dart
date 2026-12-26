import 'package:flutter/material.dart';

import '../theme.dart';

class MinarPickerOption<T> {
  final T value;
  final String label;
  final TextStyle? labelStyle;
  final Widget? trailing;
  final bool isAccentLabel;

  const MinarPickerOption({
    required this.value,
    required this.label,
    this.labelStyle,
    this.trailing,
    this.isAccentLabel = false,
  });
}

/// Opens a calm, rounded modal bottom sheet matching Minar's surface and accent tokens.
Future<T?> showMinarPickerSheet<T>({
  required BuildContext context,
  required String title,
  required List<MinarPickerOption<T>> options,
  required T selectedValue,
  double? zoomScale,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final maxHeight = MediaQuery.sizeOf(ctx).height * 0.65;
      final content = Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: BoxDecoration(
          color: MinarTheme.surfaceSolid,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: const Border(
            top: BorderSide(color: MinarTheme.borderFaint),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: MinarTheme.borderFaint,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: MinarTheme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: MinarTheme.textSecondary,
                        size: 20,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: MinarTheme.borderFaint),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                  itemCount: options.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 4),
                  itemBuilder: (_, index) {
                    final option = options[index];
                    final isSelected = option.value == selectedValue;
                    final baseColor = isSelected
                        ? MinarTheme.goldLight
                        : option.isAccentLabel
                            ? MinarTheme.goldWarm
                            : MinarTheme.textPrimary;
                    return Material(
                      color: isSelected
                          ? MinarTheme.goldWarm.withValues(alpha: 0.12)
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isSelected
                              ? MinarTheme.goldWarm.withValues(alpha: 0.35)
                              : Colors.transparent,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.of(ctx).pop(option.value),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  option.label,
                                  style: (option.labelStyle ??
                                          const TextStyle(fontSize: 14))
                                      .copyWith(
                                    color: baseColor,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (option.trailing != null) ...[
                                const SizedBox(width: 8),
                                option.trailing!,
                              ],
                              if (isSelected) ...[
                                const SizedBox(width: 10),
                                Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: MinarTheme.goldWarm,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
      if (zoomScale == null) return content;
      return MediaQuery(
        data: MediaQuery.of(ctx).copyWith(
          textScaler: TextScaler.linear(zoomScale),
        ),
        child: content,
      );
    },
  );
}

/// Consistent tappable field matching Minar's surface and border styling.
class MinarSelectField extends StatelessWidget {
  final String label;
  final TextStyle? labelStyle;
  final VoidCallback onTap;
  final bool compact;

  const MinarSelectField({
    super.key,
    required this.label,
    required this.onTap,
    this.labelStyle,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MinarTheme.surfaceSubtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: MinarTheme.borderFaint),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 14,
            vertical: compact ? 11 : 12,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (labelStyle ??
                          const TextStyle(
                            color: MinarTheme.textPrimary,
                            fontSize: 13.5,
                          ))
                      .copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: MinarTheme.goldWarm,
                size: compact ? 18 : 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

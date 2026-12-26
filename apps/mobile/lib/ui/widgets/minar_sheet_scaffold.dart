import 'package:flutter/material.dart';

import '../theme.dart';

/// Shared rounded modal bottom sheet shell used across Minar sheets.
class MinarSheetScaffold extends StatelessWidget {
  final String title;
  final double zoomScale;
  final bool zoomEnhanced;
  final Widget child;
  final Widget? leading;
  final VoidCallback? onClose;
  final String? closeTooltip;
  final EdgeInsetsGeometry headerPadding;
  final EdgeInsetsGeometry? scrollPadding;
  final ScrollPhysics? scrollPhysics;
  final Key? scrollViewKey;
  final bool respectKeyboardInsets;

  const MinarSheetScaffold({
    super.key,
    required this.title,
    required this.zoomScale,
    required this.zoomEnhanced,
    required this.child,
    this.leading,
    this.onClose,
    this.closeTooltip,
    this.headerPadding = const EdgeInsets.fromLTRB(20, 16, 12, 8),
    this.scrollPadding,
    this.scrollPhysics = const BouncingScrollPhysics(),
    this.scrollViewKey,
    this.respectKeyboardInsets = false,
  });

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = respectKeyboardInsets
        ? MediaQuery.viewInsetsOf(context).bottom
        : MediaQuery.paddingOf(context).bottom;
    final effectiveScrollPadding = scrollPadding ??
        EdgeInsets.fromLTRB(20, 2, 20, bottomInset + 24);

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(zoomScale),
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(
            top: (screenHeight * (zoomEnhanced ? 0.08 : 0.12))
                .clamp(64.0, 130.0),
          ),
          child: Material(
            color: MinarTheme.surfaceSolid,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: headerPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 52,
                          height: 5,
                          decoration: BoxDecoration(
                            color: MinarTheme.textSecondary
                                .withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (leading != null) leading!,
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                color: MinarTheme.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: closeTooltip ??
                                MaterialLocalizations.of(context)
                                    .closeButtonTooltip,
                            onPressed:
                                onClose ?? () => Navigator.of(context).pop(),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: MinarTheme.textSecondary,
                              size: 22,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    key: scrollViewKey,
                    physics: scrollPhysics,
                    padding: effectiveScrollPadding,
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

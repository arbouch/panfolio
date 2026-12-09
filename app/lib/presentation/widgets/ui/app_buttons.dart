import 'package:flutter/material.dart';

import '../../theme/app_tokens.dart';

enum AppButtonVariant { primary, secondary, ghost, destructive }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool loading;
  final bool expand;
  final bool small;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.loading = false,
    this.expand = false,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final child = _content(context);
    final callback = loading ? null : onPressed;
    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
        onPressed: callback,
        style: small ? _smallStyle(context) : null,
        child: child,
      ),
      AppButtonVariant.destructive => FilledButton(
        onPressed: callback,
        style: (small ? _smallStyle(context) : const ButtonStyle()).copyWith(
          backgroundColor: WidgetStatePropertyAll(palette.accent),
          foregroundColor: WidgetStatePropertyAll(palette.onAccent),
        ),
        child: child,
      ),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: callback,
        style: small ? _smallStyle(context) : null,
        child: child,
      ),
      AppButtonVariant.ghost => TextButton(
        onPressed: callback,
        style: small ? _smallStyle(context) : null,
        child: child,
      ),
    };
    if (!expand) return button;
    return SizedBox(width: double.infinity, child: button);
  }

  Widget _content(BuildContext context) {
    final palette = context.palette;
    final progressColor = switch (variant) {
      AppButtonVariant.primary ||
      AppButtonVariant.destructive => palette.onAccent,
      AppButtonVariant.secondary || AppButtonVariant.ghost => palette.primary,
    };
    final progress = SizedBox(
      width: 16,
      height: 16,
      child: CircularProgressIndicator(strokeWidth: 2, color: progressColor),
    );
    final leading = loading
        ? progress
        : icon == null
        ? null
        : Icon(icon, size: 18);
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leading != null) ...[leading, const SizedBox(width: 8)],
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }

  ButtonStyle _smallStyle(BuildContext context) {
    return ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(44, 40)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 8),
      ),
      textStyle: WidgetStatePropertyAll(context.texts.labelMedium),
    );
  }
}

class AppIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool tonal;
  final Color? foreground;
  final double size;

  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.tonal = false,
    this.foreground,
    this.size = 22,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final button = IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: size),
      style: tonal
          ? IconButton.styleFrom(
              backgroundColor: palette.surface,
              foregroundColor: foreground ?? palette.ink,
              side: BorderSide(color: palette.border),
              minimumSize: const Size(44, 44),
            )
          : IconButton.styleFrom(foregroundColor: foreground),
    );
    return Semantics(label: tooltip, button: true, child: button);
  }
}

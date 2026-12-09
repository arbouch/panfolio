import 'package:flutter/material.dart';

import '../../theme/app_tokens.dart';

class AppPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final Color? color;
  final bool bordered;
  final Color? borderColor;

  const AppPressable({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(AppRadii.card)),
    this.color,
    this.bordered = true,
    this.borderColor,
  });

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AnimatedScale(
      scale: _pressed ? 0.985 : 1,
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      child: Material(
        color: widget.color ?? palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: widget.borderRadius,
          side: widget.bordered
              ? BorderSide(color: widget.borderColor ?? palette.border)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: widget.onTap == null
              ? null
              : (value) => setState(() => _pressed = value),
          child: widget.child,
        ),
      ),
    );
  }
}

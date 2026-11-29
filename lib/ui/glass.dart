import 'dart:ui';
import 'package:flutter/material.dart';

class Glass extends StatelessWidget {
  final Widget child; final double radius; final EdgeInsets padding;
  const Glass({super.key, required this.child, this.radius = 28, this.padding = const EdgeInsets.all(14)});
  @override
  Widget build(BuildContext c) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.10),
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: Colors.white.withOpacity(.18)),
            ),
            child: child,
          ),
        ),
      );
}

/// Jelly bounce on press.
class Jelly extends StatefulWidget {
  final Widget child; final VoidCallback? onTap, onLongPress;
  const Jelly({super.key, required this.child, this.onTap, this.onLongPress});
  @override State<Jelly> createState() => _JellyState();
}
class _JellyState extends State<Jelly> with SingleTickerProviderStateMixin {
  late final ac = AnimationController(vsync: this, duration: const Duration(milliseconds: 450), value: 1);
  late final anim = Tween(begin: .88, end: 1.0).animate(CurvedAnimation(parent: ac, curve: Curves.elasticOut));
  @override void dispose() { ac.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext c) => GestureDetector(
        onTapDown: (_) => ac.value = 0,
        onTapUp: (_) => ac.forward(),
        onTapCancel: () => ac.forward(),
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: ScaleTransition(scale: anim, child: widget.child),
      );
}

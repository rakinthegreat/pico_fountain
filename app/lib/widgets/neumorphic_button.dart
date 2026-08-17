import 'package:flutter/material.dart';
import 'neumorphic_container.dart';

class NeumorphicButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double size;
  final BoxShape shape;
  final bool isToggleActive;

  const NeumorphicButton({
    super.key,
    required this.child,
    required this.onTap,
    this.size = 220,
    this.shape = BoxShape.circle,
    this.isToggleActive = false,
  });

  @override
  State<NeumorphicButton> createState() => _NeumorphicButtonState();
}

class _NeumorphicButtonState extends State<NeumorphicButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: NeumorphicContainer(
        width: widget.size,
        height: widget.size,
        shape: widget.shape,
        isPressed: _isPressed || widget.isToggleActive,
        child: Center(child: widget.child),
      ),
    );
  }
}

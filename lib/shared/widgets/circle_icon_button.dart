import 'package:flutter/material.dart';

class CircleIconButton extends StatelessWidget {
  final Color background;
  final Widget icon;
  final VoidCallback onTap;

  const CircleIconButton({
    super.key,
    required this.background,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
        ),
        child: Center(child: icon),
      ),
    );
  }
}

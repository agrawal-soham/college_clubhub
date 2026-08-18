import 'package:flutter/material.dart';
import '../utils/theme.dart';

class NeonBackground extends StatelessWidget {
  final Widget child;

  const NeonBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: context.appTokens.background,
      child: child,
    );
  }
}

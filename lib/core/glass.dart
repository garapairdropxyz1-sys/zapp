import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mode ringan: matikan blur untuk HP lemah.
final liteModeProvider = StateProvider<bool>((ref) => false);

class Glass extends ConsumerWidget {
  const Glass({super.key, required this.child, this.radius = 28});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lite = ref.watch(liteModeProvider);
    final scheme = Theme.of(context).colorScheme;
    final shape = BorderRadius.circular(radius);
    final panel = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.surface.withValues(alpha: lite ? 1 : 0.7),
            scheme.surface.withValues(alpha: lite ? 1 : 0.4),
          ],
        ),
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
    return ClipRRect(
      borderRadius: shape,
      child: lite
          ? panel
          : BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: panel,
            ),
    );
  }
}

class Aurora extends StatelessWidget {
  const Aurora({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF17103A), Color(0xFF06283D), Color(0xFF2A0F35)]
              : const [Color(0xFFD9D4FF), Color(0xFFC8F1FF), Color(0xFFFFD9EC)],
        ),
      ),
      child: child,
    );
  }
}

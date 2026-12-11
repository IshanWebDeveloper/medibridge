import 'package:flutter/material.dart';

class DoseSkeleton extends StatefulWidget {
  const DoseSkeleton({super.key});

  @override
  State<DoseSkeleton> createState() => _DoseSkeletonState();
}

class _DoseSkeletonState extends State<DoseSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;

    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
    );

    Widget card() => Container(
      height: 72,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(radius: 20, backgroundColor: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [bar(120, 14), const SizedBox(height: 8), bar(80, 12)],
            ),
          ),
        ],
      ),
    );

    return Semantics(
      label: 'Loading doses',
      child: FadeTransition(
        opacity: Tween(begin: 0.4, end: 1.0).animate(_controller),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < 2; i++) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: bar(64, 16),
              ),
              card(),
              if (i == 0) card(),
            ],
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../utils/theme.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = dark ? onWarningContainerDark : onWarningContainerLight;

    return Container(
      width: double.infinity,
      color: warningContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "You're offline. Changes are saved on this phone.",
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

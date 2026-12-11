import 'package:flutter/material.dart';

class AddMenuOption {
  const AddMenuOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// Material 3 FAB menu (Figma 05a, 07a, 09a): the + turns into a close
/// button and the options appear as pill buttons stacked above it.
Future<void> showAddMenu(BuildContext context, List<AddMenuOption> options) {
  // Where the + button is on screen, so the menu opens right on top of it.
  final box = context.findRenderObject() as RenderBox;
  final fabTopLeft = box.localToGlobal(Offset.zero);
  final screen = MediaQuery.sizeOf(context);
  final right = screen.width - (fabTopLeft.dx + box.size.width);
  final bottom = screen.height - (fabTopLeft.dy + box.size.height);
  final scheme = Theme.of(context).colorScheme;

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close menu',
    barrierColor: scheme.surface.withValues(alpha: 0.7),
    transitionDuration: const Duration(milliseconds: 200),
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(opacity: animation, child: child);
    },
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return Stack(
        children: [
          Positioned(
            right: right,
            bottom: bottom,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final option in options)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.primaryContainer,
                        foregroundColor: scheme.onPrimaryContainer,
                        minimumSize: const Size(0, 56),
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                      ),
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        option.onTap();
                      },
                      icon: Icon(option.icon),
                      label: Text(option.label),
                    ),
                  ),
                const SizedBox(height: 16),
                FloatingActionButton(
                  heroTag: null,
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Icon(Icons.close),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

/// The + FAB used on Visits, Medicines and Appointments.
class AddMenuButton extends StatelessWidget {
  const AddMenuButton({super.key, required this.options});

  final List<AddMenuOption> options;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      // The tabs stay alive side by side, so three FABs would share the
      // default hero tag and clash when a page is pushed.
      heroTag: null,
      tooltip: 'Add',
      onPressed: () => showAddMenu(context, options),
      child: const Icon(Icons.add),
    );
  }
}

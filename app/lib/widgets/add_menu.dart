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

Future<void> showAddMenu(BuildContext context, List<AddMenuOption> options) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Add menu',
    barrierColor: const Color.fromRGBO(0, 0, 0, 0.541),
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      );
    },
    pageBuilder: (context, animation, secondaryAnimation) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final option in options)
              ListTile(
                leading: Icon(option.icon),
                title: Text(option.label),
                onTap: () {
                  Navigator.of(context).pop();
                  option.onTap();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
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
      tooltip: 'Add',
      onPressed: () => showAddMenu(context, options),
      child: const Icon(Icons.add),
    );
  }
}

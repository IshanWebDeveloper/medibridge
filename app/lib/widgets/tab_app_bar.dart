import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_bar_title.dart';

/// App bar for the 5 tab screens: ☰ on the left (added automatically by the
/// Scaffold because it has a drawer) and the bell on the right.
/// Implements PreferredSizeWidget because Scaffold.appBar needs a height.
class TabAppBar extends StatelessWidget implements PreferredSizeWidget {
  const TabAppBar({super.key, required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: AppBarTitle(icon: icon, text: title),
      actions: [
        IconButton(
          tooltip: 'Reminders',
          icon: const Icon(Icons.notifications_outlined),
          onPressed: () => context.push('/reminders'),
        ),
      ],
    );
  }
}

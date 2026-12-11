import 'package:flutter/material.dart';

import 'app_bar_title.dart';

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
    );
  }
}

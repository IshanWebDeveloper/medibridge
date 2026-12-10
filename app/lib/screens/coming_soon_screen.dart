import 'package:flutter/material.dart';

import '../widgets/app_bar_title.dart';
import '../widgets/state_views.dart';

class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: AppBarTitle(icon: icon, text: title),
      ),
      body: EmptyView(icon: icon),
    );
  }
}

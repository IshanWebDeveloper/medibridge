import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../widgets/app_drawer.dart';
import '../widgets/state_views.dart';
import '../widgets/tab_app_bar.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TabAppBar(icon: Icons.today, title: 'Today'),
      drawer: const AppDrawer(),
      body: EmptyView(
        icon: Icons.medication_outlined,
        message: 'Nothing to take today',
        actionLabel: 'Scan a prescription',
        actionIcon: Icons.photo_camera,
        onAction: () => context.go('/capture'),
      ),
    );
  }
}

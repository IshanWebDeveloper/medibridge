import 'package:flutter/material.dart';

import '../widgets/app_drawer.dart';
import '../widgets/state_views.dart';
import '../widgets/tab_app_bar.dart';

class CaptureScreen extends StatelessWidget {
  const CaptureScreen({super.key, this.kind = 'prescription'});

  final String kind;

  @override
  Widget build(BuildContext context) {
    final what = kind == 'lab' ? 'a lab report' : 'a prescription';
    return Scaffold(
      appBar: const TabAppBar(
        icon: Icons.photo_camera_outlined,
        title: 'Capture',
      ),
      drawer: const AppDrawer(),
      body: EmptyView(
        icon: Icons.photo_camera_outlined,
        message: 'Take a photo of $what to create a visit.',
      ),
    );
  }
}

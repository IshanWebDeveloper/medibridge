import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_provider.dart';
import '../widgets/app_bar_title.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authServiceProvider);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const AppBarTitle(icon: Icons.person_outline, text: 'Profile'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: CircleAvatar(
              radius: 40,
              backgroundColor: scheme.primaryContainer,
              child: Icon(
                Icons.person,
                size: 40,
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            auth.currentName ?? '',
            textAlign: TextAlign.center,
            style: text.headlineSmall,
          ),
          Text(
            auth.currentEmail ?? '',
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 32),
          Card.outlined(
            child: ListTile(
              leading: const Icon(Icons.shield_outlined),
              title: const Text('Your data'),
              subtitle: const Text(
                'Photos stay on this phone. Your visits, medicines and '
                'appointments are stored in your own Firebase account.',
              ),
            ),
          ),
          Card.outlined(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About MediBridge'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'MediBridge',
                applicationVersion: '1.0.0',
                applicationIcon: const Icon(Icons.medication, size: 40),
                children: const [
                  Text(
                    'Explains prescriptions and lab reports in plain English. '
                    'It is not medical advice.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          OutlinedButton.icon(
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
            style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}

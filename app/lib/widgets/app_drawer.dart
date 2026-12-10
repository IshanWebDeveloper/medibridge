import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';

/// The ☰ menu on the 5 tab screens.
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authServiceProvider);
    final scheme = Theme.of(context).colorScheme;

    void open(String path) {
      Navigator.of(context).pop();
      context.push(path);
    }

    return NavigationDrawer(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 24, 16, 16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                child: Icon(Icons.person, color: scheme.onPrimaryContainer),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      auth.currentName ?? 'MediBridge',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      auth.currentEmail ?? '',
                      style: Theme.of(context).textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _item(Icons.person_outline, 'Profile', () => open('/profile')),
        _item(
          Icons.notifications_outlined,
          'Reminders',
          () => open('/reminders'),
        ),
        _item(Icons.settings_outlined, 'Settings', () => open('/settings')),
        const Divider(indent: 28, endIndent: 28),
        _item(Icons.help_outline, 'Help', () => open('/help')),
        _item(Icons.info_outline, 'About', () => open('/about')),
        _item(Icons.shield_outlined, 'Privacy policy', () => open('/privacy')),
        const Divider(indent: 28, endIndent: 28),
        _item(Icons.logout, 'Log out', () {
          Navigator.of(context).pop();
          ref.read(authControllerProvider.notifier).signOut();
        }),
      ],
    );
  }

  Widget _item(IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 28),
      leading: Icon(icon),
      title: Text(label),
      onTap: onTap,
    );
  }
}

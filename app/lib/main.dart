import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_options.dart';
import 'utils/router.dart';
import 'utils/theme.dart';

Future<void> main() async {
  // Firebase talks to native Android code, which needs the Flutter binding
  // to exist before runApp creates it.
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // ProviderScope stores the state of every Riverpod provider.
  runApp(const ProviderScope(child: MediBridgeApp()));
}

class MediBridgeApp extends ConsumerWidget {
  const MediBridgeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'MediBridge',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ThemeMode.system, // The Settings screen will change this.
      routerConfig: router,
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_providers.dart';

class UserHomeScreen extends ConsumerWidget {
  const UserHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('User Home')),
      body: Center(
        child: FilledButton(
          onPressed: () => ref.read(firebaseAuthProvider).signOut(),
          style: FilledButton.styleFrom(minimumSize: const Size(160, 48)),
          child: const Text('Logout'),
        ),
      ),
    );
  }
}
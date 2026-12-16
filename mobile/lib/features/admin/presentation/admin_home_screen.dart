import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_providers.dart';

class AdminHomeScreen extends ConsumerWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Dashboard')),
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
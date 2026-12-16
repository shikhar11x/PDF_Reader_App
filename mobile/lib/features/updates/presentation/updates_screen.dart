import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/state_views.dart';

class UpdatesScreen extends StatelessWidget {
  const UpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Updates')),
      body: const EmptyView(
        title: 'Updates feed',
        message: 'Coming soon.',
        icon: Icons.campaign_outlined,
      ),
    );
  }
}
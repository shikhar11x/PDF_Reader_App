import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/state_views.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: const EmptyView(
        title: 'Reports library',
        message: 'Coming soon.',
        icon: Icons.picture_as_pdf_outlined,
      ),
    );
  }
}
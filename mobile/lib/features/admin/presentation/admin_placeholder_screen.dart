import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/state_views.dart';

class AdminPlaceholderScreen extends StatelessWidget {
  const AdminPlaceholderScreen({
    super.key,
    required this.title,
    required this.icon,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: EmptyView(title: '$title management', message: 'Coming soon.', icon: icon),
    );
  }
}
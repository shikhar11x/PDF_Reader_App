import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../updates/data/app_update.dart';
import 'admin_updates_repository.dart';

class AdminUpdateFormScreen extends ConsumerWidget {
  const AdminUpdateFormScreen({super.key, this.updateId});

  final String? updateId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = updateId;
    final title = Text(id == null ? 'New post' : 'Edit post');

    if (id == null) {
      return Scaffold(appBar: AppBar(title: title), body: const _UpdateForm());
    }

    final existing = ref.watch(adminUpdateProvider(id));
    return Scaffold(
      appBar: AppBar(title: title),
      body: existing.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(message: '$e'),
        data: (u) => u == null
            ? const EmptyView(title: 'Post not found')
            : _UpdateForm(existing: u),
      ),
    );
  }
}

class _UpdateForm extends ConsumerStatefulWidget {
  const _UpdateForm({this.existing});

  final AppUpdate? existing;

  @override
  ConsumerState<_UpdateForm> createState() => _UpdateFormState();
}

class _UpdateFormState extends ConsumerState<_UpdateForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _body;
  late UpdateType _type;
  late bool _publish;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final u = widget.existing;
    _title = TextEditingController(text: u?.title ?? '');
    _body = TextEditingController(text: u?.body ?? '');
    _type = u?.type ?? UpdateType.update;
    _publish = u?.isPublished ?? true;
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    try {
      await ref.read(adminUpdatesRepositoryProvider).save(
            existing: widget.existing,
            title: _title.text,
            body: _body.text,
            type: _type,
            publish: _publish,
          );
      if (mounted) context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AppTextField(
              controller: _title,
              label: 'Title',
              textInputAction: TextInputAction.next,
              validator: (v) => (v == null || v.trim().length < 3)
                  ? 'Enter at least 3 characters'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _body,
              minLines: 6,
              maxLines: 12,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Write something for the post'
                  : null,
              decoration: const InputDecoration(
                labelText: 'Description',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<UpdateType>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Type'),
              items: [
                for (final t in UpdateType.values)
                  DropdownMenuItem(value: t, child: Text(t.label)),
              ],
              onChanged: (v) => setState(() => _type = v ?? _type),
            ),
            const SizedBox(height: 12),
            Card(
              child: SwitchListTile(
                title: const Text('Publish'),
                subtitle: const Text('Visible to users when on'),
                value: _publish,
                onChanged: (v) => setState(() => _publish = v),
              ),
            ),
            const SizedBox(height: 24),
            AppButton(
              label: widget.existing == null ? 'Create post' : 'Save changes',
              isLoading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
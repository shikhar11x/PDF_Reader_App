import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../../reports/data/report.dart';
import 'admin_reports_repository.dart';

class AdminReportFormScreen extends ConsumerWidget {
  const AdminReportFormScreen({super.key, this.reportId});

  final String? reportId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = reportId;
    final title = Text(id == null ? 'New report' : 'Edit report');

    if (id == null) {
      return Scaffold(
        appBar: AppBar(title: title),
        body: const _ReportForm(),
      );
    }

    final existing = ref.watch(adminReportProvider(id));
    return Scaffold(
      appBar: AppBar(title: title),
      body: existing.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(message: '$e'),
        data: (r) => r == null
            ? const EmptyView(title: 'Report not found')
            : _ReportForm(existing: r),
      ),
    );
  }
}

class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm({this.existing});

  final Report? existing;

  @override
  ConsumerState<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<_ReportForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late String _category;
  late ReportAccess _access;
  late bool _publish;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final r = widget.existing;
    _title = TextEditingController(text: r?.title ?? '');
    _description = TextEditingController(text: r?.description ?? '');
    _category = reportCategories.contains(r?.category)
        ? r!.category
        : reportCategories.first;
    _access = r?.access ?? ReportAccess.paid;
    _publish = r?.isPublished ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    try {
      await ref.read(adminReportsRepositoryProvider).save(
            id: widget.existing?.id,
            title: _title.text,
            description: _description.text,
            category: _category,
            access: _access,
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
              controller: _description,
              minLines: 4,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: 'Description',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final c in reportCategories)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
            const SizedBox(height: 20),
            SegmentedButton<ReportAccess>(
              segments: const [
                ButtonSegment(
                  value: ReportAccess.paid,
                  label: Text('Paid'),
                  icon: Icon(Icons.lock_outline),
                ),
                ButtonSegment(
                  value: ReportAccess.free,
                  label: Text('Free'),
                  icon: Icon(Icons.lock_open_outlined),
                ),
              ],
              selected: {_access},
              onSelectionChanged: (s) => setState(() => _access = s.first),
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
              label: widget.existing == null ? 'Create report' : 'Save changes',
              isLoading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
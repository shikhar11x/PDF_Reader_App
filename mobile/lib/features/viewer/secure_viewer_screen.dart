import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/secure_screen.dart';
import '../../core/widgets/state_views.dart';
import '../auth/data/auth_providers.dart';
import '../reports/data/report.dart';
import 'report_file_repository.dart';

class SecureViewerScreen extends ConsumerStatefulWidget {
  const SecureViewerScreen({super.key, required this.report});

  final Report report;

  @override
  ConsumerState<SecureViewerScreen> createState() => _SecureViewerScreenState();
}

class _SecureViewerScreenState extends ConsumerState<SecureViewerScreen> {
  Uint8List? _bytes;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _bytes = null;
      _error = null;
    });
    try {
      await SecureScreen.enable();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not secure the screen, so the report was not opened.');
      }
      return;
    }
    try {
      final data = await ref
          .read(reportFileRepositoryProvider)
          .load(widget.report.id, expectedChunks: widget.report.chunkCount);
      if (mounted) setState(() => _bytes = data);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  void dispose() {
    _bytes = null;
    SecureScreen.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final mark = user?.email ?? 'user';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.report.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: _error != null
          ? ErrorView(message: _error!, onRetry: _start)
          : _bytes == null
              ? const LoadingView()
              : Stack(
                  children: [
                    PdfViewer.data(
                      _bytes!,
                      sourceName: 'report-${widget.report.id}',
                    ),
                    Positioned.fill(
                      child: IgnorePointer(child: _Watermark(text: mark)),
                    ),
                  ],
                ),
    );
  }
}

/// Repeating diagonal text with the reader's email and the time.
class _Watermark extends StatelessWidget {
  const _Watermark({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final stamp =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return ClipRect(
      child: Transform.rotate(
        angle: -0.5,
        child: OverflowBox(
          maxWidth: double.infinity,
          maxHeight: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var r = 0; r < 14; r++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var c = 0; c < 4; c++)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            '$text  $stamp',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.accent.withValues(alpha: 0.18),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
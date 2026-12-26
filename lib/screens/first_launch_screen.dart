import 'package:material_ui/material_ui.dart';

import '../core/models/folder_entry.dart';
import '../core/services/folder_service.dart';
import '../core/services/saf_service.dart';
import '../core/theme.dart';

class FirstLaunchScreen extends StatefulWidget {
  final VoidCallback onDone;
  const FirstLaunchScreen({super.key, required this.onDone});

  @override
  State<FirstLaunchScreen> createState() => _FirstLaunchScreenState();
}

class _FirstLaunchScreenState extends State<FirstLaunchScreen>
    with WidgetsBindingObserver {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_busy) {
      _finishIfGranted();
    }
  }

  Future<void> _finishIfGranted() async {
    if (!await SafService.instance.hasStoragePermission()) return;
    final root = await SafService.instance.storageRoot();
    await FolderService.instance.add(FolderEntry(
      uri: root,
      name: 'Internal storage',
      addedAt: DateTime.now(),
    ));
    widget.onDone();
  }

  Future<void> _choose() async {
    setState(() => _busy = true);
    try {
      if (await SafService.instance.hasStoragePermission()) {
        await _finishIfGranted();
      } else {
        await SafService.instance.requestStoragePermission();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.inventory_2, color: kGold, size: 26),
                  const SizedBox(width: 8),
                  Text('ExtBox',
                      style: AppText.title
                          .copyWith(color: context.onSurfaceColor)),
                  const Spacer(),
                  Text('Offline',
                      style: AppText.details.copyWith(color: context.subtextColor)),
                ],
              ),
              Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.outlineColor),
                    ),
                    child: const Icon(Icons.inventory_2,
                        color: kGold, size: 36),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'A box that opens any file.',
                    textAlign: TextAlign.center,
                    style: AppText.title.copyWith(
                      fontSize: 24,
                      height: 1.25,
                      color: context.onSurfaceColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Scan your phone offline to group every file by format: PDFs, images, audio, and more in one place.',
                    textAlign: TextAlign.center,
                    style: AppText.fileName
                        .copyWith(color: context.subtextColor),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.outlineColor),
                    ),
                    child: Column(
                      children: [
                        _infoRow(context, Icons.visibility,
                            'Read-only access. Your files stay untouched.'),
                        const SizedBox(height: 12),
                        _infoRow(context, Icons.wifi_off,
                            'No internet permission. No account required.'),
                      ],
                    ),
                  ),
                ],
              ),
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: kGold,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _busy ? null : _choose,
                      icon: const Icon(Icons.folder_open, size: 20),
                      label: Text(_busy ? 'Opening...' : 'Allow storage access',
                          style: AppText.fileNameMedium),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'All-files read-only permission · Offline only',
                    style: AppText.details.copyWith(color: context.subtextColor),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(BuildContext context, IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 20, color: context.accentTextColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: AppText.details
                  .copyWith(color: context.onSurfaceColor)),
        ),
      ],
    );
  }
}

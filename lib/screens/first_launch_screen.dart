import 'package:material_ui/material_ui.dart';

import '../core/models/folder_entry.dart';
import '../core/services/folder_service.dart';
import '../core/services/saf_service.dart';
import '../core/theme.dart';

class FirstLaunchScreen extends StatefulWidget {
  final void Function() onDone;
  const FirstLaunchScreen({super.key, required this.onDone});

  @override
  State<FirstLaunchScreen> createState() => _FirstLaunchScreenState();
}

class _FirstLaunchScreenState extends State<FirstLaunchScreen> {
  bool _busy = false;

  Future<void> _choose() async {
    setState(() => _busy = true);
    try {
      final picked = await SafService.instance.pickDirectory();
      if (picked == null) return;
      await FolderService.instance.add(FolderEntry(
        uri: picked.uri,
        name: picked.name,
        addedAt: DateTime.now(),
      ));
      widget.onDone();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentText = isDark ? kGold : AppTheme.lightAccentText;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.inventory_2, color: kGold, size: 28),
                  const SizedBox(width: 8),
                  Text('ExtBox',
                      style: Theme.of(context).textTheme.titleLarge),
                  const Spacer(),
                  Text('Offline',
                      style: TextStyle(
                          fontSize: 12, color: Theme.of(context).hintColor)),
                ],
              ),
              Column(
                children: [
                  Text('A box that opens any file.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 12),
                  Text(
                    'Scan your phone offline to group every file by format.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 16,
                        color: isDark
                            ? AppTheme.darkSubtext
                            : AppTheme.lightSubtext),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.darkSurface
                          : AppTheme.lightSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: isDark
                              ? AppTheme.darkOutline
                              : AppTheme.lightOutline),
                    ),
                    child: Column(
                      children: [
                        Row(children: [
                          Icon(Icons.visibility, color: accentText),
                          const SizedBox(width: 8),
                          const Expanded(
                              child: Text('Read-only access. Your files stay untouched.')),
                        ]),
                        const SizedBox(height: 8),
                        Row(children: [
                          Icon(Icons.wifi_off, color: accentText),
                          const SizedBox(width: 8),
                          const Expanded(
                              child: Text('No internet permission. No account required.')),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kGold,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _busy ? null : _choose,
                  icon: const Icon(Icons.folder_open),
                  label: Text(_busy ? 'Opening...' : 'Allow storage access'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

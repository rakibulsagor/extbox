import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';

import '../core/theme.dart';
import 'viewer_top_bar.dart';

class UnsupportedViewer extends StatelessWidget {
  final String uri;
  final String name;

  const UnsupportedViewer({super.key, required this.uri, required this.name});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ViewerTopBar(uri: uri, name: name),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.insert_drive_file,
                  size: 64, color: context.accentTextColor),
              const SizedBox(height: 16),
              Text("Can't preview this file.",
                  style: AppText.fileNameMedium
                      .copyWith(color: context.onSurfaceColor)),
              const SizedBox(height: 8),
              Text('Open it in another app to view it.',
                  textAlign: TextAlign.center,
                  style:
                      AppText.details.copyWith(color: context.subtextColor)),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: kGold,
                  foregroundColor: Colors.black,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => OpenFilex.open(uri),
                icon: const Icon(Icons.open_in_new, size: 20),
                label: Text('Open with', style: AppText.fileNameMedium),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

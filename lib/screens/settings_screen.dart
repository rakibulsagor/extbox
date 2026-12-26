import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

class SettingsScreen extends StatelessWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  const SettingsScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final dark = themeMode == ThemeMode.dark;
    return Scaffold(
      appBar: AppBar(
        title: Text('Settings',
            style: AppText.title.copyWith(color: context.onSurfaceColor)),
        shape: Border(bottom: BorderSide(color: context.outlineColor)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('APPEARANCE',
              style: AppText.detailsMedium.copyWith(
                color: context.subtextColor,
                letterSpacing: 0.8,
              )),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.outlineColor),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Theme',
                        style: AppText.fileNameMedium
                            .copyWith(color: context.onSurfaceColor)),
                    Text(dark ? 'Dark (default)' : 'Light',
                        style: AppText.details
                            .copyWith(color: context.accentTextColor)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _themeButton(context, true, 'Dark', Icons.dark_mode, dark)),
                    const SizedBox(width: 8),
                    Expanded(child: _themeButton(context, false, 'Light', Icons.light_mode, !dark)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('OFFLINE & READ-ONLY',
              style: AppText.detailsMedium.copyWith(
                color: context.subtextColor,
                letterSpacing: 0.8,
              )),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.outlineColor),
            ),
            child: Column(
              children: [
                _row(context, 'Read-only previews',
                    'Files cannot be edited inside ExtBox'),
                Divider(height: 1, color: context.outlineColor),
                _row(context, 'No internet permission',
                    'ExtBox never connects to the internet'),
                Divider(height: 1, color: context.outlineColor),
                _row(context, 'Full storage access',
                    'All-files read-only permission, files stay in place'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _themeButton(
      BuildContext context, bool forDark, String label, IconData icon, bool selected) {
    return SizedBox(
      height: 48,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor:
              selected ? kGold : context.surfaceElevatedColor,
          foregroundColor: selected ? Colors.black : context.onSurfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          side: selected ? BorderSide.none : BorderSide(color: context.outlineColor),
        ),
        onPressed: () => onThemeChanged(forDark ? ThemeMode.dark : ThemeMode.light),
        icon: Icon(icon, size: 18),
        label: Text(label, style: AppText.fileNameMedium),
      ),
    );
  }

  Widget _row(BuildContext context, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppText.fileName
                        .copyWith(color: context.onSurfaceColor)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: AppText.details
                        .copyWith(color: context.subtextColor)),
              ],
            ),
          ),
          Icon(Icons.check_circle, size: 20, color: context.accentTextColor),
        ],
      ),
    );
  }
}

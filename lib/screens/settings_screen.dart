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
          _label(context, 'APPEARANCE'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _card(context),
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
                    Expanded(
                        child: _themeButton(
                            context, true, 'Dark', Icons.dark_mode, dark)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _themeButton(
                            context, false, 'Light', Icons.light_mode, !dark)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _label(context, 'OFFLINE & READ-ONLY'),
          const SizedBox(height: 8),
          Container(
            decoration: _card(context),
            child: Column(
              children: [
                _row(context, 'Read-only previews',
                    'Files cannot be edited inside ExtBox',
                    trailingIcon: Icons.lock_outline),
                Divider(height: 1, color: context.outlineColor),
                _row(context, 'Text & CSV limit',
                    'Files up to 5 MB preview inline',
                    trailingText: '5 MB'),
                Divider(height: 1, color: context.outlineColor),
                _row(context, 'Recycle Bin retention',
                    'Auto-deleted permanently after 30 days',
                    trailingText: '30 days'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _label(context, 'ABOUT'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _card(context),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset('design/extbox-logo.png',
                      width: 40, height: 40, fit: BoxFit.cover),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ExtBox',
                        style: AppText.fileNameMedium
                            .copyWith(color: context.onSurfaceColor)),
                    const SizedBox(height: 2),
                    Text('Version 1.0.6 · No internet · No account',
                        style: AppText.details
                            .copyWith(color: context.subtextColor)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _card(BuildContext context) => BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.outlineColor),
      );

  Widget _label(BuildContext context, String text) => Text(text,
      style: AppText.detailsMedium.copyWith(
        color: context.subtextColor,
        letterSpacing: 0.8,
      ));

  Widget _themeButton(BuildContext context, bool forDark, String label,
      IconData icon, bool selected) {
    return SizedBox(
      height: 48,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: selected ? kGold : context.surfaceElevatedColor,
          foregroundColor: selected ? Colors.black : context.onSurfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          side: selected
              ? BorderSide.none
              : BorderSide(color: context.outlineColor),
        ),
        onPressed: () =>
            onThemeChanged(forDark ? ThemeMode.dark : ThemeMode.light),
        icon: Icon(icon, size: 18),
        label: Text(label, style: AppText.fileNameMedium),
      ),
    );
  }

  Widget _row(BuildContext context, String title, String subtitle,
      {String? trailingText, IconData? trailingIcon}) {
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
          if (trailingText != null)
            Text(trailingText,
                style: AppText.details.copyWith(color: context.subtextColor)),
          if (trailingIcon != null)
            Icon(trailingIcon, size: 20, color: context.accentTextColor),
        ],
      ),
    );
  }
}

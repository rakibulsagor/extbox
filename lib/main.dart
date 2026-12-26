import 'package:material_ui/material_ui.dart';

import 'core/models/folder_entry.dart';
import 'core/services/folder_service.dart';
import 'core/services/saf_service.dart';
import 'core/services/storage_service.dart';
import 'core/theme.dart';
import 'screens/first_launch_screen.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ExtBoxApp());
}

class ExtBoxApp extends StatefulWidget {
  const ExtBoxApp({super.key});

  @override
  State<ExtBoxApp> createState() => _ExtBoxAppState();
}

class _ExtBoxAppState extends State<ExtBoxApp> {
  final _storage = AppStorage();
  ThemeMode _mode = ThemeMode.dark;
  bool _ready = false;
  bool _hasFolders = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final m = await _storage.loadThemeMode();
    var folders = await FolderService.instance.load();
    // Old builds stored SAF content:// URIs. Reset them for full storage.
    if (folders.any((f) => !f.uri.startsWith('/'))) {
      await FolderService.instance.clear();
      folders = [];
    }
    if (folders.isEmpty) {
      final granted = await SafService.instance.hasStoragePermission();
      if (granted) {
        final root = await SafService.instance.storageRoot();
        final entry = FolderEntry(
          uri: root,
          name: 'Internal storage',
          addedAt: DateTime.now(),
        );
        await FolderService.instance.add(entry);
        folders = [entry];
      }
    }
    if (!mounted) return;
    setState(() {
      _mode = m == 'light' ? ThemeMode.light : ThemeMode.dark;
      _hasFolders = folders.isNotEmpty;
      _ready = true;
    });
  }

  void setThemeMode(ThemeMode mode) {
    setState(() => _mode = mode);
    _storage.saveThemeMode(mode == ThemeMode.light ? 'light' : 'dark');
  }

  void _onFirstLaunchDone() {
    setState(() => _hasFolders = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const MaterialApp(
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    return MaterialApp(
      title: 'ExtBox',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _mode,
      home: _hasFolders
          ? HomeScreen(onThemeChanged: setThemeMode, themeMode: _mode)
          : FirstLaunchScreen(onDone: _onFirstLaunchDone),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../core/formats.dart';
import '../core/services/storage_service.dart';
import '../core/theme.dart';

class ExtrasScreen extends StatefulWidget {
  const ExtrasScreen({super.key});

  @override
  State<ExtrasScreen> createState() => _ExtrasScreenState();
}

class _ExtrasScreenState extends State<ExtrasScreen> {
  final _storage = AppStorage();
  final _customController = TextEditingController();
  final _searchController = TextEditingController();
  List<String> _added = [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _customController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final a = await _storage.loadExtraExts();
    if (!mounted) return;
    setState(() {
      _added = a;
      _loading = false;
    });
  }

  Future<void> _save() => _storage.saveExtraExts(_added);

  List<FormatSpec> get _allSpecs {
    final list = <FormatSpec>[...extraCatalog];
    for (final ext in _added) {
      final spec = specForExt(ext);
      if (list.any((s) => s.id == spec.id)) continue;
      list.add(spec);
    }
    return list;
  }

  List<FormatSpec> get _visible {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _allSpecs;
    return _allSpecs
        .where((s) =>
            s.name.toLowerCase().contains(q) ||
            s.extLabel.toLowerCase().contains(q))
        .toList();
  }

  bool _isAdded(FormatSpec s) => _added.any((e) => s.exts.contains(e));

  Future<void> _toggle(FormatSpec s) async {
    if (_isAdded(s)) {
      setState(() => _added.removeWhere((e) => s.exts.contains(e)));
      _snack('Removed ${s.name} from Home');
    } else {
      setState(() => _added.add(s.exts.first));
      _snack('Added ${s.name} to Home');
    }
    await _save();
  }

  Future<void> _addCustom() async {
    var raw = _customController.text.trim().toLowerCase();
    raw = raw.replaceAll(RegExp(r'^\.+'), '');
    if (raw.isEmpty || !RegExp(r'^[a-z0-9]{1,12}$').hasMatch(raw)) {
      _snack('Enter a valid extension like .log');
      return;
    }
    if (baseExtSet.contains(raw)) {
      _snack('.$raw is already on Home');
      return;
    }
    final spec = specForExt(raw);
    if (_isAdded(spec)) {
      _snack('.$raw is already added');
      return;
    }
    setState(() {
      _added.add(spec.exts.first);
      _customController.clear();
    });
    await _save();
    _snack('Added .$raw to Home');
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Extras',
            style: AppText.title.copyWith(color: context.onSurfaceColor)),
        shape: Border(bottom: BorderSide(color: context.outlineColor)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(child: _inputField(context)),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: kGold,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _addCustom,
                        icon: const Icon(Icons.add, size: 20),
                        label: Text('Add', style: AppText.fileNameMedium),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Add a custom extension to Home, for example .svg, .log, .ini',
                    style:
                        AppText.details.copyWith(color: context.subtextColor)),
                const SizedBox(height: 16),
                _searchField(context),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('AVAILABLE FORMATS',
                        style: AppText.detailsMedium.copyWith(
                          color: context.subtextColor,
                          letterSpacing: 0.8,
                        )),
                    Text('${_added.length} added to Home',
                        style: AppText.details
                            .copyWith(color: context.accentTextColor)),
                  ],
                ),
                const SizedBox(height: 8),
                if (_visible.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text('No formats match your search',
                          style: AppText.fileName
                              .copyWith(color: context.subtextColor)),
                    ),
                  )
                else
                  ..._visible.map(_row),
              ],
            ),
    );
  }

  Widget _inputField(BuildContext context) {
    return TextField(
      controller: _customController,
      style: AppText.mono.copyWith(color: context.onSurfaceColor),
      onSubmitted: (_) => _addCustom(),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: context.surfaceColor,
        prefixIcon:
            Icon(Icons.extension, size: 20, color: context.subtextColor),
        hintText: 'e.g. .svg, .log, .ini',
        hintStyle: AppText.mono.copyWith(color: context.subtextColor),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: context.outlineColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kGold),
        ),
      ),
    );
  }

  Widget _searchField(BuildContext context) {
    return TextField(
      controller: _searchController,
      style: AppText.fileName.copyWith(color: context.onSurfaceColor),
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: context.surfaceColor,
        prefixIcon: Icon(Icons.search, size: 20, color: context.subtextColor),
        hintText: 'Search formats (.json, .webp, .mkv)...',
        hintStyle: AppText.fileName.copyWith(color: context.subtextColor),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: context.outlineColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kGold),
        ),
      ),
    );
  }

  Widget _row(FormatSpec s) {
    final added = _isAdded(s);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _toggle(s),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: added ? kGold : context.outlineColor,
            width: added ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(s.icon, size: 22, color: context.accentTextColor),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.name,
                      style: AppText.fileNameMedium
                          .copyWith(color: context.onSurfaceColor)),
                  Text(s.extLabel,
                      style: AppText.mono
                          .copyWith(color: context.subtextColor)),
                ],
              ),
            ),
            Text(added ? 'Added' : 'Add',
                style: AppText.detailsMedium.copyWith(
                  color: added ? context.accentTextColor : context.subtextColor,
                )),
            const SizedBox(width: 6),
            Icon(
              added ? Icons.check_circle : Icons.add_circle_outline,
              size: 22,
              color: added ? context.accentTextColor : context.subtextColor,
            ),
          ],
        ),
      ),
    );
  }
}

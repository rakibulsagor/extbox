import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/favorite_entry.dart';
import '../models/folder_entry.dart';
import '../models/recycle_entry.dart';
import '../models/recent_entry.dart';

/// Thin wrapper around [SharedPreferences] for all persisted app state.
class AppStorage {
  static const _kFolders = 'folders';
  static const _kFavorites = 'favorites';
  static const _kRecent = 'recent';
  static const _kRecycle = 'recycle';
  static const _kThemeMode = 'theme_mode'; // 'dark' | 'light'
  static const _kViewMode = 'view_mode'; // 'grid' | 'list'
  static const _kSort = 'sort'; // name|date|size|type
  static const _kExtraExts = 'extra_exts';
  static const _kFormatOrder = 'format_order';

  SharedPreferences? _prefs;
  Future<SharedPreferences> get _p async =>
      _prefs ??= await SharedPreferences.getInstance();

  // ---- folders ----
  Future<List<FolderEntry>> loadFolders() async {
    final p = await _p;
    final raw = p.getString(_kFolders);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => FolderEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveFolders(List<FolderEntry> folders) async {
    final p = await _p;
    await p.setString(
        _kFolders, jsonEncode(folders.map((e) => e.toJson()).toList()));
  }

  // ---- favorites ----
  Future<List<FavoriteEntry>> loadFavorites() async {
    final p = await _p;
    final raw = p.getString(_kFavorites);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => FavoriteEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveFavorites(List<FavoriteEntry> favs) async {
    final p = await _p;
    await p.setString(
        _kFavorites, jsonEncode(favs.map((e) => e.toJson()).toList()));
  }

  // ---- recent (max 50) ----
  Future<List<RecentEntry>> loadRecent() async {
    final p = await _p;
    final raw = p.getString(_kRecent);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => RecentEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveRecent(List<RecentEntry> recent) async {
    final p = await _p;
    final trimmed = recent.length > 50 ? recent.sublist(0, 50) : recent;
    await p.setString(
        _kRecent, jsonEncode(trimmed.map((e) => e.toJson()).toList()));
  }

  Future<void> clearRecent() async {
    final p = await _p;
    await p.remove(_kRecent);
  }

  // ---- recycle bin ----
  Future<List<RecycleEntry>> loadRecycle() async {
    final p = await _p;
    final raw = p.getString(_kRecycle);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => RecycleEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveRecycle(List<RecycleEntry> entries) async {
    final p = await _p;
    await p.setString(
        _kRecycle, jsonEncode(entries.map((e) => e.toJson()).toList()));
  }

  // ---- theme ----
  Future<String> loadThemeMode() async {
    final p = await _p;
    return p.getString(_kThemeMode) ?? 'dark';
  }

  Future<void> saveThemeMode(String mode) async {
    final p = await _p;
    await p.setString(_kThemeMode, mode);
  }

  // ---- view mode / sort ----
  Future<String> loadViewMode() async {
    final p = await _p;
    return p.getString(_kViewMode) ?? 'grid';
  }

  Future<void> saveViewMode(String mode) async {
    final p = await _p;
    await p.setString(_kViewMode, mode);
  }

  Future<String> loadSort() async {
    final p = await _p;
    return p.getString(_kSort) ?? 'name';
  }

  Future<void> saveSort(String sort) async {
    final p = await _p;
    await p.setString(_kSort, sort);
  }

  // ---- extra formats added from Extras ----
  Future<List<String>> loadExtraExts() async {
    final p = await _p;
    final raw = p.getString(_kExtraExts);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.map((e) => e.toString()).toList();
  }

  Future<void> saveExtraExts(List<String> exts) async {
    final p = await _p;
    await p.setString(_kExtraExts, jsonEncode(exts));
  }

  // ---- Home format order (list of format ids) ----
  Future<List<String>> loadFormatOrder() async {
    final p = await _p;
    final raw = p.getString(_kFormatOrder);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.map((e) => e.toString()).toList();
  }

  Future<void> saveFormatOrder(List<String> ids) async {
    final p = await _p;
    await p.setString(_kFormatOrder, jsonEncode(ids));
  }
}

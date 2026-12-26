import 'package:material_ui/material_ui.dart';

/// A file format shown on Home or in Extras.
class FormatSpec {
  final String id;
  final String name;
  final String extLabel;
  final List<String> exts;
  final IconData icon;
  final bool base;

  const FormatSpec({
    required this.id,
    required this.name,
    required this.extLabel,
    required this.exts,
    required this.icon,
    this.base = false,
  });
}

/// The 12 formats always shown on Home.
const List<FormatSpec> baseFormats = [
  FormatSpec(
      id: 'pdf',
      name: 'PDF',
      extLabel: '.pdf',
      exts: ['pdf'],
      icon: Icons.picture_as_pdf,
      base: true),
  FormatSpec(
      id: 'png',
      name: 'PNG',
      extLabel: '.png',
      exts: ['png'],
      icon: Icons.image,
      base: true),
  FormatSpec(
      id: 'jpg',
      name: 'JPG',
      extLabel: '.jpg',
      exts: ['jpg', 'jpeg'],
      icon: Icons.photo,
      base: true),
  FormatSpec(
      id: 'csv',
      name: 'CSV',
      extLabel: '.csv',
      exts: ['csv'],
      icon: Icons.table_chart,
      base: true),
  FormatSpec(
      id: 'docx',
      name: 'DOCX',
      extLabel: '.docx',
      exts: ['docx'],
      icon: Icons.article,
      base: true),
  FormatSpec(
      id: 'xlsx',
      name: 'XLSX',
      extLabel: '.xlsx',
      exts: ['xlsx'],
      icon: Icons.grid_on,
      base: true),
  FormatSpec(
      id: 'pptx',
      name: 'PPTX',
      extLabel: '.pptx',
      exts: ['pptx'],
      icon: Icons.slideshow,
      base: true),
  FormatSpec(
      id: 'txt',
      name: 'TXT',
      extLabel: '.txt',
      exts: ['txt'],
      icon: Icons.description,
      base: true),
  FormatSpec(
      id: 'mp4',
      name: 'MP4',
      extLabel: '.mp4',
      exts: ['mp4'],
      icon: Icons.smart_display,
      base: true),
  FormatSpec(
      id: 'mp3',
      name: 'MP3',
      extLabel: '.mp3',
      exts: ['mp3'],
      icon: Icons.audio_file,
      base: true),
  FormatSpec(
      id: 'archives',
      name: 'Archives',
      extLabel: '.zip .rar',
      exts: ['zip', 'rar', '7z', 'tar', 'gz'],
      icon: Icons.folder_zip,
      base: true),
  FormatSpec(
      id: 'apks',
      name: 'APKs',
      extLabel: '.apk',
      exts: ['apk'],
      icon: Icons.android,
      base: true),
];

/// Formats that can be added to Home from the Extras screen.
const List<FormatSpec> extraCatalog = [
  FormatSpec(
      id: 'json',
      name: 'JSON',
      extLabel: '.json',
      exts: ['json'],
      icon: Icons.data_object),
  FormatSpec(
      id: 'webp',
      name: 'WebP',
      extLabel: '.webp',
      exts: ['webp'],
      icon: Icons.image),
  FormatSpec(
      id: 'md',
      name: 'Markdown',
      extLabel: '.md',
      exts: ['md'],
      icon: Icons.article),
  FormatSpec(
      id: 'mkv',
      name: 'MKV Video',
      extLabel: '.mkv',
      exts: ['mkv'],
      icon: Icons.movie),
  FormatSpec(
      id: 'flac',
      name: 'FLAC Audio',
      extLabel: '.flac',
      exts: ['flac'],
      icon: Icons.graphic_eq),
  FormatSpec(
      id: 'heic',
      name: 'HEIC Photo',
      extLabel: '.heic',
      exts: ['heic'],
      icon: Icons.image),
  FormatSpec(
      id: 'webm',
      name: 'WEBM',
      extLabel: '.webm',
      exts: ['webm'],
      icon: Icons.videocam),
  FormatSpec(
      id: 'gif',
      name: 'GIF',
      extLabel: '.gif',
      exts: ['gif'],
      icon: Icons.image),
  FormatSpec(
      id: 'wav',
      name: 'WAV',
      extLabel: '.wav',
      exts: ['wav'],
      icon: Icons.graphic_eq),
  FormatSpec(
      id: 'm4a',
      name: 'M4A',
      extLabel: '.m4a',
      exts: ['m4a'],
      icon: Icons.music_note),
  FormatSpec(
      id: 'svg',
      name: 'SVG',
      extLabel: '.svg',
      exts: ['svg'],
      icon: Icons.polyline),
  FormatSpec(
      id: 'xml',
      name: 'XML',
      extLabel: '.xml',
      exts: ['xml'],
      icon: Icons.code),
  FormatSpec(
      id: 'yaml',
      name: 'YAML',
      extLabel: '.yaml .yml',
      exts: ['yaml', 'yml'],
      icon: Icons.data_object),
  FormatSpec(
      id: 'log',
      name: 'LOG',
      extLabel: '.log',
      exts: ['log'],
      icon: Icons.notes),
  FormatSpec(
      id: 'html',
      name: 'HTML',
      extLabel: '.html',
      exts: ['html', 'htm'],
      icon: Icons.code),
  FormatSpec(
      id: 'css',
      name: 'CSS',
      extLabel: '.css',
      exts: ['css'],
      icon: Icons.palette),
  FormatSpec(
      id: 'js',
      name: 'JavaScript',
      extLabel: '.js',
      exts: ['js'],
      icon: Icons.javascript),
  FormatSpec(
      id: 'py',
      name: 'Python',
      extLabel: '.py',
      exts: ['py'],
      icon: Icons.terminal),
  FormatSpec(
      id: 'dart',
      name: 'Dart',
      extLabel: '.dart',
      exts: ['dart'],
      icon: Icons.code),
  FormatSpec(
      id: 'kt',
      name: 'Kotlin',
      extLabel: '.kt',
      exts: ['kt'],
      icon: Icons.code),
  FormatSpec(
      id: 'java',
      name: 'Java',
      extLabel: '.java',
      exts: ['java'],
      icon: Icons.code),
  FormatSpec(
      id: 'sh',
      name: 'Shell',
      extLabel: '.sh',
      exts: ['sh'],
      icon: Icons.terminal),
  FormatSpec(
      id: 'ini',
      name: 'INI',
      extLabel: '.ini',
      exts: ['ini'],
      icon: Icons.settings),
];

final Set<String> baseExtSet = {
  for (final s in baseFormats) ...s.exts,
};

/// Spec for an extension added from Extras.
/// Uses the catalog entry when known, else builds a simple spec.
FormatSpec specForExt(String ext) {
  final e = ext.toLowerCase();
  for (final s in baseFormats) {
    if (s.exts.contains(e)) return s;
  }
  for (final s in extraCatalog) {
    if (s.exts.contains(e)) return s;
  }
  return FormatSpec(
    id: e,
    name: e.toUpperCase(),
    extLabel: '.$e',
    exts: [e],
    icon: Icons.insert_drive_file,
  );
}

bool isOfficeExt(String ext) =>
    ext == 'docx' || ext == 'xlsx' || ext == 'pptx';

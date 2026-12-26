import 'package:intl/intl.dart';

/// Returns the lowercased extension without the dot.
String fileExt(String name) {
  final i = name.lastIndexOf('.');
  if (i < 0 || i == name.length - 1) return '';
  return name.substring(i + 1).toLowerCase();
}

enum FileKind { image, pdf, video, audio, text, csv, archive, other }

FileKind fileKind(String name) {
  final e = fileExt(name);
  const images = {'jpg', 'jpeg', 'png', 'webp', 'gif'};
  const videos = {'mp4', 'mkv', 'webm'};
  const audios = {'mp3', 'wav', 'm4a'};
  const texts = {'txt', 'md', 'json', 'dart', 'js', 'ts', 'py', 'java', 'kt',
    'c', 'cpp', 'h', 'hpp', 'cs', 'go', 'rs', 'html', 'css', 'xml', 'yaml',
    'yml', 'log', 'sh', 'bat', 'ini', 'cfg', 'conf'};
  if (images.contains(e)) return FileKind.image;
  if (e == 'pdf') return FileKind.pdf;
  if (videos.contains(e)) return FileKind.video;
  if (audios.contains(e)) return FileKind.audio;
  if (e == 'csv') return FileKind.csv;
  if (texts.contains(e)) return FileKind.text;
  if (e == 'docx' || e == 'xlsx' || e == 'pptx') return FileKind.archive;
  return FileKind.other;
}

bool isImageName(String name) => fileKind(name) == FileKind.image;

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
}

String formatDate(int millis) {
  if (millis <= 0) return '';
  return DateFormat('yyyy-MM-dd HH:mm').format(
    DateTime.fromMillisecondsSinceEpoch(millis),
  );
}

const int textCapBytes = 5 * 1024 * 1024;

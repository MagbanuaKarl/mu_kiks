import 'dart:io';
import 'package:path/path.dart' as p;

/// Read-only audio file utilities (never moves or modifies user files).
class FileUtils {
  static const Set<String> supportedAudioExtensions = {
    '.mp3',
    '.flac',
    '.m4a',
    '.aac',
    '.ogg',
    '.opus',
    '.wav',
  };

  /// Returns true if [filePath] has a supported audio extension.
  static bool isSupportedAudioFile(String filePath) {
    final ext = p.extension(filePath).toLowerCase();
    return supportedAudioExtensions.contains(ext);
  }

  /// Extracts a clean display folder name from a file path or relative path.
  static String folderNameFromPath(String filePath) {
    if (filePath.isEmpty) return 'Unknown';
    final normalized = filePath.replaceAll('\\', '/');
    final dirPath = p.dirname(normalized);
    if (dirPath == '.' || dirPath == '/' || dirPath.isEmpty) {
      return 'Internal Storage';
    }
    return p.basename(dirPath);
  }

  /// Safely checks whether a local file exists on disk.
  static bool fileExistsSync(String filePath) {
    if (filePath.isEmpty) return false;
    try {
      return File(filePath).existsSync();
    } catch (_) {
      return false;
    }
  }
}

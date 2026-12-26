import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionUtils {
  /// Checks whether audio read permission is already granted.
  static Future<bool> hasAudioPermission() async {
    if (!Platform.isAndroid) return true;
    final sdkInt = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
    if (sdkInt >= 33) {
      return await Permission.audio.isGranted;
    }
    return await Permission.storage.isGranted;
  }

  /// Requests Play-Store-compliant audio read permission (and notification
  /// permission on Android 13+ for foreground playback controls).
  static Future<bool> requestAllNeededPermissions() async {
    if (!Platform.isAndroid) return true;

    final androidInfo = await DeviceInfoPlugin().androidInfo;
    final sdkInt = androidInfo.version.sdkInt;

    if (sdkInt >= 33) {
      final audioStatus = await Permission.audio.request();
      // Notification permission is optional — playback still works if denied.
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }
      return audioStatus.isGranted;
    } else {
      final storageStatus = await Permission.storage.request();
      return storageStatus.isGranted;
    }
  }

  /// Opens the system app settings page when permission is permanently denied.
  static Future<bool> openSettings() => openAppSettings();
}

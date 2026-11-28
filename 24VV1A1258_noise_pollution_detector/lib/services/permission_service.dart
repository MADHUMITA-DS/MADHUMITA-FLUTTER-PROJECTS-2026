import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static final PermissionService instance = PermissionService._internal();

  PermissionService._internal();

  bool get _isDesktopOrWeb =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS;

  Future<bool> isMicrophoneGranted() async {
    if (_isDesktopOrWeb) {
      return true;
    }
    return Permission.microphone.isGranted;
  }

  Future<bool> requestMicrophone() async {
    if (_isDesktopOrWeb) {
      return true;
    }

    var status = await Permission.microphone.status;
    if (status.isGranted) return true;
    if (status.isPermanentlyDenied) return false;

    status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<bool> requestLocation() async {
    if (_isDesktopOrWeb) {
      return true;
    }

    var status = await Permission.locationWhenInUse.status;
    if (status.isGranted) return true;
    if (status.isPermanentlyDenied) return false;

    status = await Permission.locationWhenInUse.request();
    return status.isGranted;
  }

  Future<void> openSettings() async {
    if (!_isDesktopOrWeb) {
      await openAppSettings();
    }
  }
}

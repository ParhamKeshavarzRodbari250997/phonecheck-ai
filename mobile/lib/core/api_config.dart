import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

/// Default API port. Use 9000 — Windows Hyper-V often blocks 8000–8139.
const apiPort = 9000;

/// Your PC's Wi‑Fi/LAN IP — NOT 127.0.0.1 on a real phone (that points at the phone itself).
/// Override: `flutter run --dart-define=PC_LAN_HOST=192.168.1.42`
const pcLanHost = String.fromEnvironment('PC_LAN_HOST', defaultValue: '192.168.113.60');

const apiBaseUrlOverride = String.fromEnvironment('API_BASE_URL');

/// Resolves where the Django API lives for this device.
Future<String> resolveApiBaseUrl() async {
  if (apiBaseUrlOverride.isNotEmpty) return apiBaseUrlOverride;

  if (Platform.isAndroid) {
    final android = await DeviceInfoPlugin().androidInfo;
    if (android.isPhysicalDevice) {
      return 'http://$pcLanHost:$apiPort';
    }
    return 'http://10.0.2.2:$apiPort';
  }

  return 'http://127.0.0.1:$apiPort';
}

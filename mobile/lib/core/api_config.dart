import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

/// Production API. Set at release build:
/// `--dart-define=API_BASE_URL=https://api.yourdomain.com`
const productionApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://95.179.242.147',
);

/// Default API port for local dev overrides.
const apiPort = 9000;

/// Local dev: PC Wi‑Fi/LAN IP when testing against `runserver` on your machine.
/// `flutter run --dart-define=USE_PRODUCTION_API=false --dart-define=PC_LAN_HOST=192.168.1.42`
const pcLanHost = String.fromEnvironment('PC_LAN_HOST', defaultValue: '192.168.113.60');

const useProductionApi = bool.fromEnvironment('USE_PRODUCTION_API', defaultValue: true);

/// Resolves where the Django API lives for this device.
Future<String> resolveApiBaseUrl() async {
  if (productionApiBaseUrl.isNotEmpty && useProductionApi) {
    return productionApiBaseUrl;
  }

  if (Platform.isAndroid) {
    final android = await DeviceInfoPlugin().androidInfo;
    if (android.isPhysicalDevice) {
      return 'http://$pcLanHost:$apiPort';
    }
    return 'http://10.0.2.2:$apiPort';
  }

  return 'http://127.0.0.1:$apiPort';
}

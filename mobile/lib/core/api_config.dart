import 'dart:io';

/// Default API port. Use 9000 — Windows Hyper-V often blocks 8000–8139.
const apiPort = 9000;

/// Android emulator → host machine. Physical device: use your PC LAN IP.
String get defaultApiBaseUrl {
  if (Platform.isAndroid) {
    return 'http://10.0.2.2:$apiPort';
  }
  return 'http://127.0.0.1:$apiPort';
}

const apiBaseUrlOverride = String.fromEnvironment('API_BASE_URL');

String resolveApiBaseUrl() {
  if (apiBaseUrlOverride.isNotEmpty) return apiBaseUrlOverride;
  return defaultApiBaseUrl;
}

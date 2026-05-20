import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService extends ChangeNotifier {
  AuthService();

  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';

  final _storage = const FlutterSecureStorage();
  String? _accessToken;
  String? _refreshToken;
  Map<String, dynamic>? _profile;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  Map<String, dynamic>? get profile => _profile;
  bool get isLoggedIn => _accessToken != null && _accessToken!.isNotEmpty;

  String? get userEmail {
    final user = _profile?['user'] as Map<String, dynamic>?;
    return user?['email'] as String?;
  }

  Map<String, dynamic>? get subscription =>
      _profile?['subscription'] as Map<String, dynamic>?;

  Future<void> init() async {
    _accessToken = await _storage.read(key: _accessKey);
    _refreshToken = await _storage.read(key: _refreshKey);
    notifyListeners();
  }

  Future<void> saveTokens({required String access, String? refresh}) async {
    _accessToken = access;
    await _storage.write(key: _accessKey, value: access);
    if (refresh != null && refresh.isNotEmpty) {
      _refreshToken = refresh;
      await _storage.write(key: _refreshKey, value: refresh);
    }
    notifyListeners();
  }

  Future<void> setProfile(Map<String, dynamic> profile) async {
    _profile = profile;
    notifyListeners();
  }

  Future<void> logout() async {
    _accessToken = null;
    _refreshToken = null;
    _profile = null;
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    notifyListeners();
  }
}

import 'package:dio/dio.dart';

import 'auth_service.dart';

class ApiClient {
  ApiClient({required String baseUrl, required AuthService auth})
      : _auth = auth,
        _dio = Dio(
          BaseOptions(
            baseUrl: baseUrl,
            connectTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(minutes: 3),
            headers: {'Accept': 'application/json'},
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_isPublicAuthPath(options.path)) {
            options.headers.remove('Authorization');
          } else {
            final token = _auth.accessToken;
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (_shouldAttemptRefresh(error)) {
            try {
              await _refreshAccessToken();
              final response = await _retry(error.requestOptions);
              return handler.resolve(response);
            } catch (_) {
              await _auth.logout();
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  final Dio _dio;
  final AuthService _auth;
  String get baseUrl => _dio.options.baseUrl;
  bool _refreshInFlight = false;
  Future<void>? _refreshFuture;

  static bool _isPublicAuthPath(String path) {
    return path.contains('/api/auth/login') ||
        path.contains('/api/auth/register') ||
        path.contains('/api/auth/refresh');
  }

  bool _shouldAttemptRefresh(DioException error) {
    if (error.response?.statusCode != 401) return false;
    if (_isPublicAuthPath(error.requestOptions.path)) return false;
    if (error.requestOptions.extra['retried'] == true) return false;
    final refresh = _auth.refreshToken;
    return refresh != null && refresh.isNotEmpty;
  }

  Future<void> _refreshAccessToken() async {
    if (_refreshInFlight && _refreshFuture != null) {
      return _refreshFuture;
    }
    _refreshInFlight = true;
    _refreshFuture = _doRefresh();
    try {
      await _refreshFuture;
    } finally {
      _refreshInFlight = false;
      _refreshFuture = null;
    }
  }

  Future<void> _doRefresh() async {
    final refresh = _auth.refreshToken;
    if (refresh == null || refresh.isEmpty) {
      throw Exception('No refresh token');
    }
    final r = await _dio.post(
      '/api/auth/refresh/',
      data: {'refresh': refresh},
      options: Options(headers: {}),
    );
    final data = Map<String, dynamic>.from(r.data as Map);
    await _auth.saveTokens(access: data['access'] as String);
  }

  Future<Response<dynamic>> _retry(RequestOptions options) {
    final headers = Map<String, dynamic>.from(options.headers);
    final token = _auth.accessToken;
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return _dio.request(
      options.path,
      data: options.data,
      queryParameters: options.queryParameters,
      options: Options(
        method: options.method,
        headers: headers,
        extra: {...options.extra, 'retried': true},
        contentType: options.contentType,
        responseType: options.responseType,
      ),
    );
  }

  String _messageFromDio(DioException e) {
    final path = e.requestOptions.path;
    final code = e.response?.statusCode;
    final data = e.response?.data;

    if (path.contains('/api/auth/login')) {
      if (code == 401) return 'Incorrect email or password.';
      if (code == 400 && data is Map) {
        final email = data['email'];
        if (email is List && email.isNotEmpty) return email.first.toString();
      }
    }

    if (code == 503) {
      if (data is Map && data['detail'] is String) return data['detail'] as String;
      return 'AI engine is not ready on the server.';
    }
    if (code == 401) return 'Session expired. Please sign in again.';
    if (code == 403) return 'Your subscription does not allow this action.';

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return 'Server timed out. Check that Django is running and the phone is on the same Wi‑Fi as your PC.';
    }
    if (e.type == DioExceptionType.connectionError) {
      return 'Cannot reach the server at $baseUrl. Use your PC Wi‑Fi IP (not 127.0.0.1), same Wi‑Fi as the phone, and run: python manage.py runserver 0.0.0.0:9000';
    }
    if (code == 400 && data is String && data.contains('DisallowedHost')) {
      return 'Server rejected this device. Add your PC IP to DJANGO_ALLOWED_HOSTS in .env and restart Django.';
    }

    if (data is Map) {
      final detail = data['detail'];
      if (detail is String) return detail;
      if (detail is List && detail.isNotEmpty) return detail.first.toString();
      for (final entry in data.entries) {
        if (entry.value is List && (entry.value as List).isNotEmpty) {
          return '${entry.key}: ${(entry.value as List).first}';
        }
      }
    }
    return e.message ?? 'Request failed';
  }

  /// Call on app start when access token may be expired but refresh token is valid.
  Future<bool> restoreSession() async {
    final fast = Options(
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
      sendTimeout: const Duration(seconds: 5),
    );

    if (!_auth.isLoggedIn && (_auth.refreshToken == null || _auth.refreshToken!.isEmpty)) {
      return false;
    }
    if (_auth.isLoggedIn) {
      try {
        await _dio.get('/api/auth/me/', options: fast);
        return true;
      } on DioException catch (e) {
        if (e.response?.statusCode != 401) rethrow;
      }
    }
    if (_auth.refreshToken == null || _auth.refreshToken!.isEmpty) {
      await _auth.logout();
      return false;
    }
    try {
      await _refreshAccessToken();
      await _dio.get('/api/auth/me/', options: fast);
      return true;
    } catch (_) {
      await _auth.logout();
      return false;
    }
  }

  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
  }) async {
    try {
      final r = await _dio.post(
        '/api/auth/register/',
        data: {'email': email.trim().toLowerCase(), 'password': password},
      );
      final data = Map<String, dynamic>.from(r.data as Map);
      final tokens = Map<String, dynamic>.from(data['tokens'] as Map);
      await _auth.saveTokens(
        access: tokens['access'] as String,
        refresh: tokens['refresh'] as String,
      );
      return data;
    } on DioException catch (e) {
      throw Exception(_messageFromDio(e));
    }
  }

  Future<void> login({required String email, required String password}) async {
    try {
      final r = await _dio.post(
        '/api/auth/login/',
        data: {'email': email.trim().toLowerCase(), 'password': password},
      );
      final data = Map<String, dynamic>.from(r.data as Map);
      await _auth.saveTokens(
        access: data['access'] as String,
        refresh: data['refresh'] as String,
      );
    } on DioException catch (e) {
      throw Exception(_messageFromDio(e));
    }
  }

  Future<Map<String, dynamic>> getProfile() async {
    try {
      final r = await _dio.get('/api/auth/me/');
      final data = Map<String, dynamic>.from(r.data as Map);
      await _auth.setProfile(data);
      return data;
    } on DioException catch (e) {
      throw Exception(_messageFromDio(e));
    }
  }

  /// Validates purchase with Django (Google Play Developer API — server-side).
  Future<void> syncGoogleSubscriptionPurchase({required String purchaseToken}) async {
    try {
      await _dio.post(
        '/api/subscriptions/google/',
        data: {'purchase_token': purchaseToken},
      );
      await getProfile();
    } on DioException catch (e) {
      throw Exception(_messageFromDio(e));
    }
  }

  Future<Map<String, dynamic>> health() async {
    final r = await _dio.get('/api/health/');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<List<String>> getBrands() async {
    final r = await _dio.get('/api/devices/brands/');
    final list = (r.data['brands'] as List).cast<String>();
    return list;
  }

  Future<List<Map<String, dynamic>>> getModels(String brand) async {
    final r = await _dio.get(
      '/api/devices/models/',
      queryParameters: {'brand': brand},
    );
    return (r.data['models'] as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> getScanModes() async {
    final r = await _dio.get('/api/scans/modes/');
    return (r.data as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> listScans() async {
    final r = await _dio.get('/api/scans/');
    return (r.data as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> createScan({
    required String brand,
    required String phoneModel,
    required String mode,
  }) async {
    final r = await _dio.post(
      '/api/scans/',
      data: {'brand': brand, 'phone_model': phoneModel, 'mode': mode},
    );
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<Map<String, dynamic>> getScan(String id) async {
    final r = await _dio.get('/api/scans/$id/');
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<void> uploadPhoto({
    required String scanId,
    required String stepKey,
    required String filePath,
  }) async {
    final form = FormData.fromMap({
      'step_key': stepKey,
      'image': await MultipartFile.fromFile(filePath, filename: '$stepKey.jpg'),
    });
    try {
      await _dio.post('/api/scans/$scanId/photos/', data: form);
    } on DioException catch (e) {
      throw Exception(_messageFromDio(e));
    }
  }

  Future<Map<String, dynamic>> validateFrame({
    required String scanId,
    required String stepKey,
    required String filePath,
  }) async {
    final form = FormData.fromMap({
      'step_key': stepKey,
      'image': await MultipartFile.fromFile(filePath, filename: 'frame.jpg'),
    });
    try {
      final r = await _dio.post(
        '/api/scans/$scanId/validate-frame/',
        data: form,
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );
      return Map<String, dynamic>.from(r.data as Map);
    } on DioException catch (e) {
      throw Exception(_messageFromDio(e));
    }
  }

  Future<Map<String, dynamic>> analyzeScan(String scanId) async {
    try {
      final r = await _dio.post('/api/scans/$scanId/analyze/');
      return Map<String, dynamic>.from(r.data as Map);
    } on DioException catch (e) {
      throw Exception(_messageFromDio(e));
    }
  }

  Future<void> deleteAccount({required String password}) async {
    try {
      await _dio.delete('/api/auth/me/delete/', data: {'password': password});
      await _auth.logout();
    } on DioException catch (e) {
      throw Exception(_messageFromDio(e));
    }
  }
}

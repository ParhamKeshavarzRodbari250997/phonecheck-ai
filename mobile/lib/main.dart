import 'package:flutter/material.dart';

import 'core/api_config.dart';
import 'core/theme.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PhoneCheckApp());
}

class PhoneCheckApp extends StatefulWidget {
  const PhoneCheckApp({super.key});

  @override
  State<PhoneCheckApp> createState() => _PhoneCheckAppState();
}

class _PhoneCheckAppState extends State<PhoneCheckApp> {
  final _navKey = GlobalKey<NavigatorState>();
  late final AuthService _auth;
  ApiClient? _api;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _auth = AuthService();
    _auth.addListener(_onAuthChanged);
    _bootstrap();
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (!_auth.isLoggedIn && _ready) {
      _navKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => LoginScreen(api: _api!, auth: _auth, onLoggedIn: _onLoggedIn),
        ),
        (_) => false,
      );
    }
    setState(() {});
  }

  Future<void> _bootstrap() async {
    await _auth.init();
    final baseUrl = await resolveApiBaseUrl();
    final api = ApiClient(baseUrl: baseUrl, auth: _auth);
    try {
      await api.restoreSession();
    } catch (_) {
      await _auth.logout();
    }
    if (!mounted) return;
    setState(() {
      _api = api;
      _ready = true;
    });
  }

  void _onLoggedIn() {
    if (!_auth.isLoggedIn || _api == null) return;
    _navKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => MainShell(api: _api!, auth: _auth)),
      (_) => false,
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PhoneCheck AI',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      navigatorKey: _navKey,
      home: !_ready || _api == null
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
            )
          : _auth.isLoggedIn
              ? MainShell(api: _api!, auth: _auth)
              : LoginScreen(api: _api!, auth: _auth, onLoggedIn: _onLoggedIn),
    );
  }
}

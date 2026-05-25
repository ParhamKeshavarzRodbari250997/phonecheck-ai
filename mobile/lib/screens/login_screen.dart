import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../widgets/app_background.dart';
import '../widgets/legal_footer.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.api, required this.auth, required this.onLoggedIn});

  final ApiClient api;
  final AuthService auth;
  final VoidCallback onLoggedIn;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.api.login(email: _email.text, password: _password.text);
      await widget.api.getProfile();
      if (!mounted) return;
      widget.onLoggedIn();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final pad = AppSpacing.pageH(w);
    final maxW = AppSpacing.contentWidth(w);

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: pad, vertical: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxW),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('PhoneCheck', style: outfit(36, FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(
                        'Sign in to save scans and view your history',
                        style: dmSans(15, FontWeight.w400),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Server: ${widget.api.baseUrl}',
                        style: dmSans(11, FontWeight.w500, color: AppColors.muted),
                      ),
                      const SizedBox(height: 32),
                      GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SectionLabel('Email'),
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              autocorrect: false,
                              decoration: _inputDecoration('you@email.com'),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return 'Enter your email';
                                if (!v.contains('@')) return 'Enter a valid email';
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            const SectionLabel('Password'),
                            TextFormField(
                              controller: _password,
                              obscureText: _obscure,
                              decoration: _inputDecoration('••••••••').copyWith(
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                    color: AppColors.muted,
                                  ),
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                ),
                              ),
                              validator: (v) =>
                                  v == null || v.length < 8 ? 'At least 8 characters' : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      GradientButton(
                        label: 'Sign in',
                        icon: Icons.login_rounded,
                        loading: _busy,
                        onPressed: _busy ? null : _submit,
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => SignupScreen(
                                      api: widget.api,
                                      auth: widget.auth,
                                      onSignedUp: widget.onLoggedIn,
                                    ),
                                  ),
                                ),
                        child: Text(
                          'Create an account',
                          style: outfit(15, FontWeight.w600, color: AppColors.accent),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const LegalFooter(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: dmSans(14, FontWeight.w400, color: AppColors.muted),
      filled: true,
      fillColor: AppColors.bgMid,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }
}

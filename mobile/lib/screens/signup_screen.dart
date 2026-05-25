import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../widgets/app_background.dart';
import '../widgets/legal_footer.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, required this.api, required this.auth, required this.onSignedUp});

  final ApiClient api;
  final AuthService auth;
  final VoidCallback onSignedUp;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.api.register(email: _email.text, password: _password.text);
      if (!mounted) return;
      widget.onSignedUp();
      // Profile loads in background; do not block navigation after tokens are saved.
      widget.api.getProfile().ignore();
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
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        title: const Text('Create account'),
      ),
      extendBodyBehindAppBar: true,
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
                      Text(
                        'Get unlimited scans',
                        style: dmSans(15, FontWeight.w500, color: AppColors.muted),
                      ),
                      const SizedBox(height: 24),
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
                              decoration: _inputDecoration('At least 8 characters'),
                              validator: (v) =>
                                  v == null || v.length < 8 ? 'At least 8 characters' : null,
                            ),
                            const SizedBox(height: 16),
                            const SectionLabel('Confirm password'),
                            TextFormField(
                              controller: _confirm,
                              obscureText: _obscure,
                              decoration: _inputDecoration('Repeat password'),
                              validator: (v) {
                                if (v != _password.text) return 'Passwords do not match';
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      GradientButton(
                        label: 'Create account',
                        icon: Icons.person_add_rounded,
                        loading: _busy,
                        onPressed: _busy ? null : _submit,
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

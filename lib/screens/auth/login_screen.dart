import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/common_widgets.dart';
import 'register_screen.dart';

/// Man hinh dang nhap bang email / mat khau.
///
/// Dang nhap thanh cong -> AuthGate tu chuyen sang man hinh chinh,
/// nen man hinh nay khong can tu dieu huong.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _remember = true;

  @override
  void initState() {
    super.initState();
    // Dien san email da ghi nho (SharedPreferences).
    final saved = context.read<SettingsProvider>().rememberedEmail;
    if (saved != null) _emailCtrl.text = saved;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final settings = context.read<SettingsProvider>();
    final ok = await auth.signIn(_emailCtrl.text.trim(), _passwordCtrl.text);
    await settings.setRememberedEmail(_remember ? _emailCtrl.text.trim() : null);
    if (!mounted) return;
    if (!ok) showSnack(context, auth.error ?? 'Đăng nhập thất bại', error: true);
  }

  Future<void> _forgotPassword() async {
    final error = Validators.email(_emailCtrl.text);
    if (error != null) {
      showSnack(context, 'Nhập email hợp lệ ở ô Email trước', error: true);
      return;
    }
    final auth = context.read<AuthProvider>();
    final ok = await auth.sendPasswordReset(_emailCtrl.text);
    if (!mounted) return;
    showSnack(
      context,
      ok ? 'Đã gửi email đặt lại mật khẩu' : (auth.error ?? 'Không gửi được email'),
      error: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.select<AuthProvider, bool>((a) => a.isBusy);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(Icons.apartment_rounded, size: 72, color: scheme.primary),
                    const SizedBox(height: 8),
                    Text(
                      'SmartTro',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: scheme.primary,
                          ),
                    ),
                    const Text('Quản lý nhà trọ thông minh', textAlign: TextAlign.center),
                    const SizedBox(height: 32),
                    TextFormField(
                      key: const Key('loginEmail'),
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: Validators.email,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('loginPassword'),
                      controller: _passwordCtrl,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Mật khẩu',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: Validators.password,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Checkbox(
                          value: _remember,
                          onChanged: (v) => setState(() => _remember = v ?? false),
                        ),
                        const Expanded(child: Text('Ghi nhớ email')),
                        TextButton(
                          onPressed: busy ? null : _forgotPassword,
                          child: const Text('Quên mật khẩu?'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LoadingButton(
                      key: const Key('loginButton'),
                      label: 'Đăng nhập',
                      icon: Icons.login,
                      loading: busy,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text('Chưa có tài khoản?'),
                        TextButton(
                          onPressed: () async {
                            final email = await Navigator.of(context).push<String>(
                              MaterialPageRoute(builder: (_) => const RegisterScreen()),
                            );
                            if (email != null && email.isNotEmpty) {
                              _emailCtrl.text = email;
                              _passwordCtrl.clear();
                            }
                          },
                          child: const Text('Đăng ký ngay'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

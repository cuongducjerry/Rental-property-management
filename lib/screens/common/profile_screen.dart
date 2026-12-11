import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';
import '../landlord/landlord_settings_screen.dart';
import 'notifications_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editProfile(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final user = auth.user!;
    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phone);
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sửa thông tin'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Họ và tên'),
                validator: (v) => Validators.required(v, field: 'Họ tên'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Số điện thoại'),
                validator: Validators.phone,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final ok = await auth.updateProfile({
        'name': nameCtrl.text.trim(),
        'phone': Validators.normalizePhone(phoneCtrl.text),
      });
      if (context.mounted) {
        showSnack(context, ok ? 'Đã cập nhật thông tin' : (auth.error ?? 'Lỗi'), error: !ok);
      }
    }
    nameCtrl.dispose();
    phoneCtrl.dispose();
  }

  Future<void> _changePassword(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đổi mật khẩu'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: currentCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Mật khẩu hiện tại'),
                validator: (v) => Validators.required(v, field: 'Mật khẩu hiện tại'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: newCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Mật khẩu mới'),
                validator: Validators.password,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Xác nhận mật khẩu mới'),
                validator: (v) => Validators.confirmPassword(v, newCtrl.text),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Cập nhật'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final ok = await auth.changePassword(
        currentPassword: currentCtrl.text,
        newPassword: newCtrl.text,
      );
      if (context.mounted) {
        showSnack(
          context,
          ok ? 'Đã đổi mật khẩu thành công' : (auth.error ?? 'Không đổi được mật khẩu'),
          error: !ok,
        );
      }
    }
    currentCtrl.dispose();
    newCtrl.dispose();
    confirmCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final settings = context.watch<SettingsProvider>();
    if (user == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final initials = user.name.trim().isEmpty
        ? '?'
        : user.name.trim().split(RegExp(r'\s+')).last.characters.first.toUpperCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản'), actions: const [NotificationBell()]),
      body: ResponsiveCenter(
        maxWidth: 720,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [scheme.primary, scheme.secondary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        initials,
                        style: const TextStyle(
                          fontSize: 30,
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      user.name,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        StatusChip(label: UserRole.label(user.role), color: scheme.primary),
                        StatusChip(
                          label: auth.isEmailVerified ? 'Email đã xác minh' : 'Chưa xác minh email',
                          color: auth.isEmailVerified
                              ? const Color(0xFF15803D)
                              : const Color(0xFFD97706),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SectionTitle('Thông tin & Bảo mật'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const AppSvgIcon(AppIcon.profile),
                    title: const Text('Email'),
                    subtitle: Text(user.email),
                    trailing: auth.isEmailVerified
                        ? const AppSvgIcon(AppIcon.shield, color: Color(0xFF15803D))
                        : TextButton(
                            onPressed: () async {
                              final ok = await auth.sendEmailVerification();
                              if (context.mounted) {
                                showSnack(
                                  context,
                                  ok
                                      ? 'Đã gửi email xác minh. Kiểm tra hộp thư và bấm lại để làm mới.'
                                      : (auth.error ?? 'Lỗi gửi email'),
                                  error: !ok,
                                );
                              }
                            },
                            child: const Text('Xác minh'),
                          ),
                    onTap: auth.isEmailVerified ? null : () => auth.checkEmailVerified(),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: const Text('Số điện thoại'),
                    subtitle: Text(user.phone),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const AppSvgIcon(AppIcon.edit),
                    title: const Text('Sửa thông tin cá nhân'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _editProfile(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const AppSvgIcon(AppIcon.lock),
                    title: const Text('Đổi mật khẩu'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _changePassword(context),
                  ),
                ],
              ),
            ),
            const SectionTitle('Cài đặt'),
            Card(
              child: Column(
                children: [
                  if (user.isLandlord) ...[
                    ListTile(
                      leading: const AppSvgIcon(AppIcon.home),
                      title: const Text('Nhà trọ, bảng giá & VietQR'),
                      subtitle: Text(
                        user.houseName.isNotEmpty ? user.houseName : 'Cài đặt giá điện nước & ngân hàng',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LandlordSettingsScreen()),
                      ),
                    ),
                    const Divider(height: 1),
                  ],
                  SwitchListTile(
                    secondary: const AppSvgIcon(AppIcon.moon),
                    title: const Text('Giao diện tối'),
                    value: settings.darkMode,
                    onChanged: settings.setDarkMode,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () async {
                final ok = await confirmDialog(
                  context,
                  title: 'Đăng xuất',
                  message: 'Bạn có chắc muốn đăng xuất khỏi tài khoản?',
                  confirmText: 'Đăng xuất',
                  destructive: true,
                );
                if (ok && context.mounted) {
                  await context.read<AuthProvider>().signOut();
                }
              },
              icon: AppSvgIcon(AppIcon.logout, color: scheme.error),
              label: Text('Đăng xuất', style: TextStyle(color: scheme.error)),
            ),
          ],
        ),
      ),
    );
  }
}

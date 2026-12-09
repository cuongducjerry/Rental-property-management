import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/common_widgets.dart';
import '../landlord/landlord_settings_screen.dart';
import 'notifications_screen.dart';

/// Tai khoan: thong tin ca nhan, cai dat, dang xuat.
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
        'phone': phoneCtrl.text.trim(),
      });
      if (context.mounted) {
        showSnack(context, ok ? 'Đã cập nhật thông tin' : (auth.error ?? 'Lỗi'), error: !ok);
      }
    }
    nameCtrl.dispose();
    phoneCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final settings = context.watch<SettingsProvider>();
    if (user == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final initials = user.name.trim().isEmpty
        ? '?'
        : user.name.trim().split(RegExp(r'\s+')).last.characters.first.toUpperCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản'), actions: const [NotificationBell()]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: CircleAvatar(
              radius: 40,
              backgroundColor: scheme.primaryContainer,
              child: Text(
                initials,
                style: TextStyle(fontSize: 32, color: scheme.onPrimaryContainer),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(user.name,
              textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Center(
            child: StatusChip(label: UserRole.label(user.role), color: scheme.primary),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.email_outlined),
                  title: const Text('Email'),
                  subtitle: Text(user.email),
                ),
                ListTile(
                  leading: const Icon(Icons.phone_outlined),
                  title: const Text('Số điện thoại'),
                  subtitle: Text(user.phone),
                ),
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Sửa thông tin cá nhân'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _editProfile(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                if (user.isLandlord)
                  ListTile(
                    leading: const Icon(Icons.tune),
                    title: const Text('Nhà trọ & bảng giá'),
                    subtitle: const Text('Giá điện, nước, dịch vụ, vị trí, tài khoản nhận tiền'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LandlordSettingsScreen()),
                    ),
                  ),
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Giao diện tối'),
                  value: settings.darkMode,
                  onChanged: settings.setDarkMode,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: scheme.error,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: () async {
              final auth = context.read<AuthProvider>();
              final ok = await confirmDialog(
                context,
                title: 'Đăng xuất',
                message: 'Bạn có chắc muốn đăng xuất?',
                confirmText: 'Đăng xuất',
                destructive: true,
              );
              if (ok) await auth.signOut();
            },
            icon: const Icon(Icons.logout),
            label: const Text('Đăng xuất'),
          ),
          const SizedBox(height: 12),
          const Center(child: Text('SmartTro v1.0.0 • PRM393', style: TextStyle(fontSize: 12))),
        ],
      ),
    );
  }
}

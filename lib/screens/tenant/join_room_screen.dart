import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/room_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';

class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({super.key});

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  bool _joining = false;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _joining = true);
    final error = await context.read<RoomProvider>().joinRoom(_codeCtrl.text);
    if (!mounted) return;
    setState(() => _joining = false);
    showSnack(context, error ?? 'Vào phòng thành công!', error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    final name = context.select<AuthProvider, String>((a) => a.user?.name ?? '');
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vào phòng trọ'),
        actions: [
          IconButton(
            tooltip: 'Đăng xuất',
            icon: const AppSvgIcon(AppIcon.logout),
            onPressed: () => context.read<AuthProvider>().signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: AppSvgIcon(AppIcon.key, size: 44, color: scheme.primary),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Xin chào $name!',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Bạn chưa được gắn với phòng nào.\n'
                          'Hãy nhập mã phòng (6 ký tự) mà chủ trọ gửi cho bạn.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _codeCtrl,
                          textAlign: TextAlign.center,
                          maxLength: 6,
                          textCapitalization: TextCapitalization.characters,
                          style: const TextStyle(
                            fontSize: 28,
                            letterSpacing: 8,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: const InputDecoration(hintText: 'ABC123', counterText: ''),
                          validator: Validators.inviteCode,
                          onFieldSubmitted: (_) => _join(),
                        ),
                        const SizedBox(height: 16),
                        LoadingButton(
                          label: 'Vào phòng',
                          icon: AppIcon.room,
                          loading: _joining,
                          onPressed: _join,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

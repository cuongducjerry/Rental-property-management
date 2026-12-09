import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/room_provider.dart';
import '../../widgets/common_widgets.dart';

/// Nguoi thue chua co phong: nhap ma moi 6 ky tu do chu tro cung cap.
///
/// Vao phong thanh cong -> ho so duoc cap nhat roomId -> AuthGate
/// tu dong chuyen sang TenantShell.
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
    showSnack(context, error ?? 'Vào phòng thành công! 🎉', error: error != null);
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
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthProvider>().signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  Icon(Icons.vpn_key_outlined, size: 72, color: scheme.primary),
                  const SizedBox(height: 16),
                  Text('Xin chào $name!', style: Theme.of(context).textTheme.titleLarge),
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
                    style: const TextStyle(fontSize: 28, letterSpacing: 8, fontWeight: FontWeight.bold),
                    decoration: const InputDecoration(hintText: 'ABC123', counterText: ''),
                    validator: Validators.inviteCode,
                    onFieldSubmitted: (_) => _join(),
                  ),
                  const SizedBox(height: 16),
                  LoadingButton(
                    label: 'Vào phòng',
                    icon: Icons.meeting_room,
                    loading: _joining,
                    onPressed: _join,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../models/contract.dart';
import '../../models/room.dart';
import '../../providers/contract_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';

class ResidentsScreen extends StatelessWidget {
  final Room room;

  const ResidentsScreen({super.key, required this.room});

  Future<void> _showAddDialog(BuildContext context) async {
    final provider = context.read<ContractProvider>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final cccdCtrl = TextEditingController();
    final relCtrl = TextEditingController(text: 'Thành viên');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thêm người ở cùng'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Họ và tên'),
                  validator: (v) => Validators.required(v, field: 'Họ tên'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Số điện thoại'),
                  validator: Validators.phone,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: cccdCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 12,
                  decoration: const InputDecoration(labelText: 'Số CCCD (12 số)', counterText: ''),
                  validator: Validators.cccd,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: relCtrl,
                  decoration: const InputDecoration(labelText: 'Quan hệ (VD: Bạn, Vợ/chồng)'),
                  validator: (v) => Validators.required(v, field: 'Quan hệ'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Thêm'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final err = await provider.addResident(
        room: room,
        fullName: nameCtrl.text,
        phone: Validators.normalizePhone(phoneCtrl.text),
        cccd: cccdCtrl.text,
        relationship: relCtrl.text,
      );
      if (context.mounted) {
        showSnack(context, err ?? 'Đã thêm thành viên vào phòng', error: err != null);
      }
    }

    nameCtrl.dispose();
    phoneCtrl.dispose();
    cccdCtrl.dispose();
    relCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ContractProvider>();
    final list = provider.residentsForRoom(room.id);
    final atLimit = list.length >= room.maxPeople;

    return Scaffold(
      appBar: AppBar(title: Text('Cư dân phòng ${room.name}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: atLimit
            ? () => showSnack(
                  context,
                  'Phòng đã đạt tối đa ${room.maxPeople} người.',
                  error: true,
                )
            : () => _showAddDialog(context),
        icon: const AppSvgIcon(AppIcon.plus, color: Colors.white, size: 18),
        label: const Text('Thêm thành viên'),
      ),
      body: ResponsiveCenter(
        maxWidth: 720,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Card(
                child: ListTile(
                  leading: const AppSvgIcon(AppIcon.residents),
                  title: Text('Số lượng: ${list.length}/${room.maxPeople} người'),
                  subtitle: Text(
                    atLimit
                        ? 'Đã đạt giới hạn tối đa của phòng'
                        : 'Còn nhận thêm tối đa ${room.maxPeople - list.length} người',
                  ),
                ),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? const EmptyView(
                      icon: AppIcon.residents,
                      message: 'Chưa khai báo thành viên ở cùng.\nBấm "Thêm thành viên" để lưu thông tin CCCD.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                      itemCount: list.length,
                      itemBuilder: (context, index) {
                        final RoomResident r = list[index];
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              child: Text(
                                r.fullName.isEmpty ? '?' : r.fullName.characters.first.toUpperCase(),
                              ),
                            ),
                            title: Text(
                              '${r.fullName} (${r.relationship})',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text('SĐT: ${r.phone}\nCCCD: ${r.cccd}'),
                            isThreeLine: true,
                            trailing: IconButton(
                              tooltip: 'Xóa',
                              icon: AppSvgIcon(
                                AppIcon.trash,
                                size: 18,
                                color: Theme.of(context).colorScheme.error,
                              ),
                              onPressed: () async {
                                final ok = await confirmDialog(
                                  context,
                                  title: 'Xóa thành viên?',
                                  message: 'Xóa ${r.fullName} khỏi danh sách phòng ${room.name}?',
                                  confirmText: 'Xóa',
                                  destructive: true,
                                );
                                if (ok && context.mounted) {
                                  await provider.deleteResident(r.id);
                                }
                              },
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

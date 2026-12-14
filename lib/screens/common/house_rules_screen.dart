import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../models/house_rule.dart';
import '../../providers/auth_provider.dart';
import '../../providers/house_rule_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';

/// Sổ quy định nhà trọ: chủ trọ thêm/sửa/xóa, người thuê xem danh sách đang áp dụng.
class HouseRulesScreen extends StatelessWidget {
  const HouseRulesScreen({super.key});

  static const _templates = [
    ('Giờ giấc & An ninh', 'Khóa cổng sau 23:00. Tự bảo quản tài sản cá nhân và khóa xe cẩn thận.'),
    ('Thanh toán đúng hạn', 'Đóng tiền phòng và điện nước từ ngày 01 đến ngày 05 hàng tháng.'),
    ('Phòng cháy chữa cháy', 'Không đun nấu bằng bếp gas mini kém an toàn, không sạc xe điện qua đêm không giám sát.'),
    ('Vệ sinh & Tiếng ồn', 'Giữ vệ sinh hành lang chung, bỏ rác đúng nơi quy định, hạn chế ồn sau 22:00.'),
  ];

  Future<void> _openEditor(BuildContext context, {HouseRule? editing}) async {
    final formKey = GlobalKey<FormState>();
    final title = TextEditingController(text: editing?.title ?? '');
    final content = TextEditingController(text: editing?.content ?? '');
    final orderCtrl = TextEditingController(
      text: '${editing?.order ?? (context.read<HouseRuleProvider>().rules.length + 1)}',
    );
    var isActive = editing?.isActive ?? true;
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    editing == null ? 'Thêm quy định mới' : 'Chỉnh sửa quy định',
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  if (editing == null) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final tpl in _templates)
                          ActionChip(
                            label: Text(tpl.$1),
                            onPressed: () {
                              title.text = tpl.$1;
                              content.text = tpl.$2;
                            },
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: title,
                    decoration: const InputDecoration(labelText: 'Tiêu đề điều khoản *'),
                    validator: (v) => Validators.required(v, field: 'Tiêu đề'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: content,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Nội dung chi tiết *'),
                    validator: (v) => Validators.required(v, field: 'Nội dung'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      SizedBox(
                        width: 110,
                        child: TextFormField(
                          controller: orderCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Thứ tự'),
                          validator: (v) => Validators.positiveInt(v, field: 'Thứ tự'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Đang áp dụng'),
                          value: isActive,
                          onChanged: (v) => setModalState(() => isActive = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  LoadingButton(
                    label: 'Lưu quy định',
                    icon: AppIcon.check,
                    loading: saving,
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      setModalState(() => saving = true);
                      final uid = ctx.read<AuthProvider>().user!.uid;
                      final rule = HouseRule(
                        id: editing?.id ?? '',
                        landlordId: uid,
                        title: title.text.trim(),
                        content: content.text.trim(),
                        order: int.parse(orderCtrl.text.trim()),
                        isActive: isActive,
                        updatedAt: DateTime.now(),
                      );
                      final err = await ctx.read<HouseRuleProvider>().saveRule(rule);
                      if (!ctx.mounted) return;
                      setModalState(() => saving = false);
                      if (err == null) {
                        Navigator.pop(ctx);
                        showSnack(context, 'Đã lưu quy định nhà trọ.');
                      } else {
                        showSnack(ctx, err, error: true);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final isLandlord = user?.isLandlord ?? false;
    final provider = context.watch<HouseRuleProvider>();
    final items = isLandlord ? provider.rules : provider.activeRules;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Sổ quy định nhà trọ')),
      floatingActionButton: isLandlord
          ? FloatingActionButton.extended(
              onPressed: () => _openEditor(context),
              icon: const Icon(Icons.add),
              label: const Text('Thêm quy định'),
            )
          : null,
      body: ResponsiveCenter(
        maxWidth: 860,
        child: items.isEmpty
            ? EmptyView(
                icon: AppIcon.contract,
                message: isLandlord
                    ? 'Chưa có quy định nào.\nBấm "Thêm quy định" để thiết lập nội quy cho khu trọ.'
                    : 'Chủ trọ chưa đăng nội quy nhà trọ.',
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                itemCount: items.length,
                itemBuilder: (context, idx) {
                  final rule = items[idx];
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: scheme.primary.withValues(alpha: 0.12),
                        child: Text(
                          '${idx + 1}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              rule.title,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (isLandlord && !rule.isActive)
                            const StatusChip(label: 'Tạm ẩn', color: Colors.grey),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(rule.content),
                      ),
                      trailing: isLandlord
                          ? PopupMenuButton<String>(
                              onSelected: (v) async {
                                if (v == 'edit') {
                                  await _openEditor(context, editing: rule);
                                } else if (v == 'delete') {
                                  final ok = await confirmDialog(
                                    context,
                                    title: 'Xóa quy định',
                                    message: 'Xóa điều khoản "${rule.title}"?',
                                  );
                                  if (ok && context.mounted) {
                                    await context
                                        .read<HouseRuleProvider>()
                                        .deleteRule(rule.id);
                                  }
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                                PopupMenuItem(value: 'delete', child: Text('Xóa')),
                              ],
                            )
                          : null,
                    ),
                  );
                },
              ),
      ),
    );
  }
}

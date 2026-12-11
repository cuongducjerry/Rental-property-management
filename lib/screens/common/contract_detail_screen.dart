import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/contract.dart';
import '../../models/room.dart';
import '../../providers/auth_provider.dart';
import '../../providers/contract_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';
import '../landlord/contract_form_screen.dart';

class ContractDetailScreen extends StatelessWidget {
  final Room room;

  const ContractDetailScreen({super.key, required this.room});

  @override
  Widget build(BuildContext context) {
    final isLandlord =
        context.select<AuthProvider, bool>((a) => a.user?.isLandlord ?? false);
    final provider = context.watch<ContractProvider>();
    final active = provider.activeContractForRoom(room.id);
    final history = provider.contractsForRoom(room.id);

    return Scaffold(
      appBar: AppBar(
        title: Text('Hợp đồng phòng ${room.name}'),
        actions: [
          if (isLandlord && room.isOccupied)
            IconButton(
              tooltip: active == null ? 'Tạo hợp đồng' : 'Sửa hợp đồng',
              icon: AppSvgIcon(active == null ? AppIcon.plus : AppIcon.edit, size: 20),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ContractFormScreen(room: room, existing: active),
                ),
              ),
            ),
        ],
      ),
      body: ResponsiveCenter(
        maxWidth: 720,
        child: history.isEmpty
            ? EmptyView(
                icon: AppIcon.contract,
                message: isLandlord
                    ? 'Phòng ${room.name} chưa có hợp đồng nào.'
                    : 'Chủ trọ chưa tạo hợp đồng cho phòng này.',
                action: isLandlord && room.isOccupied
                    ? FilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ContractFormScreen(room: room),
                          ),
                        ),
                        icon: const AppSvgIcon(AppIcon.plus, color: Colors.white, size: 18),
                        label: const Text('Tạo hợp đồng'),
                      )
                    : null,
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: history.length,
                itemBuilder: (context, index) {
                  final Contract c = history[index];
                  final daysLeft = c.daysRemaining();
                  final statusText = c.isExpired()
                      ? 'Đã quá hạn (${daysLeft.abs()} ngày)'
                      : c.isExpiringSoon()
                          ? 'Sắp hết hạn (còn $daysLeft ngày)'
                          : ContractStatus.label(c.status);
                  final statusClr = c.isExpired()
                      ? Theme.of(context).colorScheme.error
                      : c.isExpiringSoon()
                          ? const Color(0xFFD97706)
                          : statusColor(c.status);

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  c.tenantName,
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                              ),
                              StatusChip(label: statusText, color: statusClr),
                            ],
                          ),
                          const Divider(),
                          InfoRow(
                            label: 'Thời hạn',
                            value: '${Formatters.date(c.startDate)} → ${Formatters.date(c.endDate)}',
                          ),
                          InfoRow(label: 'Giá thuê/tháng', value: Formatters.vnd(c.monthlyRent)),
                          InfoRow(label: 'Tiền đặt cọc', value: Formatters.vnd(c.depositAmount)),
                          InfoRow(label: 'Hạn đóng tiền', value: 'Ngày ${c.paymentDueDay} hàng tháng'),
                          if (c.terms.isNotEmpty) InfoRow(label: 'Điều khoản', value: c.terms),
                          if (isLandlord && c.isActive) ...[
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final ok = await confirmDialog(
                                  context,
                                  title: 'Kết thúc hợp đồng?',
                                  message: 'Hợp đồng sẽ được chuyển sang trạng thái đã kết thúc.',
                                  confirmText: 'Kết thúc',
                                  destructive: true,
                                );
                                if (ok && context.mounted) {
                                  final err = await context.read<ContractProvider>().endContract(c);
                                  if (context.mounted && err != null) {
                                    showSnack(context, err, error: true);
                                  }
                                }
                              },
                              icon: const AppSvgIcon(AppIcon.check, size: 18),
                              label: const Text('Kết thúc hợp đồng'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

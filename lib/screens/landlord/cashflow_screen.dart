import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../models/cashflow_entry.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cashflow_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';

/// Màn quản lý Thu – Chi theo tháng cho chủ trọ.
class CashflowScreen extends StatelessWidget {
  const CashflowScreen({super.key});

  void _shiftMonth(BuildContext context, String currentKey, int delta) {
    final current = Formatters.monthFromKey(currentKey);
    final next = DateTime(current.year, current.month + delta);
    context.read<CashflowProvider>().setSelectedMonth(Formatters.monthKey(next));
  }

  Future<void> _openAddSheet(BuildContext context, String month) async {
    final formKey = GlobalKey<FormState>();
    final title = TextEditingController();
    final amount = TextEditingController();
    final note = TextEditingController();
    var type = CashflowType.expense;
    var category = CashflowCategory.electricWater;
    final monthDate = Formatters.monthFromKey(month);
    final now = DateTime.now();
    var occurredAt = (now.year == monthDate.year && now.month == monthDate.month)
        ? now
        : monthDate;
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
                    'Ghi nhận Thu / Chi (${Formatters.monthLabel(month)})',
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: CashflowType.expense,
                        label: Text('Khoản chi'),
                        icon: Icon(Icons.arrow_upward),
                      ),
                      ButtonSegment(
                        value: CashflowType.income,
                        label: Text('Khoản thu'),
                        icon: Icon(Icons.arrow_downward),
                      ),
                    ],
                    selected: {type},
                    onSelectionChanged: (s) =>
                        setModalState(() => type = s.first),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Danh mục'),
                    items: CashflowCategory.all
                        .map((c) => DropdownMenuItem(
                              value: c,
                              child: Text(CashflowCategory.label(c)),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: title,
                    decoration: const InputDecoration(
                      labelText: 'Nội dung *',
                      hintText: 'VD: Tiền điện tổng EVN, Sửa khóa cổng...',
                    ),
                    validator: (v) => Validators.required(v, field: 'Nội dung'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: amount,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Số tiền (đ) *',
                    ),
                    validator: (v) => Validators.intRange(
                      v,
                      min: 1,
                      max: 1000000000,
                      field: 'Số tiền',
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_outlined),
                    title: const Text('Ngày phát sinh'),
                    subtitle: Text(Formatters.date(occurredAt)),
                    trailing: const Text('Chọn ngày'),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: occurredAt,
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setModalState(() => occurredAt = picked);
                      }
                    },
                  ),
                  TextFormField(
                    controller: note,
                    decoration: const InputDecoration(labelText: 'Ghi chú'),
                  ),
                  const SizedBox(height: 16),
                  LoadingButton(
                    label: 'Lưu giao dịch',
                    icon: AppIcon.check,
                    loading: saving,
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      setModalState(() => saving = true);
                      final uid = ctx.read<AuthProvider>().user!.uid;
                      final now = DateTime.now();
                      final entry = CashflowEntry(
                        id: '',
                        landlordId: uid,
                        type: type,
                        category: category,
                        title: title.text.trim(),
                        amount: int.parse(amount.text.trim()),
                        month: Formatters.monthKey(occurredAt),
                        note: note.text.trim(),
                        occurredAt: occurredAt,
                        createdAt: now,
                      );
                      final err = await ctx.read<CashflowProvider>().addEntry(entry);
                      if (!ctx.mounted) return;
                      setModalState(() => saving = false);
                      if (err == null) {
                        Navigator.pop(ctx);
                        showSnack(context, 'Đã ghi nhận giao dịch.');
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
    final cashflow = context.watch<CashflowProvider>();
    final invoices = context.watch<InvoiceProvider>();
    final month = cashflow.selectedMonth;
    final summary = cashflow.summaryFor(month, invoices.invoices);
    final entries = cashflow.entriesForMonth(month);
    final paidCount = invoices.invoices
        .where((i) => i.month == month && i.isPaid)
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Thu – Chi tháng')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddSheet(context, month),
        icon: const Icon(Icons.add),
        label: const Text('Ghi thu / chi'),
      ),
      body: ResponsiveCenter(
        maxWidth: 920,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 92),
          children: [
            Card(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'Tháng trước',
                    onPressed: () => _shiftMonth(context, month, -1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text(
                    Formatters.monthLabel(month),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  IconButton(
                    tooltip: 'Tháng sau',
                    onPressed: () => _shiftMonth(context, month, 1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    label: 'Tổng thu',
                    value: Formatters.vnd(summary.totalIncome),
                    color: const Color(0xFF15803D),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MetricCard(
                    label: 'Tổng chi',
                    value: Formatters.vnd(summary.totalExpense),
                    color: const Color(0xFFDC2626),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Card(
              child: ListTile(
                leading: Icon(
                  summary.netProfit >= 0
                      ? Icons.trending_up
                      : Icons.trending_down,
                  color: summary.netProfit >= 0
                      ? const Color(0xFF0F766E)
                      : const Color(0xFFDC2626),
                ),
                title: const Text(
                  'Lợi nhuận ròng tháng này',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: Text(
                  Formatters.vnd(summary.netProfit),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: summary.netProfit >= 0
                        ? const Color(0xFF0F766E)
                        : const Color(0xFFDC2626),
                  ),
                ),
              ),
            ),
            const SectionTitle('Nguồn thu từ hóa đơn phòng'),
            Card(
              child: ListTile(
                leading: const Icon(Icons.receipt_long_outlined,
                    color: Color(0xFF15803D)),
                title: Text('$paidCount hóa đơn phòng đã thanh toán'),
                trailing: Text(
                  '+${Formatters.vnd(summary.invoiceIncome)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF15803D),
                  ),
                ),
              ),
            ),
            SectionTitle('Thu / Chi phát sinh (${entries.length})'),
            if (entries.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: Text('Chưa có khoản thu/chi phát sinh trong tháng này.'),
                  ),
                ),
              )
            else
              for (final e in entries)
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: (e.isIncome
                              ? const Color(0xFF15803D)
                              : const Color(0xFFDC2626))
                          .withValues(alpha: 0.12),
                      child: Icon(
                        e.isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                        color: e.isIncome
                            ? const Color(0xFF15803D)
                            : const Color(0xFFDC2626),
                        size: 18,
                      ),
                    ),
                    title: Text(
                      e.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${CashflowCategory.label(e.category)} • ${Formatters.date(e.occurredAt)}'
                      '${e.note.isNotEmpty ? '\n${e.note}' : ''}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${e.isIncome ? '+' : '-'}${Formatters.vnd(e.amount)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: e.isIncome
                                ? const Color(0xFF15803D)
                                : const Color(0xFFDC2626),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Xóa',
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: () async {
                            final ok = await confirmDialog(
                              context,
                              title: 'Xóa giao dịch',
                              message: e.maintenanceId != null
                                  ? 'Giao dịch này được đồng bộ từ mục Bảo trì trọ. '
                                      'Xóa "${e.title}" khỏi sổ thu chi?'
                                  : 'Xóa "${e.title}" khỏi sổ thu chi?',
                            );
                            if (ok && context.mounted) {
                              await context.read<CashflowProvider>().deleteEntry(e.id);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

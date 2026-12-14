import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../models/app_user.dart';
import '../../models/invoice.dart';
import '../../models/issue_report.dart';
import '../../providers/auth_provider.dart';
import '../../providers/base_data_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';

class AdminProvider extends BaseDataProvider {
  AdminProvider(super.service);

  List<AppUser> _users = [];
  List<Invoice> _invoices = [];
  List<IssueReport> _issues = [];

  List<AppUser> get users => _users;
  List<Invoice> get invoices => _invoices;
  List<IssueReport> get issues => _issues;

  @override
  void subscribe(AppUser user) {
    if (!user.isAdmin) return;
    listenTo<List<AppUser>>(service.adminAllUsers(), (d) => _users = d);
    listenTo<List<Invoice>>(service.adminAllInvoices(), (d) => _invoices = d);
    listenTo<List<IssueReport>>(service.adminAllIssues(), (d) => _issues = d);
  }

  @override
  void resetData() {
    _users = [];
    _invoices = [];
    _issues = [];
  }

  Future<String?> deleteUser(String uid) => guard(() => service.adminDeleteUser(uid));

  Future<String?> broadcast({required String title, required String body}) =>
      guard(() => service.adminBroadcastNotification(title: title, body: body));
}

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) {
        final service = ctx.read<FirestoreService>();
        final auth = ctx.read<AuthProvider>();
        final provider = AdminProvider(service);
        if (auth.user != null) provider.bindUser(auth.user);
        return provider;
      },
      child: const _AdminHome(),
    );
  }
}

class _AdminHome extends StatefulWidget {
  const _AdminHome();

  @override
  State<_AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<_AdminHome> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản trị viên (Admin)'),
        actions: [
          IconButton(
            tooltip: 'Đăng xuất',
            icon: const AppSvgIcon(AppIcon.logout, size: 20),
            onPressed: () async {
              final ok = await confirmDialog(
                context,
                title: 'Đăng xuất?',
                message: 'Bạn có chắc chắn muốn đăng xuất tài khoản Admin?',
                confirmText: 'Đăng xuất',
                destructive: true,
              );
              if (ok) await auth.signOut();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.people_outline), text: 'Quản lý Users'),
            Tab(icon: Icon(Icons.receipt_long_outlined), text: 'Giao dịch'),
            Tab(icon: Icon(Icons.report_problem_outlined), text: 'Báo cáo vi phạm'),
            Tab(icon: Icon(Icons.campaign_outlined), text: 'Phát thông báo'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _UsersTab(),
          _InvoicesTab(),
          _IssuesTab(),
          _BroadcastTab(),
        ],
      ),
    );
  }
}

class _UsersTab extends StatelessWidget {
  const _UsersTab();

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final users = admin.users;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: 'Tổng số Users',
                value: '${users.length}',
                icon: AppIcon.profile,
                color: Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                title: 'Chủ trọ / Người thuê',
                value: '${users.where((u) => u.isLandlord).length} / ${users.where((u) => u.isTenant).length}',
                icon: AppIcon.room,
                color: Colors.green,
              ),
            ),
          ],
        ),
        const SectionTitle('Danh sách người dùng hệ thống'),
        if (users.isEmpty)
          const EmptyView(icon: AppIcon.profile, message: 'Chưa có người dùng nào')
        else
          ...users.map(
            (u) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: u.isAdmin
                      ? Colors.purple.shade100
                      : (u.isLandlord ? Colors.blue.shade100 : Colors.green.shade100),
                  child: Icon(
                    u.isAdmin
                        ? Icons.admin_panel_settings
                        : (u.isLandlord ? Icons.home_work : Icons.person),
                    color: u.isAdmin ? Colors.purple : (u.isLandlord ? Colors.blue : Colors.green),
                  ),
                ),
                title: Text(u.name.isNotEmpty ? u.name : u.email, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${u.email} • ${UserRole.label(u.role)} • SĐT: ${u.phone.isNotEmpty ? u.phone : 'Chưa có'}'),
                trailing: u.isAdmin
                    ? null
                    : IconButton(
                        icon: const AppSvgIcon(AppIcon.trash, size: 20),
                        color: Colors.red,
                        tooltip: 'Xóa user',
                        onPressed: () async {
                          final ok = await confirmDialog(
                            context,
                            title: 'Xóa người dùng?',
                            message: 'Hành động này sẽ xóa vĩnh viễn tài khoản ${u.email}.',
                            confirmText: 'Xóa',
                            destructive: true,
                          );
                          if (!ok || !context.mounted) return;
                          final err = await admin.deleteUser(u.uid);
                          if (!context.mounted) return;
                          showSnack(context, err ?? 'Đã xóa người dùng thành công', error: err != null);
                        },
                      ),
              ),
            ),
          ),
      ],
    );
  }
}

class _InvoicesTab extends StatelessWidget {
  const _InvoicesTab();

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final invoices = admin.invoices;
    final totalRevenue = invoices
        .where((i) => i.isPaid)
        .fold(0, (sum, i) => sum + i.total);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        StatCard(
          title: 'Tổng doanh thu toàn hệ thống',
          value: Formatters.vnd(totalRevenue),
          icon: AppIcon.invoice,
          color: Colors.orange,
        ),
        const SectionTitle('Toàn bộ hóa đơn hệ thống'),
        if (invoices.isEmpty)
          const EmptyView(icon: AppIcon.invoice, message: 'Chưa có hóa đơn nào')
        else
          ...invoices.map(
            (inv) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('Phòng ${inv.roomName} - Kỳ ${Formatters.monthLabel(inv.month)}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Người thuê: ${inv.tenantName} • Tổng: ${Formatters.vnd(inv.total)}'),
                trailing: StatusChip(
                  label: InvoiceStatus.label(inv.status),
                  color: statusColor(inv.status),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _IssuesTab extends StatelessWidget {
  const _IssuesTab();

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final issues = admin.issues;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        StatCard(
          title: 'Tổng số báo cáo sự cố / vi phạm',
          value: '${issues.length}',
          icon: AppIcon.issue,
          color: Colors.red,
        ),
        const SectionTitle('Danh sách báo cáo toàn hệ thống'),
        if (issues.isEmpty)
          const EmptyView(icon: AppIcon.issue, message: 'Chưa có báo cáo nào')
        else
          ...issues.map(
            (iss) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('[${IssuePriority.label(iss.priority)}] ${iss.title}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Phòng ${iss.roomName} • Người báo: ${iss.tenantName} • Ngày: ${Formatters.date(iss.createdAt)}'),
                trailing: StatusChip(
                  label: IssueStatus.label(iss.status),
                  color: statusColor(iss.status),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _BroadcastTab extends StatefulWidget {
  const _BroadcastTab();

  @override
  State<_BroadcastTab> createState() => _BroadcastTabState();
}

class _BroadcastTabState extends State<_BroadcastTab> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final admin = context.read<AdminProvider>();
    final err = await admin.broadcast(
      title: _titleCtrl.text.trim(),
      body: _bodyCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (err == null) {
      _titleCtrl.clear();
      _bodyCtrl.clear();
      showSnack(context, 'Đã phát thông báo thành công đến tất cả người dùng hệ thống!');
    } else {
      showSnack(context, err, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveCenter(
      maxWidth: 600,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const SectionTitle('Phát thông báo toàn hệ thống (Broadcast)'),
              const Text(
                'Thông báo này sẽ được gửi đến hộp thư thông báo của tất cả Chủ trọ và Người thuê trong ứng dụng.',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tiêu đề thông báo',
                  prefixIcon: Icon(Icons.title),
                ),
                validator: (v) => Validators.required(v, field: 'Tiêu đề'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _bodyCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Nội dung thông báo',
                  alignLabelWithHint: true,
                ),
                validator: (v) => Validators.required(v, field: 'Nội dung'),
              ),
              const SizedBox(height: 24),
              LoadingButton(
                label: 'Gửi thông báo toàn hệ thống',
                icon: AppIcon.bell,
                loading: _busy,
                onPressed: _send,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

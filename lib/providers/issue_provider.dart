import '../core/constants.dart';
import '../models/app_user.dart';
import '../models/issue_report.dart';
import '../models/room.dart';
import 'base_data_provider.dart';

class IssueProvider extends BaseDataProvider {
  IssueProvider(super.service);

  List<IssueReport> _issues = [];
  String? _statusFilter;

  List<IssueReport> get issues => _issues;
  String? get statusFilter => _statusFilter;

  List<IssueReport> get filteredIssues => _statusFilter == null
      ? _issues
      : _issues.where((i) => i.status == _statusFilter).toList();

  int get openCount => _issues.where((i) => i.status != IssueStatus.done).length;

  @override
  void subscribe(AppUser user) {
    final stream = user.isLandlord
        ? service.landlordIssues(user.uid)
        : service.tenantIssues(user.uid);
    listenTo<List<IssueReport>>(stream, (data) => _issues = data);
  }

  @override
  void resetData() => _issues = [];

  void setStatusFilter(String? status) {
    _statusFilter = status;
    safeNotify();
  }

  Future<String?> createIssue({
    required Room room,
    required String title,
    required String description,
    required String priority,
    List<String> imageBase64List = const [],
  }) {
    final user = currentUser;
    if (user == null) return Future.value('Bạn chưa đăng nhập');
    return guard(() => service.createIssue(
          tenant: user,
          room: room,
          title: title,
          description: description,
          priority: priority,
          imageBase64List: imageBase64List,
        ));
  }

  Future<String?> createLandlordIssue({
    Room? room,
    required String title,
    required String description,
    required String priority,
  }) {
    final user = currentUser;
    if (user == null || !user.isLandlord) {
      return Future.value('Chỉ chủ trọ mới thực hiện được thao tác này');
    }
    return guard(() => service.createLandlordIssue(
          landlord: user,
          room: room,
          title: title,
          description: description,
          priority: priority,
        ));
  }

  Future<String?> updateStatus(IssueReport issue, String status, String note) =>
      guard(() => service.updateIssueStatus(issue, status, note));
}

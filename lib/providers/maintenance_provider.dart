import '../models/app_user.dart';
import '../models/maintenance_record.dart';
import 'base_data_provider.dart';

class MaintenanceProvider extends BaseDataProvider {
  MaintenanceProvider(super.service);

  List<MaintenanceRecord> _records = [];

  List<MaintenanceRecord> get records => _records;

  @override
  void subscribe(AppUser user) {
    final landlordId = user.isLandlord ? user.uid : user.landlordId;
    if (landlordId == null || landlordId.isEmpty) {
      _records = [];
      return;
    }
    listenTo<List<MaintenanceRecord>>(
      service.maintenancesOf(landlordId),
      (data) => _records = data,
    );
  }

  @override
  void resetData() => _records = [];

  Future<String?> save({
    required MaintenanceRecord record,
    bool recordExpense = false,
    List<String> tenantIdsToNotify = const [],
  }) =>
      guard(
        () => service.saveMaintenance(
          record: record,
          recordExpense: recordExpense,
          tenantIdsToNotify: tenantIdsToNotify,
        ),
      );

  Future<String?> delete(String id) =>
      guard(() => service.deleteMaintenance(id));
}

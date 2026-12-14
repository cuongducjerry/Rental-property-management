import '../models/app_user.dart';
import '../models/house_rule.dart';
import 'base_data_provider.dart';

class HouseRuleProvider extends BaseDataProvider {
  HouseRuleProvider(super.service);

  List<HouseRule> _rules = [];

  List<HouseRule> get rules => _rules;
  List<HouseRule> get activeRules => _rules.where((r) => r.isActive).toList();

  @override
  void subscribe(AppUser user) {
    final landlordId = user.isLandlord ? user.uid : user.landlordId;
    if (landlordId == null || landlordId.isEmpty) {
      _rules = [];
      return;
    }
    listenTo<List<HouseRule>>(
      service.houseRulesOf(landlordId),
      (data) => _rules = data,
    );
  }

  @override
  void resetData() => _rules = [];

  Future<String?> saveRule(HouseRule rule) =>
      guard(() => service.saveHouseRule(rule));

  Future<String?> deleteRule(String id) =>
      guard(() => service.deleteHouseRule(id));
}

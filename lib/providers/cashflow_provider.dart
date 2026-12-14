import '../core/formatters.dart';
import '../models/app_user.dart';
import '../models/cashflow_entry.dart';
import '../models/invoice.dart';
import '../services/cashflow_calculator.dart';
import 'base_data_provider.dart';

class CashflowProvider extends BaseDataProvider {
  CashflowProvider(super.service);

  List<CashflowEntry> _entries = [];
  String _selectedMonth = Formatters.monthKey(DateTime.now());

  List<CashflowEntry> get entries => _entries;
  String get selectedMonth => _selectedMonth;

  List<CashflowEntry> entriesForMonth(String month) =>
      _entries.where((e) => e.month == month).toList();

  void setSelectedMonth(String month) {
    _selectedMonth = month;
    safeNotify();
  }

  CashflowSummary summaryFor(String month, Iterable<Invoice> invoices) =>
      CashflowCalculator.summarize(
        month: month,
        invoices: invoices,
        entries: _entries,
      );

  @override
  void subscribe(AppUser user) {
    if (!user.isLandlord) {
      _entries = [];
      return;
    }
    listenTo<List<CashflowEntry>>(
      service.landlordCashflow(user.uid),
      (data) => _entries = data,
    );
  }

  @override
  void resetData() => _entries = [];

  Future<String?> addEntry(CashflowEntry entry) =>
      guard(() => service.addCashflowEntry(entry));

  Future<String?> deleteEntry(String id) =>
      guard(() => service.deleteCashflowEntry(id));
}

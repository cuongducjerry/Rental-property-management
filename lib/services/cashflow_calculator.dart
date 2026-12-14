import '../models/cashflow_entry.dart';
import '../models/invoice.dart';

/// Tổng hợp thu - chi theo tháng (thuần Dart, dễ kiểm thử).
class CashflowSummary {
  final String month;
  final int invoiceIncome;
  final int otherIncome;
  final int totalExpense;

  const CashflowSummary({
    required this.month,
    required this.invoiceIncome,
    required this.otherIncome,
    required this.totalExpense,
  });

  int get totalIncome => invoiceIncome + otherIncome;
  int get netProfit => totalIncome - totalExpense;
}

class CashflowCalculator {
  CashflowCalculator._();

  static CashflowSummary summarize({
    required String month,
    required Iterable<Invoice> invoices,
    required Iterable<CashflowEntry> entries,
  }) {
    var invoiceIncome = 0;
    for (final inv in invoices) {
      if (inv.month == month && inv.isPaid) {
        invoiceIncome += inv.total;
      }
    }

    var otherIncome = 0;
    var totalExpense = 0;
    for (final entry in entries) {
      if (entry.month != month) continue;
      if (entry.isIncome) {
        otherIncome += entry.amount;
      } else {
        totalExpense += entry.amount;
      }
    }

    return CashflowSummary(
      month: month,
      invoiceIncome: invoiceIncome,
      otherIncome: otherIncome,
      totalExpense: totalExpense,
    );
  }
}

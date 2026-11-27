import 'invoice.dart';

/// A running count and amount total for one status bucket, in one currency.
class Bucket {
  int count = 0;
  double total = 0;

  void add(double amount) {
    count++;
    total += amount;
  }
}

/// Holds outstanding / overdue / paid buckets for a single currency.
class CurrencySummary {
  final outstanding = Bucket();
  final overdue = Bucket();
  final paid = Bucket();

  void add(InvoiceStatus status, double amount) {
    switch (status) {
      case InvoiceStatus.outstanding:
        outstanding.add(amount);
      case InvoiceStatus.overdue:
        overdue.add(amount);
      case InvoiceStatus.paid:
        paid.add(amount);
    }
  }
}

/// Aggregated invoice totals, grouped by currency (invoices can each carry a
/// different currency, so amounts are never summed across currencies).
///
/// Shared between the Reports screen (which renders the totals) and the
/// Invoices list (which uses only the per-status counts for its filter chips).
class InvoiceSummary {
  InvoiceSummary(this._byCurrency);

  final Map<String, CurrencySummary> _byCurrency;

  factory InvoiceSummary.from(List<Invoice> invoices, DateTime now) {
    final byCurrency = <String, CurrencySummary>{};
    for (final invoice in invoices) {
      byCurrency
          .putIfAbsent(invoice.currency, () => CurrencySummary())
          .add(invoice.status(now), invoice.totalDue);
    }
    return InvoiceSummary(byCurrency);
  }

  List<String> get currencies => _byCurrency.keys.toList()..sort();

  CurrencySummary forCurrency(String currency) =>
      _byCurrency[currency] ?? CurrencySummary();

  /// Total number of invoices with [status] across all currencies.
  int countForStatus(InvoiceStatus? status) {
    var count = 0;
    for (final summary in _byCurrency.values) {
      count += switch (status) {
        null => summary.outstanding.count + summary.overdue.count + summary.paid.count,
        InvoiceStatus.outstanding => summary.outstanding.count,
        InvoiceStatus.overdue => summary.overdue.count,
        InvoiceStatus.paid => summary.paid.count,
      };
    }
    return count;
  }
}

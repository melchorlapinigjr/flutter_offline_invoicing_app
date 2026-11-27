import 'line_item.dart';

/// Payment state derived from [Invoice.isPaid] and [Invoice.dueDate].
enum InvoiceStatus { paid, overdue, outstanding }

extension InvoiceStatusX on Invoice {
  /// The current payment status. Pass [now] to keep computations deterministic
  /// (e.g. so a single list render classifies every invoice against one instant).
  InvoiceStatus status([DateTime? now]) {
    if (isPaid) return InvoiceStatus.paid;
    final reference = now ?? DateTime.now();
    return dueDate.isBefore(reference) ? InvoiceStatus.overdue : InvoiceStatus.outstanding;
  }
}

class Invoice {
  final int? id;
  final String invoiceNumber;
  final DateTime invoiceDate;
  final int paymentTermsDays;
  final int clientId;
  final String currency;
  final bool isPerHour;
  final bool isPaid;

  // Payment details snapshot, captured from BusinessProfile at creation time
  // so later edits to the profile don't retroactively change issued invoices.
  final String bankName;
  final String accountName;
  final String bsbSwift;
  final String accountNumber;
  final String wisePaypal;

  final List<LineItem> lineItems;

  const Invoice({
    this.id,
    required this.invoiceNumber,
    required this.invoiceDate,
    required this.paymentTermsDays,
    required this.clientId,
    required this.currency,
    this.isPerHour = false,
    this.isPaid = false,
    this.bankName = '',
    this.accountName = '',
    this.bsbSwift = '',
    this.accountNumber = '',
    this.wisePaypal = '',
    this.lineItems = const [],
  });

  DateTime get dueDate => invoiceDate.add(Duration(days: paymentTermsDays));

  // When not billing by hour, the amount field is the line's total directly
  // (qty is informational only and doesn't factor into the total).
  double get totalDue => lineItems.fold(0, (sum, item) => sum + (isPerHour ? item.total : item.amount));

  Invoice copyWith({
    String? invoiceNumber,
    DateTime? invoiceDate,
    int? paymentTermsDays,
    int? clientId,
    String? currency,
    bool? isPerHour,
    bool? isPaid,
    String? bankName,
    String? accountName,
    String? bsbSwift,
    String? accountNumber,
    String? wisePaypal,
    List<LineItem>? lineItems,
  }) {
    return Invoice(
      id: id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      paymentTermsDays: paymentTermsDays ?? this.paymentTermsDays,
      clientId: clientId ?? this.clientId,
      currency: currency ?? this.currency,
      isPerHour: isPerHour ?? this.isPerHour,
      isPaid: isPaid ?? this.isPaid,
      bankName: bankName ?? this.bankName,
      accountName: accountName ?? this.accountName,
      bsbSwift: bsbSwift ?? this.bsbSwift,
      accountNumber: accountNumber ?? this.accountNumber,
      wisePaypal: wisePaypal ?? this.wisePaypal,
      lineItems: lineItems ?? this.lineItems,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_number': invoiceNumber,
      'invoice_date': invoiceDate.toIso8601String(),
      'payment_terms_days': paymentTermsDays,
      'client_id': clientId,
      'currency': currency,
      'is_per_hour': isPerHour ? 1 : 0,
      'is_paid': isPaid ? 1 : 0,
      'bank_name': bankName,
      'account_name': accountName,
      'bsb_swift': bsbSwift,
      'account_number': accountNumber,
      'wise_paypal': wisePaypal,
      'total_due': totalDue,
    };
  }

  factory Invoice.fromMap(Map<String, dynamic> map, {List<LineItem> lineItems = const []}) {
    return Invoice(
      id: map['id'] as int?,
      invoiceNumber: map['invoice_number'] as String? ?? '',
      invoiceDate: DateTime.parse(map['invoice_date'] as String),
      paymentTermsDays: map['payment_terms_days'] as int? ?? 14,
      clientId: map['client_id'] as int,
      currency: map['currency'] as String? ?? 'USD',
      isPerHour: (map['is_per_hour'] as int? ?? 0) == 1,
      isPaid: (map['is_paid'] as int? ?? 0) == 1,
      bankName: map['bank_name'] as String? ?? '',
      accountName: map['account_name'] as String? ?? '',
      bsbSwift: map['bsb_swift'] as String? ?? '',
      accountNumber: map['account_number'] as String? ?? '',
      wisePaypal: map['wise_paypal'] as String? ?? '',
      lineItems: lineItems,
    );
  }
}

class LineItem {
  final int? id;
  final int? invoiceId;
  final String description;
  final double qty;
  final double amount;

  const LineItem({
    this.id,
    this.invoiceId,
    required this.description,
    required this.qty,
    required this.amount,
  });

  double get total => qty * amount;

  LineItem copyWith({
    int? invoiceId,
    String? description,
    double? qty,
    double? amount,
  }) {
    return LineItem(
      id: id,
      invoiceId: invoiceId ?? this.invoiceId,
      description: description ?? this.description,
      qty: qty ?? this.qty,
      amount: amount ?? this.amount,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_id': invoiceId,
      'description': description,
      'qty': qty,
      'amount': amount,
    };
  }

  factory LineItem.fromMap(Map<String, dynamic> map) {
    return LineItem(
      id: map['id'] as int?,
      invoiceId: map['invoice_id'] as int?,
      description: map['description'] as String? ?? '',
      qty: (map['qty'] as num?)?.toDouble() ?? 0,
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
    );
  }
}

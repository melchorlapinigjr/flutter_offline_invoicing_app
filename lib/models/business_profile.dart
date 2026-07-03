class BusinessProfile {
  final int id;
  final String businessName;
  final String address;
  final String cityStatePostcode;
  final String country;
  final String email;
  final String bankName;
  final String accountName;
  final String bsbSwift;
  final String accountNumber;
  final String wisePaypal;
  final String currency;
  final int paymentTermsDays;
  final int nextInvoiceNumber;

  const BusinessProfile({
    this.id = 1,
    this.businessName = '',
    this.address = '',
    this.cityStatePostcode = '',
    this.country = '',
    this.email = '',
    this.bankName = '',
    this.accountName = '',
    this.bsbSwift = '',
    this.accountNumber = '',
    this.wisePaypal = '',
    this.currency = 'USD',
    this.paymentTermsDays = 14,
    this.nextInvoiceNumber = 1,
  });

  BusinessProfile copyWith({
    String? businessName,
    String? address,
    String? cityStatePostcode,
    String? country,
    String? email,
    String? bankName,
    String? accountName,
    String? bsbSwift,
    String? accountNumber,
    String? wisePaypal,
    String? currency,
    int? paymentTermsDays,
    int? nextInvoiceNumber,
  }) {
    return BusinessProfile(
      id: id,
      businessName: businessName ?? this.businessName,
      address: address ?? this.address,
      cityStatePostcode: cityStatePostcode ?? this.cityStatePostcode,
      country: country ?? this.country,
      email: email ?? this.email,
      bankName: bankName ?? this.bankName,
      accountName: accountName ?? this.accountName,
      bsbSwift: bsbSwift ?? this.bsbSwift,
      accountNumber: accountNumber ?? this.accountNumber,
      wisePaypal: wisePaypal ?? this.wisePaypal,
      currency: currency ?? this.currency,
      paymentTermsDays: paymentTermsDays ?? this.paymentTermsDays,
      nextInvoiceNumber: nextInvoiceNumber ?? this.nextInvoiceNumber,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'business_name': businessName,
      'address': address,
      'city_state_postcode': cityStatePostcode,
      'country': country,
      'email': email,
      'bank_name': bankName,
      'account_name': accountName,
      'bsb_swift': bsbSwift,
      'account_number': accountNumber,
      'wise_paypal': wisePaypal,
      'currency': currency,
      'payment_terms_days': paymentTermsDays,
      'next_invoice_number': nextInvoiceNumber,
    };
  }

  factory BusinessProfile.fromMap(Map<String, dynamic> map) {
    return BusinessProfile(
      id: map['id'] as int,
      businessName: map['business_name'] as String? ?? '',
      address: map['address'] as String? ?? '',
      cityStatePostcode: map['city_state_postcode'] as String? ?? '',
      country: map['country'] as String? ?? '',
      email: map['email'] as String? ?? '',
      bankName: map['bank_name'] as String? ?? '',
      accountName: map['account_name'] as String? ?? '',
      bsbSwift: map['bsb_swift'] as String? ?? '',
      accountNumber: map['account_number'] as String? ?? '',
      wisePaypal: map['wise_paypal'] as String? ?? '',
      currency: map['currency'] as String? ?? 'USD',
      paymentTermsDays: map['payment_terms_days'] as int? ?? 14,
      nextInvoiceNumber: map['next_invoice_number'] as int? ?? 1,
    );
  }
}

class Client {
  final int? id;
  final String name;
  final String companyName;
  final String ceoName;
  final String address;
  final String cityState;
  final String country;

  const Client({
    this.id,
    required this.name,
    this.companyName = '',
    this.ceoName = '',
    this.address = '',
    this.cityState = '',
    this.country = '',
  });

  Client copyWith({
    String? name,
    String? companyName,
    String? ceoName,
    String? address,
    String? cityState,
    String? country,
  }) {
    return Client(
      id: id,
      name: name ?? this.name,
      companyName: companyName ?? this.companyName,
      ceoName: ceoName ?? this.ceoName,
      address: address ?? this.address,
      cityState: cityState ?? this.cityState,
      country: country ?? this.country,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'company_name': companyName,
      'ceo_name': ceoName,
      'address': address,
      'city_state': cityState,
      'country': country,
    };
  }

  factory Client.fromMap(Map<String, dynamic> map) {
    return Client(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      companyName: map['company_name'] as String? ?? '',
      ceoName: map['ceo_name'] as String? ?? '',
      address: map['address'] as String? ?? '',
      cityState: map['city_state'] as String? ?? '',
      country: map['country'] as String? ?? '',
    );
  }
}

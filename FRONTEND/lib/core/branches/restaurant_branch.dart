class RestaurantBranch {
  final String id;
  final String name;
  final String street;
  final String city;
  final String? phone;
  final String? hours;

  /// From the server (opening hours / "closed" switch in the dashboard).
  final bool openNow;

  /// 'HH:MM' when it opens again, if known.
  final String? opensAt;

  const RestaurantBranch({
    required this.id,
    required this.name,
    required this.street,
    this.city = 'Казань',
    this.phone,
    this.hours,
    this.openNow = true,
    this.opensAt,
  });

  factory RestaurantBranch.fromJson(Map<String, dynamic> j) {
    String? opt(dynamic v) {
      final s = v?.toString().trim() ?? '';
      return s.isEmpty ? null : s;
    }

    return RestaurantBranch(
      id: j['id'].toString(),
      name: (j['name'] ?? '').toString(),
      street: (j['street'] ?? '').toString(),
      city: opt(j['city']) ?? 'Казань',
      phone: opt(j['phone']),
      hours: opt(j['hours']),
      openNow: j['openNow'] != false,
      opensAt: opt(j['opensAt']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'street': street,
    'city': city,
    'phone': phone,
    'hours': hours,
    'openNow': openNow,
    'opensAt': opensAt,
  };

  /// Full display line: "Name, street"
  String get fullAddress => '$name, $street';

  /// Query for maps
  String get mapQuery => '$fullAddress, $city';

  /// Used until the server's list arrives (and if it can't be reached).
  /// The live list is managed from the admin dashboard → Branches.
  static const List<RestaurantBranch> defaults = [
    RestaurantBranch(
      id: 'moskovsky',
      name: 'Московский рынок',
      street: 'ул. Шамиля Усманова 1',
    ),
    RestaurantBranch(
      id: 'art_center',
      name: 'ТЦ АРТ Центр',
      street: 'ул. Николая Ершова 62',
    ),
    RestaurantBranch(
      id: 'vesna_mall',
      name: 'ТЦ Весна Молл',
      street: 'ул. Азата Аббасова 4',
    ),
  ];

  @override
  bool operator ==(Object other) =>
      other is RestaurantBranch &&
      other.id == id &&
      other.name == name &&
      other.street == street &&
      other.city == city &&
      other.phone == phone &&
      other.hours == hours &&
      other.openNow == openNow &&
      other.opensAt == opensAt;

  @override
  int get hashCode =>
      Object.hash(id, name, street, city, phone, hours, openNow, opensAt);
}

class Driver {
  final String id;
  final String name;
  final String phone;

  /// Still on the shared starting password: the app asks for their own first.
  final bool mustChangePassword;

  Driver({
    required this.id,
    required this.name,
    required this.phone,
    this.mustChangePassword = false,
  });

  factory Driver.fromJson(Map<String, dynamic> json) {
    return Driver(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      mustChangePassword: json['mustChangePassword'] == true,
    );
  }
}

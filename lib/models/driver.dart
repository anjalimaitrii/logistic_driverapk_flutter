class Driver {
  final String id;
  final String name;
  final String phone;
  final String? licenseNumber;

  Driver({
    required this.id,
    required this.name,
    required this.phone,
    this.licenseNumber,
  });

  factory Driver.fromJson(Map<String, dynamic> json) {
    return Driver(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      licenseNumber: json['licenseNumber'] ?? json['licenseNo'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'phone': phone,
      'licenseNumber': licenseNumber,
    };
  }
}

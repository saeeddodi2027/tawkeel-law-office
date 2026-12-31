class LawyerMember {
  final String id;
  final String name;
  final String roleTitle;
  final String barCardNumber;
  final String nationalId;
  final String address;
  final bool isActive;

  const LawyerMember({
    required this.id,
    required this.name,
    required this.roleTitle,
    this.barCardNumber = '',
    this.nationalId = '',
    this.address = '',
    this.isActive = true,
  });

  LawyerMember copyWith({
    String? id,
    String? name,
    String? roleTitle,
    String? barCardNumber,
    String? nationalId,
    String? address,
    bool? isActive,
  }) {
    return LawyerMember(
      id: id ?? this.id,
      name: name ?? this.name,
      roleTitle: roleTitle ?? this.roleTitle,
      barCardNumber: barCardNumber ?? this.barCardNumber,
      nationalId: nationalId ?? this.nationalId,
      address: address ?? this.address,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'roleTitle': roleTitle,
        'barCardNumber': barCardNumber,
        'nationalId': nationalId,
        'address': address,
        'isActive': isActive,
      };

  factory LawyerMember.fromJson(Map<String, dynamic> json) => LawyerMember(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        roleTitle: json['roleTitle'] as String? ?? '',
        barCardNumber: json['barCardNumber'] as String? ?? '',
        nationalId: json['nationalId'] as String? ?? '',
        address: json['address'] as String? ?? '',
        isActive: json['isActive'] as bool? ?? true,
      );

  String formattedLine() {
    final parts = <String>[name.trim()];
    if (roleTitle.trim().isNotEmpty) {
      parts.add(roleTitle.trim());
    }
    if (barCardNumber.trim().isNotEmpty) {
      parts.add('قيد/كارنيه رقم (${barCardNumber.trim()})');
    }
    if (nationalId.trim().isNotEmpty) {
      parts.add('رقم قومي (${nationalId.trim()})');
    }
    if (address.trim().isNotEmpty) {
      parts.add('ومقره (${address.trim()})');
    }
    return parts.join(' - ');
  }
}

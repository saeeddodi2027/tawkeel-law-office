class ClientInfo {
  final String fullName;
  final String nationalId;
  final String address;
  final String profession;
  final String nationality;
  final String religion;
  final String phone;
  final String birthDate;
  final int? age;
  final String gender;
  final String governorate;
  final String extraSubject;

  const ClientInfo({
    this.fullName = '',
    this.nationalId = '',
    this.address = '',
    this.profession = '',
    this.nationality = 'مصري الجنسية',
    this.religion = '',
    this.phone = '',
    this.birthDate = '',
    this.age,
    this.gender = '',
    this.governorate = '',
    this.extraSubject = '',
  });

  ClientInfo copyWith({
    String? fullName,
    String? nationalId,
    String? address,
    String? profession,
    String? nationality,
    String? religion,
    String? phone,
    String? birthDate,
    int? age,
    bool clearAge = false,
    String? gender,
    String? governorate,
    String? extraSubject,
  }) {
    return ClientInfo(
      fullName: fullName ?? this.fullName,
      nationalId: nationalId ?? this.nationalId,
      address: address ?? this.address,
      profession: profession ?? this.profession,
      nationality: nationality ?? this.nationality,
      religion: religion ?? this.religion,
      phone: phone ?? this.phone,
      birthDate: birthDate ?? this.birthDate,
      age: clearAge ? null : (age ?? this.age),
      gender: gender ?? this.gender,
      governorate: governorate ?? this.governorate,
      extraSubject: extraSubject ?? this.extraSubject,
    );
  }

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'nationalId': nationalId,
        'address': address,
        'profession': profession,
        'nationality': nationality,
        'religion': religion,
        'phone': phone,
        'birthDate': birthDate,
        'age': age,
        'gender': gender,
        'governorate': governorate,
        'extraSubject': extraSubject,
      };

  factory ClientInfo.fromJson(Map<String, dynamic> json) => ClientInfo(
        fullName: json['fullName'] as String? ?? '',
        nationalId: json['nationalId'] as String? ?? '',
        address: json['address'] as String? ?? '',
        profession: json['profession'] as String? ?? '',
        nationality: json['nationality'] as String? ?? 'مصري الجنسية',
        religion: json['religion'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        birthDate: json['birthDate'] as String? ?? '',
        age: json['age'] as int?,
        gender: json['gender'] as String? ?? '',
        governorate: json['governorate'] as String? ?? '',
        extraSubject: json['extraSubject'] as String? ?? '',
      );
}

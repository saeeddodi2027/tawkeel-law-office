class FirmSettings {
  final String officeName;
  final String leadLawyer;
  final String officeAddress;
  final String officePhone;
  final String footerNote;

  const FirmSettings({
    this.officeName = 'مكتب المحاماة والاستشارات القانونية',
    this.leadLawyer = '',
    this.officeAddress = '',
    this.officePhone = '',
    this.footerNote = 'صادر من مكتب المحاماة — للاستخدام الرسمي والقانوني',
  });

  FirmSettings copyWith({
    String? officeName,
    String? leadLawyer,
    String? officeAddress,
    String? officePhone,
    String? footerNote,
  }) {
    return FirmSettings(
      officeName: officeName ?? this.officeName,
      leadLawyer: leadLawyer ?? this.leadLawyer,
      officeAddress: officeAddress ?? this.officeAddress,
      officePhone: officePhone ?? this.officePhone,
      footerNote: footerNote ?? this.footerNote,
    );
  }

  Map<String, dynamic> toJson() => {
        'officeName': officeName,
        'leadLawyer': leadLawyer,
        'officeAddress': officeAddress,
        'officePhone': officePhone,
        'footerNote': footerNote,
      };

  factory FirmSettings.fromJson(Map<String, dynamic> json) => FirmSettings(
        officeName:
            json['officeName'] as String? ?? 'مكتب المحاماة والاستشارات القانونية',
        leadLawyer: json['leadLawyer'] as String? ?? '',
        officeAddress: json['officeAddress'] as String? ?? '',
        officePhone: json['officePhone'] as String? ?? '',
        footerNote: json['footerNote'] as String? ??
            'صادر من مكتب المحاماة — للاستخدام الرسمي والقانوني',
      );
}

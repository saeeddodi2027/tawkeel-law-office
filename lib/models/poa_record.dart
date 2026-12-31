import 'client_info.dart';
import 'firm_settings.dart';
import 'lawyer_member.dart';

class PoaRecord {
  final String id;
  final DateTime createdAt;
  final String templateId;
  final String templateTitle;
  final ClientInfo client;
  final List<LawyerMember> lawyers;
  final FirmSettings firm;
  final String renderedBody;

  const PoaRecord({
    required this.id,
    required this.createdAt,
    required this.templateId,
    required this.templateTitle,
    required this.client,
    required this.lawyers,
    required this.firm,
    required this.renderedBody,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'templateId': templateId,
        'templateTitle': templateTitle,
        'client': client.toJson(),
        'lawyers': lawyers.map((l) => l.toJson()).toList(),
        'firm': firm.toJson(),
        'renderedBody': renderedBody,
      };

  factory PoaRecord.fromJson(Map<String, dynamic> json) => PoaRecord(
        id: json['id'] as String? ?? '',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        templateId: json['templateId'] as String? ?? '',
        templateTitle: json['templateTitle'] as String? ?? 'توكيل',
        client: ClientInfo.fromJson(
            (json['client'] as Map<String, dynamic>?) ?? const {}),
        lawyers: ((json['lawyers'] as List<dynamic>?) ?? const [])
            .map((e) => LawyerMember.fromJson(e as Map<String, dynamic>))
            .toList(),
        firm: FirmSettings.fromJson(
            (json['firm'] as Map<String, dynamic>?) ?? const {}),
        renderedBody: json['renderedBody'] as String? ?? '',
      );
}

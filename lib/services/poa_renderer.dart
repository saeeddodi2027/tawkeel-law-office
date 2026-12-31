import 'package:intl/intl.dart';

import '../models/client_info.dart';
import '../models/firm_settings.dart';
import '../models/lawyer_member.dart';
import '../models/poa_template.dart';

class PoaDocumentData {
  final String title;
  final String formattedDate;
  final FirmSettings firm;
  final ClientInfo client;
  final List<LawyerMember> lawyers;
  final String renderedBody;
  final bool templateUsedPlaceholders;

  const PoaDocumentData({
    required this.title,
    required this.formattedDate,
    required this.firm,
    required this.client,
    required this.lawyers,
    required this.renderedBody,
    required this.templateUsedPlaceholders,
  });

  String toPlainText() {
    final buf = StringBuffer();
    if (firm.officeName.trim().isNotEmpty) {
      buf.writeln(firm.officeName.trim());
    }
    if (firm.officeAddress.trim().isNotEmpty) {
      buf.writeln('العنوان: ${firm.officeAddress.trim()}');
    }
    if (firm.officePhone.trim().isNotEmpty) {
      buf.writeln('هاتف: ${firm.officePhone.trim()}');
    }
    buf.writeln('التاريخ: $formattedDate');
    buf.writeln('====================================');
    buf.writeln(title);
    buf.writeln('====================================');
    buf.writeln();
    buf.writeln('أولاً: بيانات الموكل (وفقاً للرقم القومي):');
    buf.writeln('الاسم: ${client.fullName.isEmpty ? "...................." : client.fullName}');
    buf.writeln('الرقم القومي: ${client.nationalId.isEmpty ? "...................." : client.nationalId}');
    if (client.birthDate.isNotEmpty) {
      buf.writeln(
        'تاريخ الميلاد: ${client.birthDate}'
        '${client.age != null ? " (${client.age} سنة)" : ""}'
        '${client.gender.isNotEmpty ? " - النوع: ${client.gender}" : ""}'
        '${client.governorate.isNotEmpty ? " - محل الميلاد: ${client.governorate}" : ""}',
      );
    }
    if (client.address.isNotEmpty) {
      buf.writeln('العنوان: ${client.address}');
    }
    if (client.profession.isNotEmpty) {
      buf.writeln('المهنة / الصفة: ${client.profession}');
    }
    if (client.phone.isNotEmpty) {
      buf.writeln('الهاتف: ${client.phone}');
    }
    if (client.extraSubject.isNotEmpty) {
      buf.writeln('موضوع / رقم القضية: ${client.extraSubject}');
    }
    buf.writeln();
    buf.writeln('ثانياً: الموكل إليهم (السادة المحامون / الموظفون):');
    if (lawyers.isEmpty) {
      buf.writeln('— لم يتم تحديد محامين —');
    } else {
      for (var i = 0; i < lawyers.length; i++) {
        buf.writeln('${i + 1}- ${lawyers[i].formattedLine()}');
      }
    }
    buf.writeln();
    buf.writeln('ثالثاً: نص الوكالة:');
    buf.writeln(renderedBody);
    buf.writeln();
    buf.writeln('------------------------------------');
    buf.writeln('توقيع الموكل: ............................');
    buf.writeln('الرقم القومي: ${client.nationalId}');
    if (firm.footerNote.trim().isNotEmpty) {
      buf.writeln();
      buf.writeln(firm.footerNote.trim());
    }
    return buf.toString().trim();
  }
}

class PoaRenderer {
  static const List<MapEntry<String, String>> availablePlaceholders = [
    MapEntry('{{اسم_الموكل}}', 'اسم الموكل'),
    MapEntry('{{الرقم_القومي}}', 'الرقم القومي'),
    MapEntry('{{عنوان_الموكل}}', 'عنوان الموكل'),
    MapEntry('{{تاريخ_الميلاد}}', 'تاريخ الميلاد'),
    MapEntry('{{النوع}}', 'النوع (ذكر/أنثى)'),
    MapEntry('{{محافظة_الميلاد}}', 'محافظة الميلاد'),
    MapEntry('{{المهنة}}', 'المهنة / الصفة'),
    MapEntry('{{الهاتف}}', 'هاتف الموكل'),
    MapEntry('{{موضوع_خاص}}', 'موضوع / رقم القضية'),
    MapEntry('{{اسماء_المحامين}}', 'أسماء المحامين'),
    MapEntry('{{التاريخ}}', 'تاريخ اليوم'),
    MapEntry('{{اسم_المكتب}}', 'اسم المكتب'),
  ];

  static PoaDocumentData render({
    required FirmSettings firm,
    required ClientInfo client,
    required List<LawyerMember> lawyers,
    required PoaTemplate template,
    DateTime? date,
  }) {
    final now = date ?? DateTime.now();
    final formattedDate = DateFormat('yyyy/MM/dd').format(now);

    final lawyersText = lawyers.isEmpty
        ? '....................'
        : lawyers
            .asMap()
            .entries
            .map((e) => '${e.key + 1}) ${e.value.formattedLine()}')
            .join('\n');

    final replacements = <String, String>{
      '{{اسم_الموكل}}':
          client.fullName.trim().isEmpty ? '....................' : client.fullName.trim(),
      '{{الرقم_القومي}}':
          client.nationalId.trim().isEmpty ? '....................' : client.nationalId.trim(),
      '{{عنوان_الموكل}}':
          client.address.trim().isEmpty ? '....................' : client.address.trim(),
      '{{تاريخ_الميلاد}}':
          client.birthDate.trim().isEmpty ? '....................' : client.birthDate.trim(),
      '{{النوع}}': client.gender.trim().isEmpty ? '—' : client.gender.trim(),
      '{{محافظة_الميلاد}}':
          client.governorate.trim().isEmpty ? '—' : client.governorate.trim(),
      '{{المهنة}}':
          client.profession.trim().isEmpty ? '—' : client.profession.trim(),
      '{{الهاتف}}': client.phone.trim().isEmpty ? '—' : client.phone.trim(),
      '{{موضوع_خاص}}': client.extraSubject.trim().isEmpty
          ? '........................................'
          : client.extraSubject.trim(),
      '{{اسماء_المحامين}}': lawyersText,
      '{{التاريخ}}': formattedDate,
      '{{اسم_المكتب}}': firm.officeName.trim(),
    };

    var body = template.body;
    var usedPlaceholders = false;
    replacements.forEach((key, value) {
      if (body.contains(key)) {
        usedPlaceholders = true;
        body = body.replaceAll(key, value);
      }
    });

    return PoaDocumentData(
      title: template.title,
      formattedDate: formattedDate,
      firm: firm,
      client: client,
      lawyers: lawyers,
      renderedBody: body.trim(),
      templateUsedPlaceholders: usedPlaceholders,
    );
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:tawkeel_office/models/client_info.dart';
import 'package:tawkeel_office/models/firm_settings.dart';
import 'package:tawkeel_office/services/docx_export_service.dart';
import 'package:tawkeel_office/services/egypt_national_id_parser.dart';
import 'package:tawkeel_office/services/pdf_export_service.dart';
import 'package:tawkeel_office/services/poa_renderer.dart';
import 'package:tawkeel_office/services/storage_service.dart';

void main() {
  group('EgyptNationalIdParser', () {
    test('parses 1900s Cairo male ID accurately', () {
      final res = EgyptNationalIdParser.parse(
        '28808150101234',
        now: DateTime(2026, 12, 31),
      );
      expect(res.isValid, isTrue);
      expect(res.birthDateFormatted, '15/08/1988');
      expect(res.age, 38);
      expect(res.gender, 'ذكر');
      expect(res.governorate, 'القاهرة');
    });

    test('parses 2000s Giza female ID in Arabic-Indic digits', () {
      final res = EgyptNationalIdParser.parse(
        '٣٠٢٠٥١٠٢١٠٠٤٢٨',
        now: DateTime(2026, 12, 31),
      );
      expect(res.isValid, isTrue);
      expect(res.normalizedId, '30205102100428');
      expect(res.birthDateFormatted, '10/05/2002');
      expect(res.age, 24);
      expect(res.gender, 'أنثى');
      expect(res.governorate, 'الجيزة');
    });

    test('rejects invalid calendar date and invalid governorate', () {
      expect(
        EgyptNationalIdParser.parse('28802300101234').isValid,
        isFalse,
      );
      expect(
        EgyptNationalIdParser.parse('28808159901234').isValid,
        isFalse,
      );
      expect(
        EgyptNationalIdParser.parse('12345').isValid,
        isFalse,
      );
    });

    test('extracts ID and Arabic hints from noisy OCR text', () {
      const sampleOcr = '''
جمهورية مصر العربية
بطاقة تحقيق الشخصية
نادية محمود حسين علي
15 شارع التحرير الدقي الجيزة
٢٨٥٠٣١٢ ٢١٠٠٣٤٩
''';
      final ext = EgyptNationalIdParser.extractFromOcrText(sampleOcr);
      expect(ext.nationalId, '28503122100349');
      expect(ext.parsedId?.isValid, isTrue);
      expect(ext.parsedId?.governorate, 'الجيزة');
      expect(ext.suggestedName, 'نادية محمود حسين علي');
      expect(ext.suggestedAddress, contains('التحرير'));
    });
  });

  group('PDF & Word (.docx) Export', () {
    late PoaDocumentData sampleDoc;

    setUp(() {
      const firm = FirmSettings(
        officeName: 'مكتب النيل للمحاماة والاستشارات القانونية',
        leadLawyer: 'أ. كريم سامي — المحامي بالنقض',
        officeAddress: '12 شارع قصر النيل - القاهرة',
        officePhone: '01012345678',
      );
      const client = ClientInfo(
        fullName: 'منى عبد الله إبراهيم محمد',
        nationalId: '29104200102481',
        address: '45 شارع عباس العقاد - مدينة نصر - القاهرة',
        profession: 'مهندسة مدنية',
        phone: '01122334455',
        birthDate: '20/04/1991',
        age: 35,
        gender: 'أنثى',
        governorate: 'القاهرة',
      );
      final lawyers = StorageService.defaultLawyers();
      final template = StorageService.defaultTemplates().first;
      sampleDoc = PoaRenderer.render(
        firm: firm,
        client: client,
        lawyers: lawyers,
        template: template,
        date: DateTime(2026, 12, 31),
      );
    });

    test('renders placeholders cleanly into Arabic POA text', () {
      expect(sampleDoc.renderedBody, contains('منى عبد الله إبراهيم محمد'));
      expect(sampleDoc.renderedBody, contains('29104200102481'));
      expect(sampleDoc.toPlainText(), contains('أ. أحمد محمد عبد الرحمن'));
    });

    test('generates valid non-empty Arabic PDF bytes', () async {
      final regBytes = File('assets/fonts/Amiri-Regular.ttf').readAsBytesSync();
      final boldBytes = File('assets/fonts/Amiri-Bold.ttf').readAsBytesSync();
      final regFont = pw.Font.ttf(regBytes.buffer.asByteData());
      final boldFont = pw.Font.ttf(boldBytes.buffer.asByteData());

      final pdfBytes = await PdfExportService.buildPdfBytes(
        sampleDoc,
        regularFont: regFont,
        boldFont: boldFont,
      );

      expect(pdfBytes.length, greaterThan(5000));
      expect(ascii.decode(pdfBytes.sublist(0, 4)), '%PDF');
    });

    test('generates valid OOXML .docx archive with RTL Arabic XML', () {
      final docxBytes = DocxExportService.buildDocxBytes(sampleDoc);
      expect(docxBytes.length, greaterThan(1500));

      final archive = ZipDecoder().decodeBytes(docxBytes);
      final names = archive.files.map((f) => f.name).toSet();
      expect(names, contains('[Content_Types].xml'));
      expect(names, contains('_rels/.rels'));
      expect(names, contains('word/document.xml'));
      expect(names, contains('word/styles.xml'));
      expect(names, contains('word/settings.xml'));

      final docFile = archive.findFile('word/document.xml')!;
      final docXmlStr = utf8.decode(docFile.content as List<int>);
      expect(docXmlStr, startsWith('<?xml version="1.0"'));
      expect(docXmlStr, contains('<w:document'));
      expect(docXmlStr, contains('</w:document>'));
      expect(docXmlStr, contains('منى عبد الله إبراهيم محمد'));
      expect(docXmlStr, contains('29104200102481'));
      expect(docXmlStr, contains('w:bidi'));
      expect(docXmlStr, contains('w:rtl'));
    });
  });
}

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'poa_renderer.dart';

class DocxExportService {
  static Uint8List buildDocxBytes(PoaDocumentData data) {
    final archive = Archive();

    void addXml(String path, String xmlContent) {
      final bytes = utf8.encode(xmlContent);
      archive.addFile(ArchiveFile(path, bytes.length, bytes));
    }

    addXml('[Content_Types].xml', _contentTypesXml);
    addXml('_rels/.rels', _rootRelsXml);
    addXml('word/_rels/document.xml.rels', _documentRelsXml);
    addXml('word/styles.xml', _stylesXml);
    addXml('word/settings.xml', _settingsXml);
    addXml('word/document.xml', _buildDocumentXml(data));

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }

  static Future<File> saveDocxToTemp(PoaDocumentData data) async {
    final bytes = buildDocxBytes(data);
    final dir = await getTemporaryDirectory();
    final safeId = data.client.nationalId.isEmpty
        ? 'client'
        : data.client.nationalId.replaceAll(RegExp(r'[^0-9]'), '');
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/tawkeel_${safeId}_$stamp.docx');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  static Future<void> shareDocx(PoaDocumentData data) async {
    final file = await saveDocxToTemp(data);
    final clientLabel =
        data.client.fullName.trim().isEmpty ? 'موكل' : data.client.fullName.trim();
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            file.path,
            mimeType:
                'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
          ),
        ],
        subject: '${data.title} - $clientLabel',
        text: '${data.title} (Word)\nالموكل: $clientLabel\nالرقم القومي: ${data.client.nationalId}',
      ),
    );
  }

  static String _esc(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  static String _rtlRun(
    String text, {
    int sizeHalfPts = 24,
    bool bold = false,
    String colorHex = '111827',
  }) {
    final bXml = bold ? '<w:b/><w:bCs/>' : '';
    return '<w:r>'
        '<w:rPr>'
        '<w:rFonts w:ascii="Arial" w:hAnsi="Arial" w:cs="Traditional Arabic"/>'
        '$bXml'
        '<w:rtl/>'
        '<w:color w:val="$colorHex"/>'
        '<w:sz w:val="$sizeHalfPts"/><w:szCs w:val="$sizeHalfPts"/>'
        '</w:rPr>'
        '<w:t xml:space="preserve">${_esc(text)}</w:t>'
        '</w:r>';
  }

  static String _rtlParagraph(
    String text, {
    String align = 'right',
    int sizeHalfPts = 24,
    bool bold = false,
    String colorHex = '111827',
    int spaceBefore = 40,
    int spaceAfter = 100,
    String? shadingFill,
    String? bottomBorderColor,
  }) {
    final jc = align == 'center'
        ? 'center'
        : align == 'both'
            ? 'both'
            : 'right';
    final shd = shadingFill != null
        ? '<w:shd w:val="clear" w:color="auto" w:fill="$shadingFill"/>'
        : '';
    final pbdr = bottomBorderColor != null
        ? '<w:pBdr><w:bottom w:val="single" w:sz="12" w:space="4" w:color="$bottomBorderColor"/></w:pBdr>'
        : '';

    return '<w:p>'
        '<w:pPr>'
        '<w:bidi/>'
        '<w:jc w:val="$jc"/>'
        '<w:spacing w:before="$spaceBefore" w:after="$spaceAfter" w:line="320" w:lineRule="auto"/>'
        '$shd$pbdr'
        '</w:pPr>'
        '${_rtlRun(text, sizeHalfPts: sizeHalfPts, bold: bold, colorHex: colorHex)}'
        '</w:p>';
  }

  static String _tableRow(String label, String value) {
    return '<w:tr>'
        '<w:tc>'
        '<w:tcPr>'
        '<w:tcW w:w="3200" w:type="dxa"/>'
        '<w:shd w:val="clear" w:color="auto" w:fill="F3F5F8"/>'
        '<w:tcMar><w:top w:w="80" w:type="dxa"/><w:bottom w:w="80" w:type="dxa"/><w:left w:w="120" w:type="dxa"/><w:right w:w="120" w:type="dxa"/></w:tcMar>'
        '</w:tcPr>'
        '${_rtlParagraph(label, sizeHalfPts: 22, bold: true, colorHex: '0F2942', spaceBefore: 0, spaceAfter: 0)}'
        '</w:tc>'
        '<w:tc>'
        '<w:tcPr>'
        '<w:tcW w:w="6400" w:type="dxa"/>'
        '<w:tcMar><w:top w:w="80" w:type="dxa"/><w:bottom w:w="80" w:type="dxa"/><w:left w:w="120" w:type="dxa"/><w:right w:w="120" w:type="dxa"/></w:tcMar>'
        '</w:tcPr>'
        '${_rtlParagraph(value.trim().isEmpty ? '....................' : value.trim(), sizeHalfPts: 24, bold: label == 'اسم الموكل' || label == 'الرقم القومي', spaceBefore: 0, spaceAfter: 0)}'
        '</w:tc>'
        '</w:tr>';
  }

  static String _buildDocumentXml(PoaDocumentData data) {
    final buf = StringBuffer();

    // Firm header
    buf.write(_rtlParagraph(
      data.firm.officeName,
      align: 'center',
      sizeHalfPts: 32,
      bold: true,
      colorHex: '0F2942',
      spaceBefore: 0,
      spaceAfter: 40,
    ));

    if (data.firm.leadLawyer.trim().isNotEmpty) {
      buf.write(_rtlParagraph(
        data.firm.leadLawyer.trim(),
        align: 'center',
        sizeHalfPts: 22,
        colorHex: '52606D',
        spaceBefore: 0,
        spaceAfter: 40,
      ));
    }

    final subHeaderParts = <String>[
      if (data.firm.officeAddress.trim().isNotEmpty)
        data.firm.officeAddress.trim(),
      if (data.firm.officePhone.trim().isNotEmpty)
        'هاتف: ${data.firm.officePhone.trim()}',
      'التاريخ: ${data.formattedDate}',
    ];
    buf.write(_rtlParagraph(
      subHeaderParts.join('  |  '),
      align: 'center',
      sizeHalfPts: 20,
      colorHex: '52606D',
      spaceBefore: 0,
      spaceAfter: 160,
      bottomBorderColor: 'B8860B',
    ));

    // Title Banner
    buf.write(_rtlParagraph(
      data.title,
      align: 'center',
      sizeHalfPts: 34,
      bold: true,
      colorHex: 'FFFFFF',
      shadingFill: '0F2942',
      spaceBefore: 120,
      spaceAfter: 200,
    ));

    // Section 1: Client Info Table
    buf.write(_rtlParagraph(
      'أولاً: بيانات الموكل (وفقاً لبطاقة الرقم القومي)',
      sizeHalfPts: 26,
      bold: true,
      colorHex: '0F2942',
      spaceBefore: 100,
      spaceAfter: 80,
    ));

    buf.write('<w:tbl>');
    buf.write(
      '<w:tblPr>'
      '<w:bidiVisual/>'
      '<w:tblW w:w="9600" w:type="dxa"/>'
      '<w:tblBorders>'
      '<w:top w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>'
      '<w:left w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>'
      '<w:bottom w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>'
      '<w:right w:val="single" w:sz="6" w:space="0" w:color="CBD5E1"/>'
      '<w:insideH w:val="single" w:sz="4" w:space="0" w:color="E2E8F0"/>'
      '<w:insideV w:val="single" w:sz="4" w:space="0" w:color="E2E8F0"/>'
      '</w:tblBorders>'
      '</w:tblPr>',
    );
    buf.write(_tableRow('اسم الموكل', data.client.fullName));
    buf.write(_tableRow('الرقم القومي', data.client.nationalId));
    if (data.client.birthDate.isNotEmpty) {
      buf.write(_tableRow(
        'تاريخ الميلاد',
        '${data.client.birthDate}${data.client.age != null ? ' (${data.client.age} سنة)' : ''}',
      ));
    }
    if (data.client.gender.isNotEmpty || data.client.governorate.isNotEmpty) {
      buf.write(_tableRow(
        'النوع / محل الميلاد',
        [
          if (data.client.gender.isNotEmpty) data.client.gender,
          if (data.client.governorate.isNotEmpty)
            'محافظة ${data.client.governorate}',
        ].join(' — '),
      ));
    }
    if (data.client.address.isNotEmpty) {
      buf.write(_tableRow('العنوان', data.client.address));
    }
    if (data.client.profession.isNotEmpty) {
      buf.write(_tableRow('المهنة / الصفة', data.client.profession));
    }
    if (data.client.phone.isNotEmpty) {
      buf.write(_tableRow('الهاتف', data.client.phone));
    }
    if (data.client.extraSubject.isNotEmpty) {
      buf.write(_tableRow('الموضوع / رقم القضية', data.client.extraSubject));
    }
    buf.write('</w:tbl>');

    // Section 2: Lawyers
    buf.write(_rtlParagraph(
      'ثانياً: الموكل إليهم (السادة المحامون / الموظفون)',
      sizeHalfPts: 26,
      bold: true,
      colorHex: '0F2942',
      spaceBefore: 200,
      spaceAfter: 80,
    ));

    if (data.lawyers.isEmpty) {
      buf.write(_rtlParagraph('لم يتم تحديد محامين.', sizeHalfPts: 24));
    } else {
      for (var i = 0; i < data.lawyers.length; i++) {
        buf.write(_rtlParagraph(
          '${i + 1}- ${data.lawyers[i].formattedLine()}',
          sizeHalfPts: 24,
          shadingFill: 'F8FAFC',
          spaceBefore: 20,
          spaceAfter: 60,
        ));
      }
    }

    // Section 3: POA Text
    buf.write(_rtlParagraph(
      'ثالثاً: نص الوكالة',
      sizeHalfPts: 26,
      bold: true,
      colorHex: '0F2942',
      spaceBefore: 200,
      spaceAfter: 80,
    ));

    final paragraphs = data.renderedBody
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    for (final p in paragraphs) {
      buf.write(_rtlParagraph(
        p,
        align: 'both',
        sizeHalfPts: 26,
        spaceBefore: 40,
        spaceAfter: 120,
      ));
    }

    // Signature block
    buf.write(_rtlParagraph(
      'توقيع الموكل / البصمة: ......................................    |    التاريخ: ${data.formattedDate}',
      sizeHalfPts: 24,
      bold: true,
      colorHex: '0F2942',
      spaceBefore: 260,
      spaceAfter: 60,
      shadingFill: 'F3F5F8',
    ));
    buf.write(_rtlParagraph(
      'الاسم: ${data.client.fullName.isEmpty ? '........................' : data.client.fullName}    |    الرقم القومي: ${data.client.nationalId.isEmpty ? '........................' : data.client.nationalId}',
      sizeHalfPts: 22,
      colorHex: '334155',
      spaceBefore: 20,
      spaceAfter: 120,
    ));

    if (data.firm.footerNote.trim().isNotEmpty) {
      buf.write(_rtlParagraph(
        data.firm.footerNote.trim(),
        align: 'center',
        sizeHalfPts: 18,
        colorHex: '64748B',
        spaceBefore: 160,
        spaceAfter: 0,
      ));
    }

    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"
            xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <w:body>
    ${buf.toString()}
    <w:sectPr>
      <w:pgSz w:w="11906" w:h="16838"/>
      <w:pgMar w:top="1000" w:right="1000" w:bottom="1000" w:left="1000" w:header="720" w:footer="720" w:gutter="0"/>
      <w:bidi/>
    </w:sectPr>
  </w:body>
</w:document>''';
  }

  static const String _contentTypesXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
  <Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
  <Override PartName="/word/settings.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.settings+xml"/>
</Types>''';

  static const String _rootRelsXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>''';

  static const String _documentRelsXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/settings" Target="settings.xml"/>
</Relationships>''';

  static const String _stylesXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:docDefaults>
    <w:rPrDefault>
      <w:rPr>
        <w:rFonts w:ascii="Arial" w:hAnsi="Arial" w:cs="Traditional Arabic"/>
        <w:sz w:val="24"/>
        <w:szCs w:val="24"/>
        <w:lang w:val="en-US" w:bidi="ar-EG"/>
      </w:rPr>
    </w:rPrDefault>
    <w:pPrDefault>
      <w:pPr>
        <w:bidi/>
      </w:pPr>
    </w:pPrDefault>
  </w:docDefaults>
  <w:style w:type="paragraph" w:default="1" w:styleId="Normal">
    <w:name w:val="Normal"/>
    <w:pPr><w:bidi/></w:pPr>
  </w:style>
</w:styles>''';

  static const String _settingsXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:settings xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:defaultTabStop w:val="720"/>
  <w:characterSpacingControl w:val="doNotCompress"/>
</w:settings>''';
}

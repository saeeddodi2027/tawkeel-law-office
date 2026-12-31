import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'poa_renderer.dart';

class PdfExportService {
  static const PdfColor _navy = PdfColor.fromInt(0xFF0F2942);
  static const PdfColor _gold = PdfColor.fromInt(0xFFB8860B);
  static const PdfColor _softBg = PdfColor.fromInt(0xFFF7F8FA);
  static const PdfColor _border = PdfColor.fromInt(0xFFD5DCE4);
  static const PdfColor _muted = PdfColor.fromInt(0xFF52606D);

  static Future<Uint8List> buildPdfBytes(
    PoaDocumentData data, {
    pw.Font? regularFont,
    pw.Font? boldFont,
  }) async {
    final regular = regularFont ??
        pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
    final bold = boldFont ??
        pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Bold.ttf'));

    final pdf = pw.Document(
      title: data.title,
      author: data.firm.officeName,
      creator: 'تطبيق توكيلات المحاماة',
    );

    final theme = pw.ThemeData.withFont(
      base: regular,
      bold: bold,
    );

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.symmetric(horizontal: 28, vertical: 26),
          textDirection: pw.TextDirection.rtl,
          theme: theme,
        ),
        header: (context) {
          if (context.pageNumber > 1) {
            return pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 8),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: _border, width: 0.8),
                ),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    data.title,
                    style: pw.TextStyle(
                      font: bold,
                      fontSize: 10,
                      color: _navy,
                    ),
                  ),
                  pw.Text(
                    data.firm.officeName,
                    style: pw.TextStyle(
                      font: regular,
                      fontSize: 10,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            );
          }
          return pw.SizedBox.shrink();
        },
        footer: (context) {
          return pw.Container(
            padding: const pw.EdgeInsets.only(top: 8),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: _border, width: 0.8),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  data.firm.footerNote.trim().isEmpty
                      ? data.firm.officeName
                      : data.firm.footerNote.trim(),
                  style: pw.TextStyle(font: regular, fontSize: 9, color: _muted),
                ),
                pw.Text(
                  'صفحة ${context.pageNumber} من ${context.pagesCount}',
                  style: pw.TextStyle(font: regular, fontSize: 9, color: _muted),
                ),
              ],
            ),
          );
        },
        build: (context) {
          final clientRows = <_InfoItem>[
            _InfoItem('اسم الموكل', data.client.fullName),
            _InfoItem('الرقم القومي', data.client.nationalId),
            if (data.client.birthDate.isNotEmpty)
              _InfoItem(
                'تاريخ الميلاد',
                '${data.client.birthDate}${data.client.age != null ? ' (${data.client.age} سنة)' : ''}',
              ),
            if (data.client.gender.isNotEmpty ||
                data.client.governorate.isNotEmpty)
              _InfoItem(
                'النوع / محل الميلاد',
                [
                  if (data.client.gender.isNotEmpty) data.client.gender,
                  if (data.client.governorate.isNotEmpty)
                    'محافظة ${data.client.governorate}',
                ].join(' — '),
              ),
            if (data.client.address.isNotEmpty)
              _InfoItem('العنوان (محل الإقامة)', data.client.address),
            if (data.client.profession.isNotEmpty)
              _InfoItem('المهنة / الصفة', data.client.profession),
            if (data.client.phone.isNotEmpty)
              _InfoItem('رقم الهاتف', data.client.phone),
            if (data.client.extraSubject.isNotEmpty)
              _InfoItem('الموضوع / رقم القضية', data.client.extraSubject),
          ];

          final bodyParagraphs = data.renderedBody
              .split('\n')
              .map((p) => p.trim())
              .where((p) => p.isNotEmpty)
              .toList();

          return [
            // Firm Header
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 10),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: _gold, width: 2),
                ),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          data.firm.officeName,
                          style: pw.TextStyle(
                            font: bold,
                            fontSize: 15,
                            color: _navy,
                          ),
                        ),
                        if (data.firm.leadLawyer.trim().isNotEmpty)
                          pw.Padding(
                            padding: const pw.EdgeInsets.only(top: 2),
                            child: pw.Text(
                              data.firm.leadLawyer.trim(),
                              style: pw.TextStyle(
                                font: regular,
                                fontSize: 11,
                                color: _muted,
                              ),
                            ),
                          ),
                        if (data.firm.officeAddress.trim().isNotEmpty ||
                            data.firm.officePhone.trim().isNotEmpty)
                          pw.Padding(
                            padding: const pw.EdgeInsets.only(top: 2),
                            child: pw.Text(
                              [
                                if (data.firm.officeAddress.trim().isNotEmpty)
                                  data.firm.officeAddress.trim(),
                                if (data.firm.officePhone.trim().isNotEmpty)
                                  'هاتف: ${data.firm.officePhone.trim()}',
                              ].join('  |  '),
                              style: pw.TextStyle(
                                font: regular,
                                fontSize: 10,
                                color: _muted,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: pw.BoxDecoration(
                      color: _softBg,
                      borderRadius: pw.BorderRadius.circular(4),
                      border: pw.Border.all(color: _border, width: 0.8),
                    ),
                    child: pw.Text(
                      'التاريخ: ${data.formattedDate}',
                      style: pw.TextStyle(
                        font: bold,
                        fontSize: 10,
                        color: _navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 14),

            // Document Title Banner
            pw.Center(
              child: pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 8,
                ),
                decoration: pw.BoxDecoration(
                  color: _navy,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  data.title,
                  style: pw.TextStyle(
                    font: bold,
                    fontSize: 16,
                    color: PdfColors.white,
                  ),
                ),
              ),
            ),

            pw.SizedBox(height: 14),

            // Section 1: Client Info
            _sectionHeading('أولاً: بيانات الموكل (وفقاً لبطاقة الرقم القومي)', bold),
            pw.SizedBox(height: 6),
            pw.Table(
              border: pw.TableBorder.all(color: _border, width: 0.7),
              columnWidths: const {
                0: pw.FlexColumnWidth(2.6),
                1: pw.FlexColumnWidth(1.2),
              },
              children: clientRows.map((item) {
                return pw.TableRow(
                  children: [
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      child: pw.Text(
                        item.value.trim().isEmpty
                            ? '....................'
                            : item.value.trim(),
                        style: pw.TextStyle(
                          font: item.label == 'الرقم القومي' ||
                                  item.label == 'اسم الموكل'
                              ? bold
                              : regular,
                          fontSize: 11.5,
                          color: PdfColors.black,
                        ),
                      ),
                    ),
                    pw.Container(
                      color: _softBg,
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      child: pw.Text(
                        item.label,
                        style: pw.TextStyle(
                          font: bold,
                          fontSize: 11,
                          color: _navy,
                        ),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),

            pw.SizedBox(height: 12),

            // Section 2: Lawyers / Staff
            _sectionHeading(
              'ثانياً: الموكل إليهم (السادة المحامون / الموظفون)',
              bold,
            ),
            pw.SizedBox(height: 6),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: _softBg,
                border: pw.Border.all(color: _border, width: 0.8),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: data.lawyers.isEmpty
                  ? pw.Text(
                      'لم يتم تحديد محامين أو موظفين.',
                      style: pw.TextStyle(
                        font: regular,
                        fontSize: 11.5,
                        color: _muted,
                      ),
                    )
                  : pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: data.lawyers.asMap().entries.map((entry) {
                        return pw.Padding(
                          padding: const pw.EdgeInsets.only(bottom: 4),
                          child: pw.Text(
                            '${entry.key + 1}- ${entry.value.formattedLine()}',
                            style: pw.TextStyle(
                              font: regular,
                              fontSize: 11.5,
                              color: PdfColors.black,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
            ),

            pw.SizedBox(height: 14),

            // Section 3: POA Text
            _sectionHeading('ثالثاً: نص الوكالة', bold),
            pw.SizedBox(height: 6),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: _border, width: 0.8),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: bodyParagraphs.map((paragraph) {
                  return pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 8),
                    child: pw.Text(
                      paragraph,
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        font: regular,
                        fontSize: 12,
                        lineSpacing: 4.5,
                        color: PdfColors.black,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            pw.SizedBox(height: 20),

            // Signature Section
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: _softBg,
                border: pw.Border.all(color: _border, width: 0.8),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'توقيع الموكل / البصمة',
                        style: pw.TextStyle(
                          font: bold,
                          fontSize: 11.5,
                          color: _navy,
                        ),
                      ),
                      pw.SizedBox(height: 16),
                      pw.Text(
                        'الاسم: ${data.client.fullName.isEmpty ? '........................' : data.client.fullName}',
                        style: pw.TextStyle(font: regular, fontSize: 11),
                      ),
                      pw.Text(
                        'الرقم القومي: ${data.client.nationalId.isEmpty ? '........................' : data.client.nationalId}',
                        style: pw.TextStyle(font: regular, fontSize: 11),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        'التاريخ',
                        style: pw.TextStyle(
                          font: bold,
                          fontSize: 11.5,
                          color: _navy,
                        ),
                      ),
                      pw.SizedBox(height: 18),
                      pw.Text(
                        data.formattedDate,
                        style: pw.TextStyle(font: bold, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _sectionHeading(String text, pw.Font boldFont) {
    return pw.Row(
      children: [
        pw.Container(
          width: 4,
          height: 15,
          color: _gold,
        ),
        pw.SizedBox(width: 6),
        pw.Text(
          text,
          style: pw.TextStyle(
            font: boldFont,
            fontSize: 13,
            color: _navy,
          ),
        ),
      ],
    );
  }

  static Future<File> savePdfToTemp(PoaDocumentData data) async {
    final bytes = await buildPdfBytes(data);
    final dir = await getTemporaryDirectory();
    final safeId = data.client.nationalId.isEmpty
        ? 'client'
        : data.client.nationalId.replaceAll(RegExp(r'[^0-9]'), '');
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/tawkeel_${safeId}_$stamp.pdf');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  static Future<void> sharePdf(PoaDocumentData data) async {
    final file = await savePdfToTemp(data);
    final clientLabel =
        data.client.fullName.trim().isEmpty ? 'موكل' : data.client.fullName.trim();
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: '${data.title} - $clientLabel',
        text: '${data.title}\nالموكل: $clientLabel\nالرقم القومي: ${data.client.nationalId}',
      ),
    );
  }
}

class _InfoItem {
  final String label;
  final String value;
  const _InfoItem(this.label, this.value);
}

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../services/docx_export_service.dart';
import '../services/pdf_export_service.dart';
import '../services/poa_renderer.dart';

class PdfPreviewScreen extends StatelessWidget {
  final PoaDocumentData documentData;

  const PdfPreviewScreen({
    super.key,
    required this.documentData,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('معاينة وطباعة التوكيل'),
        actions: [
          IconButton(
            tooltip: 'مشاركة PDF عبر واتساب',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () async {
              try {
                await PdfExportService.sharePdf(documentData);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('تعذر مشاركة ملف PDF: $e')),
                  );
                }
              }
            },
          ),
          IconButton(
            tooltip: 'مشاركة Word (.docx)',
            icon: const Icon(Icons.description_outlined),
            onPressed: () async {
              try {
                await DocxExportService.shareDocx(documentData);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('تعذر مشاركة ملف Word: $e')),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: PdfPreview(
        build: (format) => PdfExportService.buildPdfBytes(documentData),
        canChangeOrientation: false,
        canChangePageFormat: false,
        allowPrinting: true,
        allowSharing: true,
        pdfFileName:
            'tawkeel_${documentData.client.nationalId.isEmpty ? 'client' : documentData.client.nationalId}.pdf',
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/client_info.dart';
import '../models/poa_record.dart';
import '../services/docx_export_service.dart';
import '../services/pdf_export_service.dart';
import '../services/poa_renderer.dart';
import 'pdf_preview_screen.dart';

class HistoryScreen extends StatefulWidget {
  final List<PoaRecord> records;
  final ValueChanged<String> onDeleteRecord;
  final void Function(ClientInfo client, String templateId) onReuseRecord;

  const HistoryScreen({
    super.key,
    required this.records,
    required this.onDeleteRecord,
    required this.onReuseRecord,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  PoaDocumentData _toDocumentData(PoaRecord r) {
    return PoaDocumentData(
      title: r.templateTitle,
      formattedDate: DateFormat('yyyy/MM/dd').format(r.createdAt),
      firm: r.firm,
      client: r.client,
      lawyers: r.lawyers,
      renderedBody: r.renderedBody,
      templateUsedPlaceholders: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = widget.records.where((r) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return r.client.fullName.toLowerCase().contains(q) ||
          r.client.nationalId.contains(q) ||
          r.templateTitle.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('سجل التوكيلات (${widget.records.length})'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: 'ابحثي باسم الموكل أو الرقم القومي...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.history_edu_outlined,
                            size: 54,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            widget.records.isEmpty
                                ? 'لا توجد توكيلات محفوظة بعد'
                                : 'لا توجد نتائج مطابقة للبحث',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.records.isEmpty
                                ? 'سيتم حفظ كل توكيل تقومين بتصديره تلقائياً هنا للرجوع إليه في أي وقت.'
                                : 'جربي البحث باسم آخر أو بالرقم القومي.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, idx) {
                      final rec = filtered[idx];
                      final dateStr = DateFormat('yyyy/MM/dd – hh:mm a')
                          .format(rec.createdAt);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      rec.client.fullName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'حذف من السجل',
                                    icon: Icon(
                                      Icons.delete_outline,
                                      color: Colors.red.shade700,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        widget.onDeleteRecord(rec.id),
                                  ),
                                ],
                              ),
                              Text(
                                'الرقم القومي: ${rec.client.nationalId}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.primary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${rec.templateTitle}  •  $dateStr',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              const Divider(height: 16),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      final doc = _toDocumentData(rec);
                                      PdfExportService.sharePdf(doc);
                                    },
                                    icon: const Icon(
                                      Icons.picture_as_pdf_outlined,
                                      size: 17,
                                    ),
                                    label: const Text('PDF'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      final doc = _toDocumentData(rec);
                                      DocxExportService.shareDocx(doc);
                                    },
                                    icon: const Icon(
                                      Icons.description_outlined,
                                      size: 17,
                                    ),
                                    label: const Text('Word'),
                                  ),
                                  TextButton.icon(
                                    onPressed: () {
                                      final doc = _toDocumentData(rec);
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => PdfPreviewScreen(
                                            documentData: doc,
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.visibility_outlined,
                                      size: 17,
                                    ),
                                    label: const Text('معاينة'),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => widget.onReuseRecord(
                                      rec.client,
                                      rec.templateId,
                                    ),
                                    icon: const Icon(
                                      Icons.replay_outlined,
                                      size: 17,
                                    ),
                                    label: const Text('إعادة استخدام'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../models/client_info.dart';
import '../models/firm_settings.dart';
import '../models/lawyer_member.dart';
import '../models/poa_record.dart';
import '../models/poa_template.dart';
import '../services/docx_export_service.dart';
import '../services/egypt_national_id_parser.dart';
import '../services/ocr_service.dart';
import '../services/pdf_export_service.dart';
import '../services/poa_renderer.dart';
import 'pdf_preview_screen.dart';

class CreatePoaScreen extends StatefulWidget {
  final FirmSettings firmSettings;
  final List<LawyerMember> lawyers;
  final List<PoaTemplate> templates;
  final ClientInfo? prefillClient;
  final String? prefillTemplateId;
  final VoidCallback onPrefillConsumed;
  final VoidCallback onGoToStaffTab;
  final VoidCallback onGoToTemplatesTab;
  final ValueChanged<PoaRecord> onRecordCreated;

  const CreatePoaScreen({
    super.key,
    required this.firmSettings,
    required this.lawyers,
    required this.templates,
    required this.prefillClient,
    required this.prefillTemplateId,
    required this.onPrefillConsumed,
    required this.onGoToStaffTab,
    required this.onGoToTemplatesTab,
    required this.onRecordCreated,
  });

  @override
  State<CreatePoaScreen> createState() => _CreatePoaScreenState();
}

class _CreatePoaScreenState extends State<CreatePoaScreen> {
  final _nameCtrl = TextEditingController();
  final _nationalIdCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _professionCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _extraSubjectCtrl = TextEditingController();

  final _ocrService = OcrService();

  String? _selectedTemplateId;
  final Set<String> _excludedLawyerIds = <String>{};
  NationalIdParseResult? _idParseResult;
  bool _isScanning = false;
  bool _isExporting = false;
  bool _showExtraFields = false;
  bool _showLivePreview = false;

  @override
  void initState() {
    super.initState();
    _syncDefaultTemplate();
    _nationalIdCtrl.addListener(_onNationalIdChanged);
    _nameCtrl.addListener(_refreshPreview);
    _addressCtrl.addListener(_refreshPreview);
    _professionCtrl.addListener(_refreshPreview);
    _phoneCtrl.addListener(_refreshPreview);
    _extraSubjectCtrl.addListener(_refreshPreview);
  }

  @override
  void didUpdateWidget(covariant CreatePoaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.templates.any((t) => t.id == _selectedTemplateId)) {
      _syncDefaultTemplate();
    }
    if (widget.prefillClient != null) {
      final c = widget.prefillClient!;
      _nameCtrl.text = c.fullName;
      _nationalIdCtrl.text = c.nationalId;
      _addressCtrl.text = c.address;
      _professionCtrl.text = c.profession;
      _phoneCtrl.text = c.phone;
      _extraSubjectCtrl.text = c.extraSubject;
      if (c.profession.isNotEmpty ||
          c.phone.isNotEmpty ||
          c.extraSubject.isNotEmpty) {
        _showExtraFields = true;
      }
      if (widget.prefillTemplateId != null &&
          widget.templates.any((t) => t.id == widget.prefillTemplateId)) {
        _selectedTemplateId = widget.prefillTemplateId;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onPrefillConsumed();
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _nationalIdCtrl.dispose();
    _addressCtrl.dispose();
    _professionCtrl.dispose();
    _phoneCtrl.dispose();
    _extraSubjectCtrl.dispose();
    super.dispose();
  }

  void _syncDefaultTemplate() {
    if (widget.templates.isEmpty) {
      _selectedTemplateId = null;
      return;
    }
    final def = widget.templates.firstWhere(
      (t) => t.isDefault,
      orElse: () => widget.templates.first,
    );
    _selectedTemplateId = def.id;
  }

  void _refreshPreview() {
    if (_showLivePreview && mounted) {
      setState(() {});
    }
  }

  void _onNationalIdChanged() {
    final digits = EgyptNationalIdParser.digitsOnly(_nationalIdCtrl.text);
    setState(() {
      if (digits.isEmpty) {
        _idParseResult = null;
      } else {
        _idParseResult = EgyptNationalIdParser.parse(digits);
      }
    });
  }

  PoaTemplate get _currentTemplate {
    return widget.templates.firstWhere(
      (t) => t.id == _selectedTemplateId,
      orElse: () => widget.templates.first,
    );
  }

  List<LawyerMember> get _selectedLawyers {
    return widget.lawyers
        .where((l) => l.isActive && !_excludedLawyerIds.contains(l.id))
        .toList();
  }

  ClientInfo _buildClientInfo() {
    final cleanId = EgyptNationalIdParser.digitsOnly(_nationalIdCtrl.text);
    final parsed = cleanId.isNotEmpty
        ? EgyptNationalIdParser.parse(cleanId)
        : null;
    return ClientInfo(
      fullName: _nameCtrl.text.trim(),
      nationalId: cleanId,
      address: _addressCtrl.text.trim(),
      profession: _professionCtrl.text.trim(),
      phone: EgyptNationalIdParser.normalizeDigits(_phoneCtrl.text.trim()),
      birthDate: parsed != null && parsed.isValid ? parsed.birthDateFormatted : '',
      age: parsed != null && parsed.isValid ? parsed.age : null,
      gender: parsed != null && parsed.isValid ? parsed.gender : '',
      governorate: parsed != null && parsed.isValid ? parsed.governorate : '',
      extraSubject: _extraSubjectCtrl.text.trim(),
    );
  }

  PoaDocumentData _buildDocumentData() {
    return PoaRenderer.render(
      firm: widget.firmSettings,
      client: _buildClientInfo(),
      lawyers: _selectedLawyers,
      template: _currentTemplate,
    );
  }

  void _clearClientOnly() {
    _nameCtrl.clear();
    _nationalIdCtrl.clear();
    _addressCtrl.clear();
    _professionCtrl.clear();
    _phoneCtrl.clear();
    _extraSubjectCtrl.clear();
    setState(() {
      _idParseResult = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم مسح بيانات الموكل — الموظفون ونص الوكالة ثابتون كما هم'),
      ),
    );
  }

  bool _validateBeforeExport() {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال اسم الموكل أولاً')),
      );
      return false;
    }
    final cleanId = EgyptNationalIdParser.digitsOnly(_nationalIdCtrl.text);
    if (cleanId.length != 14) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى إدخال الرقم القومي المكون من 14 رقماً'),
        ),
      );
      return false;
    }
    if (_selectedLawyers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى اختيار محامٍ أو موظف واحد على الأقل من المكتب'),
        ),
      );
      return false;
    }
    return true;
  }

  void _saveRecordToHistory(PoaDocumentData doc) {
    final record = PoaRecord(
      id: 'poa_${DateTime.now().millisecondsSinceEpoch}',
      createdAt: DateTime.now(),
      templateId: _currentTemplate.id,
      templateTitle: _currentTemplate.title,
      client: doc.client,
      lawyers: doc.lawyers,
      firm: doc.firm,
      renderedBody: doc.renderedBody,
    );
    widget.onRecordCreated(record);
  }

  Future<void> _scanId(ImageSource source) async {
    setState(() => _isScanning = true);
    try {
      final outcome = await _ocrService.scanEgyptianId(source);
      if (!mounted) return;
      if (outcome == null) {
        setState(() => _isScanning = false);
        return;
      }
      setState(() => _isScanning = false);
      await _showOcrReviewSheet(outcome);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isScanning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر مسح البطاقة: $e')),
      );
    }
  }

  Future<void> _showOcrReviewSheet(OcrScanOutcome outcome) async {
    final ext = outcome.extraction;
    final idCtrl = TextEditingController(text: ext.nationalId ?? '');
    final nameCtrl = TextEditingController(text: ext.suggestedName ?? '');
    final addrCtrl = TextEditingController(text: ext.suggestedAddress ?? '');

    final apply = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final parsed = EgyptNationalIdParser.parse(idCtrl.text);
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.document_scanner_outlined,
                          color: Theme.of(ctx).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'نتائج قراءة البطاقة (OCR)',
                            style: Theme.of(ctx)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const Divider(),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        File(outcome.imagePath),
                        height: 140,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: idCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 14,
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        labelText: 'الرقم القومي المستخرج',
                        counterText: '',
                        prefixIcon: const Icon(Icons.credit_card),
                        suffixIcon: Icon(
                          parsed.isValid
                              ? Icons.check_circle
                              : Icons.warning_amber_rounded,
                          color: parsed.isValid ? Colors.green : Colors.orange,
                        ),
                      ),
                    ),
                    if (parsed.isValid)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'تاريخ الميلاد: ${parsed.birthDateFormatted} • ${parsed.gender} • ${parsed.governorate}',
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'الاسم المقترح',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: addrCtrl,
                      decoration: const InputDecoration(
                        labelText: 'العنوان المقترح',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                    if (ext.candidateLines.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        'الأسطر المقروءة من البطاقة (اضغطي لاختيارها كاسم أو عنوان):',
                        style: Theme.of(ctx)
                            .textTheme
                            .bodySmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      ...ext.candidateLines.take(6).map((line) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  line,
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                              TextButton(
                                onPressed: () =>
                                    setModalState(() => nameCtrl.text = line),
                                child: const Text('اسم', style: TextStyle(fontSize: 12)),
                              ),
                              TextButton(
                                onPressed: () =>
                                    setModalState(() => addrCtrl.text = line),
                                child: const Text('عنوان', style: TextStyle(fontSize: 12)),
                              ),
                            ],
                          ),
                        );
                      }),
                    ] else ...[
                      const SizedBox(height: 10),
                      Text(
                        'ملاحظة: إذا كانت الإضاءة غير واضحة للغة العربية في البطاقة، يمكنك تعديل أو كتابة الاسم والعنوان يدوياً هنا.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () => Navigator.pop(ctx, true),
                      icon: const Icon(Icons.check),
                      label: const Text('تطبيق البيانات على التوكيل'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (apply == true && mounted) {
      setState(() {
        if (idCtrl.text.trim().isNotEmpty) {
          _nationalIdCtrl.text =
              EgyptNationalIdParser.digitsOnly(idCtrl.text);
        }
        if (nameCtrl.text.trim().isNotEmpty) {
          _nameCtrl.text = nameCtrl.text.trim();
        }
        if (addrCtrl.text.trim().isNotEmpty) {
          _addressCtrl.text = addrCtrl.text.trim();
        }
      });
    }
  }

  Future<void> _exportPdf() async {
    if (!_validateBeforeExport()) return;
    setState(() => _isExporting = true);
    try {
      final doc = _buildDocumentData();
      _saveRecordToHistory(doc);
      await PdfExportService.sharePdf(doc);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء تصدير PDF: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportDocx() async {
    if (!_validateBeforeExport()) return;
    setState(() => _isExporting = true);
    try {
      final doc = _buildDocumentData();
      _saveRecordToHistory(doc);
      await DocxExportService.shareDocx(doc);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء تصدير Word: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _openPdfPreview() {
    if (!_validateBeforeExport()) return;
    final doc = _buildDocumentData();
    _saveRecordToHistory(doc);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfPreviewScreen(documentData: doc),
      ),
    );
  }

  Future<void> _copyOrShareText({required bool share}) async {
    if (!_validateBeforeExport()) return;
    final doc = _buildDocumentData();
    final text = doc.toPlainText();
    if (share) {
      _saveRecordToHistory(doc);
      await SharePlus.instance.share(
        ShareParams(text: text, subject: doc.title),
      );
    } else {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم نسخ نص التوكيل بالكامل للحافظة')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeLawyers = widget.lawyers.where((l) => l.isActive).toList();
    final templateUsesSpecialSubject =
        widget.templates.isNotEmpty &&
        _currentTemplate.body.contains('{{موضوع_خاص}}');

    return Scaffold(
      appBar: AppBar(
        title: const Text('إنشاء توكيل جديد'),
        actions: [
          IconButton(
            tooltip: 'مسح بيانات الموكل فقط',
            icon: const Icon(Icons.cleaning_services_outlined),
            onPressed: _clearClientOnly,
          ),
        ],
      ),
      body: widget.templates.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                // 1. Template Selector (Fixed Text)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.article_outlined,
                              color: theme.colorScheme.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            const Expanded(
                              child: Text(
                                'صيغة التوكيل (نص ثابت)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: widget.onGoToTemplatesTab,
                              child: const Text('تعديل الصيغ'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedTemplateId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.gavel_outlined),
                          ),
                          items: widget.templates.map((tpl) {
                            return DropdownMenuItem<String>(
                              value: tpl.id,
                              child: Text(
                                '${tpl.title} (${tpl.category})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedTemplateId = val);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // 2. Client Details (Variable per National ID)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.badge_outlined,
                              color: theme.colorScheme.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            const Expanded(
                              child: Text(
                                'بيانات الموكل (وفقاً للرقم القومي)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _clearClientOnly,
                              icon: const Icon(Icons.refresh, size: 17),
                              label: const Text('موكل جديد'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // OCR Scan Buttons
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: theme.colorScheme.primary
                                  .withValues(alpha: 0.18),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.document_scanner_outlined,
                                    size: 18,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  const Expanded(
                                    child: Text(
                                      'مسح بطاقة الرقم القومي بالذكاء البصري (OCR)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (_isScanning)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      Text('جاري قراءة بيانات البطاقة...'),
                                    ],
                                  ),
                                )
                              else
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () =>
                                            _scanId(ImageSource.camera),
                                        icon: const Icon(
                                          Icons.camera_alt_outlined,
                                          size: 18,
                                        ),
                                        label: const Text('تصوير البطاقة'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () =>
                                            _scanId(ImageSource.gallery),
                                        icon: const Icon(
                                          Icons.photo_library_outlined,
                                          size: 18,
                                        ),
                                        label: const Text('من المعرض'),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),

                        // National ID Input
                        TextField(
                          controller: _nationalIdCtrl,
                          keyboardType: TextInputType.number,
                          maxLength: 14,
                          decoration: InputDecoration(
                            labelText: 'الرقم القومي (14 رقماً) *',
                            hintText: 'مثال: 28808150101234',
                            prefixIcon: const Icon(Icons.numbers),
                            counterText:
                                '${EgyptNationalIdParser.digitsOnly(_nationalIdCtrl.text).length} / 14',
                            suffixIcon: _idParseResult == null
                                ? null
                                : Icon(
                                    _idParseResult!.isValid
                                        ? Icons.verified
                                        : Icons.error_outline,
                                    color: _idParseResult!.isValid
                                        ? Colors.green.shade700
                                        : Colors.red.shade700,
                                  ),
                          ),
                        ),

                        if (_idParseResult != null) ...[
                          const SizedBox(height: 6),
                          if (_idParseResult!.isValid)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.green.shade200,
                                ),
                              ),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _ExtractedPill(
                                    icon: Icons.cake_outlined,
                                    text:
                                        'الميلاد: ${_idParseResult!.birthDateFormatted}',
                                  ),
                                  _ExtractedPill(
                                    icon: Icons.timelapse,
                                    text: 'السن: ${_idParseResult!.age} سنة',
                                  ),
                                  _ExtractedPill(
                                    icon: Icons.wc,
                                    text: _idParseResult!.gender,
                                  ),
                                  _ExtractedPill(
                                    icon: Icons.map_outlined,
                                    text:
                                        'محافظة: ${_idParseResult!.governorate}',
                                  ),
                                ],
                              ),
                            )
                          else
                            Text(
                              _idParseResult!.errorMessage ?? '',
                              style: TextStyle(
                                color: Colors.red.shade700,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        ],

                        const SizedBox(height: 12),

                        TextField(
                          controller: _nameCtrl,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'اسم الموكل بالكامل *',
                            hintText: 'الاسم رباعي كما بالبطاقة',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _addressCtrl,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'العنوان (محل الإقامة)',
                            hintText: 'العنوان المثبت ببطاقة الرقم القومي',
                            prefixIcon: Icon(Icons.home_outlined),
                          ),
                        ),

                        if (templateUsesSpecialSubject) ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: _extraSubjectCtrl,
                            decoration: const InputDecoration(
                              labelText: 'موضوع التوكيل الخاص / رقم القضية',
                              hintText: 'مثال: الدعوى رقم ... لسنة ...',
                              prefixIcon: Icon(Icons.topic_outlined),
                            ),
                          ),
                        ],

                        const SizedBox(height: 6),
                        TextButton.icon(
                          onPressed: () => setState(
                            () => _showExtraFields = !_showExtraFields,
                          ),
                          icon: Icon(
                            _showExtraFields
                                ? Icons.keyboard_arrow_up
                                : Icons.keyboard_arrow_down,
                          ),
                          label: Text(
                            _showExtraFields
                                ? 'إخفاء الحقول الإضافية'
                                : 'حقول إضافية (المهنة، الهاتف، رقم القضية)',
                          ),
                        ),

                        if (_showExtraFields) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _professionCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'المهنة / الصفة',
                                    prefixIcon: Icon(Icons.work_outline),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _phoneCtrl,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    labelText: 'رقم الهاتف',
                                    prefixIcon: Icon(Icons.phone_outlined),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (!templateUsesSpecialSubject) ...[
                            const SizedBox(height: 10),
                            TextField(
                              controller: _extraSubjectCtrl,
                              decoration: const InputDecoration(
                                labelText: 'ملاحظات / رقم القضية (اختياري)',
                                prefixIcon: Icon(Icons.topic_outlined),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // 3. Fixed Staff / Lawyers Section
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.groups_outlined,
                              color: theme.colorScheme.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'الموكل إليهم (بيانات ثابتة - ${_selectedLawyers.length})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: widget.onGoToStaffTab,
                              child: const Text('تعديل الموظفين'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (activeLawyers.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.amber.shade200),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.info_outline,
                                    color: Colors.amber),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'لا يوجد محامون مفعّلون حالياً. أضيفيهم من تبويب الموظفين.',
                                    style: TextStyle(fontSize: 12.5),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: activeLawyers.map((lawyer) {
                              final selected =
                                  !_excludedLawyerIds.contains(lawyer.id);
                              return FilterChip(
                                selected: selected,
                                label: Text(lawyer.name),
                                avatar: Icon(
                                  selected
                                      ? Icons.check_circle
                                      : Icons.circle_outlined,
                                  size: 16,
                                ),
                                onSelected: (val) {
                                  setState(() {
                                    if (val) {
                                      _excludedLawyerIds.remove(lawyer.id);
                                    } else {
                                      _excludedLawyerIds.add(lawyer.id);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // 4. Live Preview Toggle
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          Icons.visibility_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        title: const Text(
                          'معاينة نص التوكيل النهائي',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        trailing: Icon(
                          _showLivePreview
                              ? Icons.expand_less
                              : Icons.expand_more,
                        ),
                        onTap: () => setState(
                          () => _showLivePreview = !_showLivePreview,
                        ),
                      ),
                      if (_showLivePreview) ...[
                        const Divider(height: 1),
                        Container(
                          width: double.infinity,
                          color: const Color(0xFFFAF9F6),
                          padding: const EdgeInsets.all(14),
                          child: SelectableText(
                            _buildDocumentData().toPlainText(),
                            style: const TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 14.5,
                              height: 1.7,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 5. Export & Share Action Panel
                if (_isExporting)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else ...[
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: _exportPdf,
                          icon: const Icon(Icons.picture_as_pdf),
                          label: const Text('تصدير PDF / واتساب'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: _exportDocx,
                          icon: const Icon(Icons.description),
                          label: const Text('تصدير Word / واتساب'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _openPdfPreview,
                          icon: const Icon(Icons.print_outlined),
                          label: const Text('معاينة وطباعة PDF'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _copyOrShareText(share: false),
                          icon: const Icon(Icons.copy_all_outlined),
                          label: const Text('نسخ النص'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => _copyOrShareText(share: true),
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('مشاركة النص مباشرة عبر واتساب'),
                  ),
                ],
              ],
            ),
    );
  }
}

class _ExtractedPill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _ExtractedPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.green.shade800),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.green.shade900,
            ),
          ),
        ],
      ),
    );
  }
}

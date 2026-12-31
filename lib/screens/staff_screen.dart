import 'package:flutter/material.dart';

import '../models/firm_settings.dart';
import '../models/lawyer_member.dart';
import '../services/egypt_national_id_parser.dart';

class StaffScreen extends StatefulWidget {
  final FirmSettings firmSettings;
  final List<LawyerMember> lawyers;
  final ValueChanged<FirmSettings> onSaveFirmSettings;
  final ValueChanged<List<LawyerMember>> onSaveLawyers;

  const StaffScreen({
    super.key,
    required this.firmSettings,
    required this.lawyers,
    required this.onSaveFirmSettings,
    required this.onSaveLawyers,
  });

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  late final TextEditingController _officeNameCtrl;
  late final TextEditingController _leadLawyerCtrl;
  late final TextEditingController _officeAddressCtrl;
  late final TextEditingController _officePhoneCtrl;
  late final TextEditingController _footerNoteCtrl;
  bool _firmExpanded = false;

  @override
  void initState() {
    super.initState();
    _officeNameCtrl =
        TextEditingController(text: widget.firmSettings.officeName);
    _leadLawyerCtrl =
        TextEditingController(text: widget.firmSettings.leadLawyer);
    _officeAddressCtrl =
        TextEditingController(text: widget.firmSettings.officeAddress);
    _officePhoneCtrl =
        TextEditingController(text: widget.firmSettings.officePhone);
    _footerNoteCtrl =
        TextEditingController(text: widget.firmSettings.footerNote);
  }

  @override
  void didUpdateWidget(covariant StaffScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.firmSettings != widget.firmSettings) {
      _officeNameCtrl.text = widget.firmSettings.officeName;
      _leadLawyerCtrl.text = widget.firmSettings.leadLawyer;
      _officeAddressCtrl.text = widget.firmSettings.officeAddress;
      _officePhoneCtrl.text = widget.firmSettings.officePhone;
      _footerNoteCtrl.text = widget.firmSettings.footerNote;
    }
  }

  @override
  void dispose() {
    _officeNameCtrl.dispose();
    _leadLawyerCtrl.dispose();
    _officeAddressCtrl.dispose();
    _officePhoneCtrl.dispose();
    _footerNoteCtrl.dispose();
    super.dispose();
  }

  void _saveFirm() {
    final updated = FirmSettings(
      officeName: _officeNameCtrl.text.trim().isEmpty
          ? 'مكتب المحاماة والاستشارات القانونية'
          : _officeNameCtrl.text.trim(),
      leadLawyer: _leadLawyerCtrl.text.trim(),
      officeAddress: _officeAddressCtrl.text.trim(),
      officePhone: _officePhoneCtrl.text.trim(),
      footerNote: _footerNoteCtrl.text.trim(),
    );
    widget.onSaveFirmSettings(updated);
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم حفظ بيانات المكتب بنجاح')),
    );
  }

  Future<void> _openLawyerEditor({LawyerMember? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final roleCtrl = TextEditingController(
      text: existing?.roleTitle ?? 'محامٍ بالاستئناف العالي ومجلس الدولة',
    );
    final barCtrl =
        TextEditingController(text: existing?.barCardNumber ?? '');
    final nidCtrl = TextEditingController(text: existing?.nationalId ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    var isActive = existing?.isActive ?? true;

    const quickRoles = [
      'محامٍ بالنقض والدستورية العليا',
      'محامٍ بالاستئناف العالي ومجلس الدولة',
      'محامٍ بالمحاكم الابتدائية',
      'محامٍ تحت التمرين',
      'موظف / إداري بالمكتب',
    ];

    final formKey = GlobalKey<FormState>();

    final result = await showModalBottomSheet<LawyerMember>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(
                            existing == null
                                ? Icons.person_add_alt_1
                                : Icons.edit_outlined,
                            color: Theme.of(ctx).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              existing == null
                                  ? 'إضافة محامٍ أو موظف جديد'
                                  : 'تعديل بيانات المحامي / الموظف',
                              style: Theme.of(ctx)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const Divider(),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'الاسم الكامل *',
                          hintText: 'مثال: أ. محمد أحمد علي',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        validator: (val) => (val == null || val.trim().isEmpty)
                            ? 'يرجى كتابة الاسم'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: roleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'الصفة / درجة القيد',
                          hintText: 'مثال: محامٍ بالاستئناف العالي ومجلس الدولة',
                          prefixIcon: Icon(Icons.gavel_outlined),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: quickRoles.map((role) {
                          return ActionChip(
                            label: Text(role, style: const TextStyle(fontSize: 12)),
                            onPressed: () {
                              setModalState(() {
                                roleCtrl.text = role;
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: barCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'رقم الكارنيه / القيد',
                                hintText: 'اختياري',
                                prefixIcon: Icon(Icons.credit_card_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: nidCtrl,
                              keyboardType: TextInputType.number,
                              maxLength: 14,
                              decoration: const InputDecoration(
                                labelText: 'الرقم القومي',
                                hintText: 'اختياري',
                                counterText: '',
                                prefixIcon: Icon(Icons.numbers),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: addressCtrl,
                        decoration: const InputDecoration(
                          labelText: 'العنوان / المقر',
                          hintText: 'اختياري (مثال: مقر المكتب الرئيسي)',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('مُدرج تلقائياً في التوكيلات الجديدة'),
                        value: isActive,
                        onChanged: (v) => setModalState(() => isActive = v),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () {
                          if (!formKey.currentState!.validate()) return;
                          final cleanNid = EgyptNationalIdParser.digitsOnly(
                            nidCtrl.text,
                          );
                          final member = LawyerMember(
                            id: existing?.id ??
                                'lawyer_${DateTime.now().millisecondsSinceEpoch}',
                            name: nameCtrl.text.trim(),
                            roleTitle: roleCtrl.text.trim(),
                            barCardNumber: EgyptNationalIdParser.normalizeDigits(
                              barCtrl.text.trim(),
                            ),
                            nationalId: cleanNid,
                            address: addressCtrl.text.trim(),
                            isActive: isActive,
                          );
                          Navigator.pop(ctx, member);
                        },
                        icon: const Icon(Icons.save_outlined),
                        label: Text(existing == null ? 'إضافة للقائمة الثابتة' : 'حفظ التعديل'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (result == null) return;

    final updated = List<LawyerMember>.from(widget.lawyers);
    final idx = updated.indexWhere((e) => e.id == result.id);
    if (idx >= 0) {
      updated[idx] = result;
    } else {
      updated.add(result);
    }
    widget.onSaveLawyers(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'تمت إضافة ${result.name} بنجاح'
                : 'تم تحديث بيانات ${result.name}',
          ),
        ),
      );
    }
  }

  Future<void> _deleteLawyer(LawyerMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف من القائمة'),
        content: Text('هل تريدين حذف "${member.name}" من بيانات المكتب الثابتة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final updated = widget.lawyers.where((e) => e.id != member.id).toList();
    widget.onSaveLawyers(updated);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('الموظفون وبيانات المكتب'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openLawyerEditor(),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('إضافة محامٍ / موظف'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
        children: [
          // Firm Settings Card
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        theme.colorScheme.primary.withValues(alpha: 0.1),
                    child: Icon(
                      Icons.account_balance_outlined,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  title: const Text(
                    'بيانات المكتب الثابتة (الترويسة)',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    widget.firmSettings.officeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    icon: Icon(
                      _firmExpanded ? Icons.expand_less : Icons.expand_more,
                    ),
                    onPressed: () =>
                        setState(() => _firmExpanded = !_firmExpanded),
                  ),
                  onTap: () => setState(() => _firmExpanded = !_firmExpanded),
                ),
                if (_firmExpanded) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _officeNameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'اسم المكتب',
                            prefixIcon: Icon(Icons.business_outlined),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _leadLawyerCtrl,
                          decoration: const InputDecoration(
                            labelText: 'اسم المحامي الرئيسي / المؤسس',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _officeAddressCtrl,
                          decoration: const InputDecoration(
                            labelText: 'عنوان المكتب',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _officePhoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'هاتف المكتب',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _footerNoteCtrl,
                          decoration: const InputDecoration(
                            labelText: 'ملاحظة أسفل الصفحة (PDF/Word)',
                            prefixIcon: Icon(Icons.notes_outlined),
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _saveFirm,
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('حفظ بيانات المكتب'),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: Text(
                  'المحامون والموظفون الثابتون (${widget.lawyers.length})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'هذه البيانات ثابتة في جميع التوكيلات ويمكنك تعديلها أو تفعيل/إيقاف أي فرد في أي وقت.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 10),

          if (widget.lawyers.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.people_outline,
                      size: 48,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'لا يوجد محامون أو موظفون مضافون حالياً',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'اضغطي على زر "إضافة محامٍ / موظف" بالأسفل لإضافة فريق المكتب.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            ...widget.lawyers.map((member) {
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: member.isActive
                                ? theme.colorScheme.primary
                                    .withValues(alpha: 0.12)
                                : Colors.grey.shade200,
                            child: Icon(
                              Icons.person,
                              color: member.isActive
                                  ? theme.colorScheme.primary
                                  : Colors.grey,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  member.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                if (member.roleTitle.isNotEmpty)
                                  Text(
                                    member.roleTitle,
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                      fontSize: 13,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Switch(
                            value: member.isActive,
                            onChanged: (val) {
                              final updated = widget.lawyers
                                  .map((e) => e.id == member.id
                                      ? e.copyWith(isActive: val)
                                      : e)
                                  .toList();
                              widget.onSaveLawyers(updated);
                            },
                          ),
                        ],
                      ),
                      if (member.barCardNumber.isNotEmpty ||
                          member.nationalId.isNotEmpty ||
                          member.address.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6, right: 48),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              if (member.barCardNumber.isNotEmpty)
                                _SmallInfoBadge(
                                  label: 'كارنيه: ${member.barCardNumber}',
                                ),
                              if (member.nationalId.isNotEmpty)
                                _SmallInfoBadge(
                                  label: 'قومي: ${member.nationalId}',
                                ),
                              if (member.address.isNotEmpty)
                                _SmallInfoBadge(label: member.address),
                            ],
                          ),
                        ),
                      const Divider(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: () =>
                                _openLawyerEditor(existing: member),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('تعديل'),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                            ),
                            onPressed: () => _deleteLawyer(member),
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: const Text('حذف'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _SmallInfoBadge extends StatelessWidget {
  final String label;
  const _SmallInfoBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11.5),
      ),
    );
  }
}

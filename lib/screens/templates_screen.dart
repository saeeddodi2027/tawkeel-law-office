import 'package:flutter/material.dart';

import '../models/poa_template.dart';
import '../services/poa_renderer.dart';

class TemplatesScreen extends StatelessWidget {
  final List<PoaTemplate> templates;
  final ValueChanged<List<PoaTemplate>> onSaveTemplates;

  const TemplatesScreen({
    super.key,
    required this.templates,
    required this.onSaveTemplates,
  });

  Future<void> _openEditor(
    BuildContext context, {
    PoaTemplate? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final bodyCtrl = TextEditingController(text: existing?.body ?? '');
    var category = existing?.category ?? 'قضايا';
    var isDefault = existing?.isDefault ?? templates.isEmpty;

    const categories = ['قضايا', 'عام', 'خاص', 'بنوك', 'عقارات', 'أخرى'];
    final formKey = GlobalKey<FormState>();

    final saved = await showModalBottomSheet<PoaTemplate>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            void insertPlaceholder(String token) {
              final text = bodyCtrl.text;
              final sel = bodyCtrl.selection;
              final start = sel.isValid ? sel.start : text.length;
              final end = sel.isValid ? sel.end : text.length;
              final newText = text.replaceRange(start, end, token);
              bodyCtrl.value = TextEditingValue(
                text: newText,
                selection: TextSelection.collapsed(offset: start + token.length),
              );
            }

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
                                ? Icons.note_add_outlined
                                : Icons.edit_document,
                            color: Theme.of(ctx).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              existing == null
                                  ? 'إضافة صيغة توكيل جديدة'
                                  : 'تعديل نص صيغة التوكيل',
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
                        controller: titleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'عنوان الصيغة *',
                          hintText: 'مثال: توكيل رسمي عام في القضايا',
                        ),
                        validator: (val) => (val == null || val.trim().isEmpty)
                            ? 'يرجى إدخال عنوان الصيغة'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: categories.contains(category)
                            ? category
                            : categories.first,
                        decoration: const InputDecoration(
                          labelText: 'التصنيف',
                        ),
                        items: categories
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => category = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'نص الوكالة الثابت (اضغطي على أي متغير لإدراجه تلقائياً):',
                        style: Theme.of(ctx)
                            .textTheme
                            .bodySmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: PoaRenderer.availablePlaceholders.map((p) {
                          return ActionChip(
                            label: Text(
                              p.value,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            onPressed: () => insertPlaceholder(p.key),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: bodyCtrl,
                        maxLines: 10,
                        minLines: 6,
                        decoration: const InputDecoration(
                          labelText: 'نص الوكالة *',
                          alignLabelWithHint: true,
                          hintText: 'اكتبي أو الصقي نص التوكيل الثابت هنا...',
                        ),
                        validator: (val) => (val == null || val.trim().isEmpty)
                            ? 'يرجى كتابة نص الوكالة'
                            : null,
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('تعيين كصيغة افتراضية عند فتح التطبيق'),
                        value: isDefault,
                        onChanged: (v) => setModalState(() => isDefault = v),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () {
                          if (!formKey.currentState!.validate()) return;
                          Navigator.pop(
                            ctx,
                            PoaTemplate(
                              id: existing?.id ??
                                  'tpl_${DateTime.now().millisecondsSinceEpoch}',
                              title: titleCtrl.text.trim(),
                              category: category,
                              body: bodyCtrl.text.trim(),
                              isDefault: isDefault,
                              updatedAt: DateTime.now(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('حفظ الصيغة'),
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

    if (saved == null) return;

    var updated = List<PoaTemplate>.from(templates);
    if (saved.isDefault) {
      updated = updated.map((t) => t.copyWith(isDefault: false)).toList();
    }
    final idx = updated.indexWhere((t) => t.id == saved.id);
    if (idx >= 0) {
      updated[idx] = saved;
    } else {
      updated.add(saved);
    }
    if (!updated.any((t) => t.isDefault) && updated.isNotEmpty) {
      updated[0] = updated[0].copyWith(isDefault: true);
    }
    onSaveTemplates(updated);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حفظ صيغة "${saved.title}"')),
      );
    }
  }

  void _setDefault(PoaTemplate template) {
    final updated = templates
        .map((t) => t.copyWith(isDefault: t.id == template.id))
        .toList();
    onSaveTemplates(updated);
  }

  void _duplicate(PoaTemplate template) {
    final copy = PoaTemplate(
      id: 'tpl_${DateTime.now().millisecondsSinceEpoch}',
      title: '${template.title} (نسخة)',
      category: template.category,
      body: template.body,
      isDefault: false,
      updatedAt: DateTime.now(),
    );
    onSaveTemplates([...templates, copy]);
  }

  Future<void> _delete(BuildContext context, PoaTemplate template) async {
    if (templates.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يجب بقاء صيغة واحدة على الأقل')),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الصيغة'),
        content: Text('هل تريدين حذف صيغة "${template.title}"؟'),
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
    var updated = templates.where((t) => t.id != template.id).toList();
    if (!updated.any((t) => t.isDefault) && updated.isNotEmpty) {
      updated[0] = updated[0].copyWith(isDefault: true);
    }
    onSaveTemplates(updated);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('صيغ ونصوص الوكالة الثابتة'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('صيغة جديدة'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
        children: [
          Text(
            'نصوص الوكالة محفوظة وثابتة، ويمكنك تعديل النص الافتراضي أو إضافة صيغ أخرى (قضايا، عام، خاص، بنوك...).',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 12),
          ...templates.map((tpl) {
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tpl.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondary
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            tpl.category,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (tpl.isDefault)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            Icon(
                              Icons.star,
                              size: 15,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'الصيغة الافتراضية',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      tpl.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: Colors.grey.shade800,
                      ),
                    ),
                    const Divider(height: 18),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        TextButton.icon(
                          onPressed: () => _openEditor(context, existing: tpl),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('تعديل النص'),
                        ),
                        TextButton.icon(
                          onPressed: () => _duplicate(tpl),
                          icon: const Icon(Icons.copy_outlined, size: 18),
                          label: const Text('نسخ'),
                        ),
                        if (!tpl.isDefault)
                          TextButton.icon(
                            onPressed: () => _setDefault(tpl),
                            icon: const Icon(Icons.star_outline, size: 18),
                            label: const Text('جعله افتراضياً'),
                          ),
                        if (templates.length > 1)
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                            ),
                            onPressed: () => _delete(context, tpl),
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

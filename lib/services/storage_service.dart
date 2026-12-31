import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/firm_settings.dart';
import '../models/lawyer_member.dart';
import '../models/poa_record.dart';
import '../models/poa_template.dart';

class StorageService {
  static const _keyFirm = 'tawkeel_firm_settings_v1';
  static const _keyLawyers = 'tawkeel_lawyers_v1';
  static const _keyTemplates = 'tawkeel_templates_v1';
  static const _keyHistory = 'tawkeel_history_v1';

  Future<FirmSettings> loadFirmSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyFirm);
    if (raw == null || raw.isEmpty) {
      const defaults = FirmSettings(
        officeName: 'مكتب المستشار القانوني للمحاماة والاستشارات القانونية',
        leadLawyer: 'يرجى تعديل اسم المحامي الرئيسي من تبويب الموظفين والمكتب',
        officeAddress: 'القاهرة — جمهورية مصر العربية',
        officePhone: '01000000000',
        footerNote: 'صيغة معدة بواسطة مكتب المحاماة وفقاً لبيانات بطاقة الرقم القومي',
      );
      await saveFirmSettings(defaults);
      return defaults;
    }
    return FirmSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveFirmSettings(FirmSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyFirm, jsonEncode(settings.toJson()));
  }

  Future<List<LawyerMember>> loadLawyers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyLawyers);
    if (raw == null || raw.isEmpty) {
      final defaults = defaultLawyers();
      await saveLawyers(defaults);
      return defaults;
    }
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => LawyerMember.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveLawyers(List<LawyerMember> lawyers) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyLawyers,
      jsonEncode(lawyers.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<PoaTemplate>> loadTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyTemplates);
    if (raw == null || raw.isEmpty) {
      final defaults = defaultTemplates();
      await saveTemplates(defaults);
      return defaults;
    }
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => PoaTemplate.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveTemplates(List<PoaTemplate> templates) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyTemplates,
      jsonEncode(templates.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<PoaRecord>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyHistory);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => PoaRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveHistory(List<PoaRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyHistory,
      jsonEncode(records.map((e) => e.toJson()).toList()),
    );
  }

  static List<LawyerMember> defaultLawyers() {
    return const [
      LawyerMember(
        id: 'lawyer_1',
        name: 'أ. أحمد محمد عبد الرحمن',
        roleTitle: 'محامٍ بالاستئناف العالي ومجلس الدولة',
        barCardNumber: '123456',
        address: 'مقر المكتب الرئيسي',
        isActive: true,
      ),
      LawyerMember(
        id: 'lawyer_2',
        name: 'أ. سارة محمود حسن',
        roleTitle: 'محامية بالمحاكم الابتدائية',
        barCardNumber: '234567',
        address: 'مقر المكتب الرئيسي',
        isActive: true,
      ),
    ];
  }

  static List<PoaTemplate> defaultTemplates() {
    final now = DateTime.now();
    return [
      PoaTemplate(
        id: 'tpl_judicial_general',
        title: 'توكيل رسمي عام في القضايا',
        category: 'قضايا',
        isDefault: true,
        updatedAt: now,
        body: '''أقر أنا الموقع أدناه / {{اسم_الموكل}}، الجنسية مصري، وأحمل بطاقة رقم قومي ({{الرقم_القومي}})، والمقيم في: {{عنوان_الموكل}}، بأني قد وكلت السادة المحامين المذكورين أعلاه مجتمعين ومنفردين في الحضور عني والمرافعة والمدافعة أمام جميع المحاكم بمختلف درجاتها وأنواعها (الجزئية والابتدائية والاستئناف العالي ومجلس الدولة ومحكمة النقض والمحاكم الاقتصادية والعمالية ومحاكم الأسرة والقضاء العسكري واللجان الإدارية وذات الاختصاص القضائي)، وفي كافة القضايا التي ترفع مني أو عليّ، وفي تقديم المذكرات والطلبات والدفوع والأوراق الرسمية وغير الرسمية، واستلام الأحكام والصور التنفيذية وتنفيذها أو الطعن عليها بالمعارضة والاستئناف والنقض والتماس إعادة النظر وطلب رد القضاة والمخاصمة.

كما وكلتهم في الحضور أمام النيابة العامة ومأموريات الشهر العقاري والتوثيق ومصلحة الضرائب والهيئة القومية للتأمينات الاجتماعية والسجل التجاري والغرف التجارية والأحوال المدنية والجوازات وكافة الجهات والمصالح الحكومية وغير الحكومية، وفي الصلح والإقرار والإنكار والإبراء والتحكيم والطعن بالتزوير، وفي قبض المبالغ المحكوم بها أو المتفق عليها بموجب شيكات أو نقداً وإعطاء المخالصات اللازمة، ولهم الحق في توكيل غيرهم من المحامين في كل أو بعض ما ذُكر.''',
      ),
      PoaTemplate(
        id: 'tpl_general_comprehensive',
        title: 'توكيل رسمي عام شامل',
        category: 'عام',
        isDefault: false,
        updatedAt: now,
        body: '''أقر أنا / {{اسم_الموكل}}، الحامل لبطاقة رقم قومي ({{الرقم_القومي}})، والمقيم في: {{عنوان_الموكل}}، بأني قد وكلت السادة المذكورين أعلاه مجتمعين ومنفردين وكالة عامة شاملة، في التوقيع نيابة عني على كافة العقود والمحررات الرسمية والعرفية المتعلقة بالإدارة والتصرف، والبيع والشراء والرهن والبدل والإيجار والفسخ، وفي تمثيلي أمام كافة البنوك المصرية والأجنبية لفتح وغلق الحسابات وصرف الشيكات والحوالات، وأمام مصلحة الضرائب والتأمينات والشهر العقاري والسجل التجاري وهيئات الاستثمار والتراخيص وكافة الوزارات والمصالح الحكومية، بالإضافة إلى حق الترافع والمرافعة أمام جميع المحاكم على اختلاف درجاتها، ولهم حق توكيل الغير في كل أو بعض ما ورد بهذا التوكيل.''',
      ),
      PoaTemplate(
        id: 'tpl_special_case',
        title: 'توكيل خاص في قضية / موضوع محدد',
        category: 'خاص',
        isDefault: false,
        updatedAt: now,
        body: '''أقر أنا / {{اسم_الموكل}}، الحامل لبطاقة رقم قومي ({{الرقم_القومي}})، والمقيم في: {{عنوان_الموكل}}، بأني قد وكلت السادة المحامين المذكورين أعلاه مجتمعين ومنفردين وكالة خاصة تامة في شأن:
({{موضوع_خاص}})

ولهم في سبيل إتمام هذا التوكيل الخاص كافة الصلاحيات القانونية من حضور الجلسات، وتقديم الدفوع والمستندات، واستلام الصور الرسمية والتنفيذية، والتوقيع على كافة المحاضر والعقود والمخالصات اللازمة لإتمام الموضوع المحدد أعلاه دون غيره، ولهم حق إنابة وتوكيل غيرهم من المحامين.''',
      ),
    ];
  }
}

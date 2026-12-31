import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'models/client_info.dart';
import 'models/firm_settings.dart';
import 'models/lawyer_member.dart';
import 'models/poa_record.dart';
import 'models/poa_template.dart';
import 'screens/create_poa_screen.dart';
import 'screens/history_screen.dart';
import 'screens/staff_screen.dart';
import 'screens/templates_screen.dart';
import 'services/storage_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TawkeelOfficeApp());
}

class TawkeelOfficeApp extends StatelessWidget {
  const TawkeelOfficeApp({super.key});

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF0F2942);
    const gold = Color(0xFFB4821E);
    const surfaceBg = Color(0xFFF5F6F8);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: navy,
      primary: navy,
      secondary: gold,
      surface: Colors.white,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'توكيلات المحاماة',
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [
        Locale('ar', 'EG'),
        Locale('ar'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Cairo',
        colorScheme: colorScheme,
        scaffoldBackgroundColor: surfaceBg,
        appBarTheme: const AppBarTheme(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: navy, width: 1.6),
          ),
        ),
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final StorageService _storage = StorageService();

  int _tabIndex = 0;
  bool _loading = true;

  FirmSettings _firmSettings = const FirmSettings();
  List<LawyerMember> _lawyers = const [];
  List<PoaTemplate> _templates = const [];
  List<PoaRecord> _history = const [];

  ClientInfo? _prefillClient;
  String? _prefillTemplateId;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    final firm = await _storage.loadFirmSettings();
    final lawyers = await _storage.loadLawyers();
    final templates = await _storage.loadTemplates();
    final history = await _storage.loadHistory();
    if (!mounted) return;
    setState(() {
      _firmSettings = firm;
      _lawyers = lawyers;
      _templates = templates;
      _history = history;
      _loading = false;
    });
  }

  Future<void> _saveFirmSettings(FirmSettings updated) async {
    setState(() => _firmSettings = updated);
    await _storage.saveFirmSettings(updated);
  }

  Future<void> _saveLawyers(List<LawyerMember> updated) async {
    setState(() => _lawyers = updated);
    await _storage.saveLawyers(updated);
  }

  Future<void> _saveTemplates(List<PoaTemplate> updated) async {
    setState(() => _templates = updated);
    await _storage.saveTemplates(updated);
  }

  Future<void> _addRecord(PoaRecord record) async {
    final updated = [record, ..._history];
    setState(() => _history = updated);
    await _storage.saveHistory(updated);
  }

  Future<void> _deleteRecord(String id) async {
    final updated = _history.where((r) => r.id != id).toList();
    setState(() => _history = updated);
    await _storage.saveHistory(updated);
  }

  void _reuseRecord(ClientInfo client, String templateId) {
    setState(() {
      _prefillClient = client;
      _prefillTemplateId = templateId;
      _tabIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('جاري تحميل بيانات المكتب...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: [
          CreatePoaScreen(
            firmSettings: _firmSettings,
            lawyers: _lawyers,
            templates: _templates,
            prefillClient: _prefillClient,
            prefillTemplateId: _prefillTemplateId,
            onPrefillConsumed: () {
              setState(() {
                _prefillClient = null;
                _prefillTemplateId = null;
              });
            },
            onGoToStaffTab: () => setState(() => _tabIndex = 1),
            onGoToTemplatesTab: () => setState(() => _tabIndex = 2),
            onRecordCreated: _addRecord,
          ),
          StaffScreen(
            firmSettings: _firmSettings,
            lawyers: _lawyers,
            onSaveFirmSettings: _saveFirmSettings,
            onSaveLawyers: _saveLawyers,
          ),
          TemplatesScreen(
            templates: _templates,
            onSaveTemplates: _saveTemplates,
          ),
          HistoryScreen(
            records: _history,
            onDeleteRecord: _deleteRecord,
            onReuseRecord: _reuseRecord,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.note_add_outlined),
            selectedIcon: Icon(Icons.note_add),
            label: 'توكيل جديد',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'الموظفون',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description),
            label: 'صيغ الوكالة',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'السجل',
          ),
        ],
      ),
    );
  }
}

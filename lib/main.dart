import 'dart:async';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'i18n/app_translations.dart';
import 'screens/games_tab.dart';
import 'screens/home_tab.dart';
import 'screens/schedule_tab.dart';
import 'screens/settings_tab.dart';
import 'screens/tools_tab.dart';
import 'services/alarm_service.dart';
import 'src/rust/api.dart' as rust_api;
import 'src/rust/frb_generated.dart';
import 'src/rust/models.dart';
import 'theme/theme_presets.dart';
import 'widgets/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();
  await RustLib.init();
  final dir = await getApplicationSupportDirectory();
  final bootstrap = await rust_api.initApp(dataDir: dir.path);
  await AlarmService.syncUpcomingBellAlarms(bootstrap.settings.language);
  runApp(StudyHubApp(initialState: bootstrap));
}

class StudyHubApp extends StatefulWidget {
  final AppBootstrapState initialState;

  const StudyHubApp({super.key, required this.initialState});

  @override
  State<StudyHubApp> createState() => _StudyHubAppState();
}

class _StudyHubAppState extends State<StudyHubApp> with WidgetsBindingObserver {
  late AppSettings _settings;
  late String _activeTab;
  final Map<String, ScrollController> _scrollControllers = {
    for (final tab in kTabOrder) tab: ScrollController(),
  };
  final GlobalKey<SettingsTabState> _settingsKey = GlobalKey<SettingsTabState>();

  Timer? _pomoTimer;
  PomodoroSnapshot _pomodoro = const PomodoroSnapshot(
    preset: '25/5',
    phase: 'focus',
    running: false,
    endsAtEpochMs: null,
    secondsLeft: 1500,
    totalSeconds: 1500,
    progress: 0,
  );
  ({String title, String subtitle})? _toast;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _settings = widget.initialState.settings;
    _activeTab = widget.initialState.activeTab;
    _syncPomodoro();
    _pomoTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (_pomodoro.running) {
        _syncPomodoro();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncPomodoro();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pomoTimer?.cancel();
    _toastTimer?.cancel();
    for (final c in _scrollControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _syncPomodoro() async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final (snap, donePhase) = await rust_api.pomodoroSync(nowMs: nowMs);
    if (!mounted) return;
    setState(() => _pomodoro = snap);
    if (donePhase != null) {
      final lang = _settings.language;
      _showToast(
        donePhase == 'focus' ? tr(lang, 'pomoFocusDoneTitle') : tr(lang, 'pomoBreakDoneTitle'),
        donePhase == 'focus' ? tr(lang, 'pomoFocusDoneSub') : tr(lang, 'pomoBreakDoneSub'),
      );
      await AlarmService.schedulePomodoroAlarm(
        endsAtEpochMs: null,
        phase: snap.phase,
        lang: lang,
      );
    }
  }

  Future<void> _selectPomoPreset(String preset) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final snap = await rust_api.pomodoroSelectPreset(preset: preset, nowMs: nowMs);
    if (!mounted) return;
    setState(() => _pomodoro = snap);
    await AlarmService.schedulePomodoroAlarm(
      endsAtEpochMs: null,
      phase: snap.phase,
      lang: _settings.language,
    );
  }

  Future<void> _switchPomoPhase(String phase) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final snap = await rust_api.pomodoroSwitchPhase(phase: phase, nowMs: nowMs);
    if (!mounted) return;
    setState(() => _pomodoro = snap);
    await AlarmService.schedulePomodoroAlarm(
      endsAtEpochMs: null,
      phase: snap.phase,
      lang: _settings.language,
    );
  }

  Future<void> _togglePomoRunning() async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final snap = await rust_api.pomodoroToggleRunning(nowMs: nowMs);
    if (!mounted) return;
    setState(() => _pomodoro = snap);
    await AlarmService.schedulePomodoroAlarm(
      endsAtEpochMs: snap.running ? snap.endsAtEpochMs?.toInt() : null,
      phase: snap.phase,
      lang: _settings.language,
    );
  }

  Future<void> _resetPomo() async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final snap = await rust_api.pomodoroReset(nowMs: nowMs);
    if (!mounted) return;
    setState(() => _pomodoro = snap);
    await AlarmService.schedulePomodoroAlarm(
      endsAtEpochMs: null,
      phase: snap.phase,
      lang: _settings.language,
    );
  }

  void _showToast(String title, String subtitle) {
    _toastTimer?.cancel();
    setState(() => _toast = (title: title, subtitle: subtitle));
    _toastTimer = Timer(const Duration(seconds: 9), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  Future<void> _selectTab(String tabId) async {
    if (_activeTab == tabId) {
      final controller = _scrollControllers[tabId];
      if (controller != null && controller.hasClients) {
        await controller.animateTo(
          0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
      return;
    }
    setState(() => _activeTab = tabId);
    unawaited(rust_api.setActiveTab(tabId: tabId));
  }

  Future<void> _updateSettings(AppSettings next) async {
    setState(() => _settings = next);
    final saved = await rust_api.saveSettings(settings: next);
    if (!mounted || saved == next) return;
    setState(() => _settings = saved);
  }

  Future<void> _resetSettings() async {
    final reset = await rust_api.resetAllSettings();
    if (!mounted) return;
    setState(() => _settings = reset);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ResolvedThemeTokens.fromSettings(_settings);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: _settings.appTitle.trim().isEmpty ? 'StudyHub' : _settings.appTitle.trim(),
      theme: ThemeData(
        brightness: resolveIsLightSurface(_settings) ? Brightness.light : Brightness.dark,
        useMaterial3: false,
      ),
      home: Stack(
        children: [
          AppShell(
            settings: _settings,
            activeTab: _activeTab,
            onSelectTab: _selectTab,
            onSystemBack: () {
              if (_activeTab == 'settings') {
                return _settingsKey.currentState?.handleSystemBack() ?? false;
              }
              return false;
            },
            tabBodies: {
              'home': HomeTab(
                key: const PageStorageKey<String>('tab_home'),
                settings: _settings,
                scrollController: _scrollControllers['home']!,
                isActive: _activeTab == 'home',
                onNavigateTab: _selectTab,
                pomodoro: _pomodoro,
                onSelectPomoPreset: _selectPomoPreset,
                onSwitchPomoPhase: _switchPomoPhase,
                onTogglePomoRunning: _togglePomoRunning,
                onResetPomo: _resetPomo,
              ),
              'schedule': ScheduleTab(
                key: const PageStorageKey<String>('tab_schedule'),
                settings: _settings,
                scrollController: _scrollControllers['schedule']!,
                isActive: _activeTab == 'schedule',
              ),
              'games': GamesTab(
                key: const PageStorageKey<String>('tab_games'),
                settings: _settings,
                scrollController: _scrollControllers['games']!,
              ),
              'tools': ToolsTab(
                key: const PageStorageKey<String>('tab_tools'),
                settings: _settings,
                scrollController: _scrollControllers['tools']!,
              ),
              'settings': SettingsTab(
                key: _settingsKey,
                settings: _settings,
                scrollController: _scrollControllers['settings']!,
                onUpdateSettings: _updateSettings,
                onResetSettings: _resetSettings,
                onSectionOpenChanged: (_) {},
              ),
            },
          ),
          if (_toast != null)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 62,
              left: 12,
              right: 12,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 384),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: tokens.bgSurface.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(tokens.radiusCard),
                      border: Border.all(color: tokens.accentBorder),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: tokens.accentSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Icon(LucideIcons.bellRing, size: 16, color: tokens.accentText),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _toast!.title,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              Text(
                                _toast!.subtitle,
                                style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _toast = null),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(LucideIcons.x, size: 16, color: tokens.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

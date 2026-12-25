import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../i18n/app_translations.dart';
import '../services/alarm_service.dart';
import '../services/gemini_client.dart';
import '../src/rust/api.dart' as rust_api;
import '../src/rust/models.dart';
import '../src/rust/settings_search.dart';
import '../theme/theme_presets.dart';
import '../widgets/ui_primitives.dart';
import 'appearance_section.dart';

class SettingsTab extends StatefulWidget {
  final AppSettings settings;
  final ScrollController scrollController;
  final ValueChanged<AppSettings> onUpdateSettings;
  final VoidCallback onResetSettings;
  final ValueChanged<bool> onSectionOpenChanged;
  final String? activeSectionOverride;

  const SettingsTab({
    super.key,
    required this.settings,
    required this.scrollController,
    required this.onUpdateSettings,
    required this.onResetSettings,
    required this.onSectionOpenChanged,
    this.activeSectionOverride,
  });

  @override
  State<SettingsTab> createState() => SettingsTabState();
}

class SettingsTabState extends State<SettingsTab> {
  String _activeSection = 'appearance';
  bool _sectionOpen = false;
  String _searchQuery = '';
  List<SearchableSettingItem> _searchResults = const [];
  String _statusMsg = '';
  String _checkStatus = 'idle'; // idle | checking | ok | error
  String _checkMsg = '';
  bool _confirmClear = false;

  final _searchCtrl = TextEditingController();
  final _serverUrlCtrl = TextEditingController();
  final _serverTokenCtrl = TextEditingController();
  final _appTitleCtrl = TextEditingController();
  final _nicknameCtrl = TextEditingController();
  final _bellStartCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _syncControllers();
    _loadServerConfig();
  }

  @override
  void didUpdateWidget(covariant SettingsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.appTitle != widget.settings.appTitle) {
      _appTitleCtrl.text = widget.settings.appTitle;
    }
    if (oldWidget.settings.nickname != widget.settings.nickname) {
      _nicknameCtrl.text = widget.settings.nickname;
    }
    if (oldWidget.settings.bellStartTime != widget.settings.bellStartTime) {
      _bellStartCtrl.text = widget.settings.bellStartTime;
    }
  }

  void _syncControllers() {
    _appTitleCtrl.text = widget.settings.appTitle;
    _nicknameCtrl.text = widget.settings.nickname;
    _bellStartCtrl.text = widget.settings.bellStartTime;
  }

  Future<void> _loadServerConfig() async {
    final cfg = await rust_api.getServerConfig();
    if (!mounted) return;
    _serverUrlCtrl.text = cfg.baseUrl;
    _serverTokenCtrl.text = cfg.clientToken;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _serverUrlCtrl.dispose();
    _serverTokenCtrl.dispose();
    _appTitleCtrl.dispose();
    _nicknameCtrl.dispose();
    _bellStartCtrl.dispose();
    super.dispose();
  }

  bool handleSystemBack() {
    if (_sectionOpen) {
      setState(() => _sectionOpen = false);
      widget.onSectionOpenChanged(false);
      return true;
    }
    return false;
  }

  void _openSection(String id) {
    setState(() {
      _activeSection = id;
      _sectionOpen = true;
      _searchQuery = '';
      _searchCtrl.clear();
      _searchResults = const [];
    });
    widget.onSectionOpenChanged(true);
  }

  Future<void> _onSearchChanged(String q) async {
    setState(() => _searchQuery = q);
    if (q.trim().isEmpty) {
      setState(() => _searchResults = const []);
      return;
    }
    final res = await rust_api.searchSettings(lang: widget.settings.language, query: q);
    if (!mounted) return;
    setState(() => _searchResults = res);
  }

  void _flashStatus(String msg) {
    setState(() => _statusMsg = msg);
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && _statusMsg == msg) setState(() => _statusMsg = '');
    });
  }

  AppSettings _patchSettings({
    String? language,
    HomeBlocksConfig? homeBlocks,
    bool? tutorModeEnabled,
    bool? showClockSeconds,
    String? clockFormat,
    int? notifyBeforeBellMin,
    double? soundVolume,
    String? bellStartTime,
    int? lessonDurationMin,
    int? breakDurationMin,
    int? longBreakDurationMin,
    int? longBreakAfterLesson,
    int? lessonsPerDay,
    String? appTitle,
    String? nickname,
  }) {
    final s = widget.settings;
    return AppSettings(
      cardDensity: s.cardDensity,
      theme: s.theme,
      themePreset: s.themePreset,
      accentColor: s.accentColor,
      fontChoice: s.fontChoice,
      textSize: s.textSize,
      radiusStyle: s.radiusStyle,
      animationsEnabled: s.animationsEnabled,
      highContrast: s.highContrast,
      bgMode: s.bgMode,
      bgGradientId: s.bgGradientId,
      bgImageDataUrl: s.bgImageDataUrl,
      bgBlur: s.bgBlur,
      bgDim: s.bgDim,
      bgCardOpacity: s.bgCardOpacity,
      cardBorderStyle: s.cardBorderStyle,
      cardShadowStyle: s.cardShadowStyle,
      barStyle: s.barStyle,
      navMode: s.navMode,
      navIndicator: s.navIndicator,
      iconStroke: s.iconStroke,
      iconPack: s.iconPack,
      customTabIcons: s.customTabIcons,
      customBgColor: s.customBgColor,
      customSurfaceColor: s.customSurfaceColor,
      customTextPrimary: s.customTextPrimary,
      customTextSecondary: s.customTextSecondary,
      homeBlocks: homeBlocks ?? s.homeBlocks,
      showClockSeconds: showClockSeconds ?? s.showClockSeconds,
      clockFormat: clockFormat ?? s.clockFormat,
      tutorModeEnabled: tutorModeEnabled ?? s.tutorModeEnabled,
      language: language ?? s.language,
      bellStartTime: bellStartTime ?? s.bellStartTime,
      lessonDurationMin: lessonDurationMin ?? s.lessonDurationMin,
      breakDurationMin: breakDurationMin ?? s.breakDurationMin,
      longBreakDurationMin: longBreakDurationMin ?? s.longBreakDurationMin,
      longBreakAfterLesson: longBreakAfterLesson ?? s.longBreakAfterLesson,
      lessonsPerDay: lessonsPerDay ?? s.lessonsPerDay,
      notifyBeforeBellMin: notifyBeforeBellMin ?? s.notifyBeforeBellMin,
      soundVolume: soundVolume ?? s.soundVolume,
      appTitle: appTitle ?? s.appTitle,
      nickname: nickname ?? s.nickname,
    );
  }

  Future<void> _exportJson({required bool allData}) async {
    final lang = widget.settings.language;
    final jsonStr = allData
        ? await rust_api.exportAllJson()
        : await rust_api.exportSettingsJson();
    final bytes = utf8.encode(jsonStr);
    final fileName = allData
        ? 'studyhub-backup-${DateTime.now().toIso8601String().substring(0, 10)}.json'
        : 'studyhub-settings-${DateTime.now().toIso8601String().substring(0, 10)}.json';
    final path = await FilePicker.saveFile(
      dialogTitle: fileName,
      fileName: fileName,
      bytes: bytes,
    );
    if (path != null) {
      _flashStatus(tr(lang, allData ? 'settingsDataBackupSaved' : 'settingsDataSettingsSaved'));
    }
  }

  Future<void> _importJson() async {
    final lang = widget.settings.language;
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (files.isEmpty) return;
      final file = files.first;
      final content = file.path != null ? await File(file.path!).readAsString() : '';
      if (content.isEmpty) return;
      final imported = await rust_api.importJson(jsonStr: content);
      widget.onUpdateSettings(imported);
      await AlarmService.syncUpcomingBellAlarms(imported.language);
      _flashStatus(tr(lang, 'settingsDataImported'));
    } catch (_) {
      _flashStatus(tr(lang, 'settingsDataImportErr'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final lang = widget.settings.language;
    final gap = tokens.cardGap;
    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW >= 1024;
    final isSearching = _searchQuery.trim().isNotEmpty;

    final sections = [
      ('appearance', tr(lang, 'settingsSecAppearanceTitle'), tr(lang, 'settingsSecAppearanceSub'), LucideIcons.palette),
      ('home', tr(lang, 'settingsSecHomeTitle'), tr(lang, 'settingsSecHomeSub'), LucideIcons.house),
      ('bells', tr(lang, 'settingsSecBellsTitle'), tr(lang, 'settingsSecBellsSub'), LucideIcons.clock),
      ('ai', tr(lang, 'settingsSecAiTitle'), tr(lang, 'settingsSecAiSub'), LucideIcons.sparkles),
      ('profile', tr(lang, 'settingsSecProfileTitle'), tr(lang, 'settingsSecProfileSub'), LucideIcons.user),
    ];

    return SingleChildScrollView(
      controller: widget.scrollController,
      padding: EdgeInsets.fromLTRB(
        isWide ? 24 : 15,
        isWide ? 22 : 14,
        isWide ? 24 : 15,
        32,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isWide ? 1040 : 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr(lang, 'settingsTitle'),
                style: GoogleFonts.outfit(
                  fontSize: 18 * tokens.textScale,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              ),
              Text(
                tr(lang, 'settingsSubtitle'),
                style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
              ),
              SizedBox(height: gap),
              UiCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Row(
                  children: [
                    Icon(LucideIcons.search, size: 16, color: tokens.textMuted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        style: TextStyle(fontSize: 14 * tokens.textScale, color: tokens.textPrimary),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: tr(lang, 'settingsSearchPlaceholder'),
                          hintStyle: TextStyle(color: tokens.textMuted),
                        ),
                        onChanged: _onSearchChanged,
                      ),
                    ),
                    if (_searchQuery.isNotEmpty)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          _searchCtrl.clear();
                          _onSearchChanged('');
                        },
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(LucideIcons.x, size: 16, color: tokens.textSecondary),
                        ),
                      ),
                  ],
                ),
              ),
              if (!isSearching && !_sectionOpen) ...[
                SizedBox(height: gap),
                _buildQuickLanguageCard(tokens, lang),
              ],
              if (_statusMsg.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tokens.colorSuccessSoft,
                    borderRadius: BorderRadius.circular(tokens.radiusControl),
                    border: Border.all(color: tokens.colorSuccessBorder),
                  ),
                  child: Text(
                    _statusMsg,
                    style: TextStyle(fontSize: 12, color: tokens.colorSuccess),
                  ),
                ),
              ],
              SizedBox(height: gap),
              if (isSearching)
                _buildSearchResults(tokens, lang)
              else if (!_sectionOpen)
                UiCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (int i = 0; i < sections.length; i++) ...[
                        if (i > 0) Container(height: 1, color: tokens.borderSubtle),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _openSection(sections[i].$1),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: tokens.accentSoft,
                                    borderRadius: BorderRadius.circular(tokens.radiusControl),
                                    border: Border.all(color: tokens.accentBorder),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(sections[i].$4, size: 16, color: tokens.accentText),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        sections[i].$2,
                                        style: GoogleFonts.outfit(
                                          fontSize: 14.5 * tokens.textScale,
                                          fontWeight: FontWeight.w600,
                                          color: tokens.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        sections[i].$3,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12 * tokens.textScale,
                                          color: tokens.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(LucideIcons.chevronRight, size: 16, color: tokens.textMuted),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                )
              else ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: UiOutlineButton(
                    minHeight: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    onTap: () {
                      setState(() => _sectionOpen = false);
                      widget.onSectionOpenChanged(false);
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.chevronLeft, size: 16, color: tokens.accentText),
                        const SizedBox(width: 4),
                        Text(
                          tr(lang, 'settingsAllSections'),
                          style: TextStyle(
                            fontSize: 13 * tokens.textScale,
                            fontWeight: FontWeight.w500,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: gap),
                UiCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              sections.firstWhere((s) => s.$1 == _activeSection).$2,
                              style: GoogleFonts.outfit(
                                fontSize: 16 * tokens.textScale,
                                fontWeight: FontWeight.w600,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                          UiOutlineButton(
                            minHeight: 36,
                            onTap: () {
                              widget.onResetSettings();
                              _flashStatus(
                                tr(lang, 'settingsResetSectionMsg', {
                                  'title': sections.firstWhere((s) => s.$1 == _activeSection).$2,
                                }),
                              );
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(LucideIcons.rotateCcw, size: 13, color: tokens.textSecondary),
                                const SizedBox(width: 5),
                                Text(
                                  tr(lang, 'settingsResetSectionBtn'),
                                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (_activeSection == 'appearance')
                        AppearanceSection(
                          settings: widget.settings,
                          onUpdateSettings: widget.onUpdateSettings,
                        ),
                      if (_activeSection == 'home') _buildHomeSection(tokens, lang),
                      if (_activeSection == 'bells') _buildBellsSection(tokens, lang),
                      if (_activeSection == 'ai') _buildAiSection(tokens, lang),
                      if (_activeSection == 'profile') _buildProfileSection(tokens, lang),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickLanguageCard(ResolvedThemeTokens tokens, String lang) {
    const langs = [
      ('ru', 'Русский'),
      ('en', 'English'),
      ('kk', 'Қазақша'),
      ('uk', 'Українська'),
    ];
    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.globe, size: 16, color: tokens.accentText),
              const SizedBox(width: 8),
              Text(
                tr(lang, 'settingsLanguageLabel'),
                style: GoogleFonts.outfit(
                  fontSize: 14 * tokens.textScale,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          UiInset(
            padding: const EdgeInsets.all(3),
            child: Row(
              children: langs.map((l) {
                final active = lang == l.$1;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.onUpdateSettings(_patchSettings(language: l.$1)),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 38),
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      alignment: Alignment.center,
                      decoration: active
                          ? BoxDecoration(
                              color: tokens.accent,
                              borderRadius: BorderRadius.circular(tokens.radiusControl),
                            )
                          : null,
                      child: Text(
                        l.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5 * tokens.textScale,
                          fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                          color: active ? tokens.accentFg : tokens.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(ResolvedThemeTokens tokens, String lang) {
    if (_searchResults.isEmpty) {
      return UiCard(
        child: Column(
          children: [
            Text(
              tr(lang, 'settingsNoResults', {'q': _searchQuery}),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13 * tokens.textScale, color: tokens.textSecondary),
            ),
            const SizedBox(height: 10),
            UiOutlineButton(
              onTap: () {
                _searchCtrl.clear();
                _onSearchChanged('');
              },
              child: Text(tr(lang, 'settingsShowAllSections')),
            ),
          ],
        ),
      );
    }
    return UiCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (int i = 0; i < _searchResults.length; i++) ...[
            if (i > 0) Container(height: 1, color: tokens.borderSubtle),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openSection(_searchResults[i].section),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _searchResults[i].title,
                        style: TextStyle(
                          fontSize: 13.5 * tokens.textScale,
                          fontWeight: FontWeight.w500,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    Icon(LucideIcons.chevronRight, size: 16, color: tokens.textMuted),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHomeSection(ResolvedThemeTokens tokens, String lang) {
    final s = widget.settings;
    final hb = s.homeBlocks;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tr(lang, 'settingsHomeBlocksTitle'),
          style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
        ),
        const SizedBox(height: 8),
        _ToggleTile(
          title: tr(lang, 'settingsBlkClock'),
          subtitle: tr(lang, 'settingsBlkClockDesc'),
          checked: hb.clock,
          onTap: () => widget.onUpdateSettings(
            _patchSettings(
              homeBlocks: HomeBlocksConfig(
                clock: !hb.clock,
                countdown: hb.countdown,
                lessons: hb.lessons,
                homework: hb.homework,
                assessments: hb.assessments,
                tutor: hb.tutor,
                pomodoro: hb.pomodoro,
                quickNotes: hb.quickNotes,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _ToggleTile(
          title: tr(lang, 'settingsBlkCountdown'),
          subtitle: tr(lang, 'settingsBlkCountdownDesc'),
          checked: hb.countdown,
          onTap: () => widget.onUpdateSettings(
            _patchSettings(
              homeBlocks: HomeBlocksConfig(
                clock: hb.clock,
                countdown: !hb.countdown,
                lessons: hb.lessons,
                homework: hb.homework,
                assessments: hb.assessments,
                tutor: hb.tutor,
                pomodoro: hb.pomodoro,
                quickNotes: hb.quickNotes,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _ToggleTile(
          title: tr(lang, 'settingsBlkLessons'),
          subtitle: tr(lang, 'settingsBlkLessonsDesc'),
          checked: hb.lessons,
          onTap: () => widget.onUpdateSettings(
            _patchSettings(
              homeBlocks: HomeBlocksConfig(
                clock: hb.clock,
                countdown: hb.countdown,
                lessons: !hb.lessons,
                homework: hb.homework,
                assessments: hb.assessments,
                tutor: hb.tutor,
                pomodoro: hb.pomodoro,
                quickNotes: hb.quickNotes,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _ToggleTile(
          title: tr(lang, 'settingsBlkHomework'),
          subtitle: tr(lang, 'settingsBlkHomeworkDesc'),
          checked: hb.homework,
          onTap: () => widget.onUpdateSettings(
            _patchSettings(
              homeBlocks: HomeBlocksConfig(
                clock: hb.clock,
                countdown: hb.countdown,
                lessons: hb.lessons,
                homework: !hb.homework,
                assessments: hb.assessments,
                tutor: hb.tutor,
                pomodoro: hb.pomodoro,
                quickNotes: hb.quickNotes,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _ToggleTile(
          title: tr(lang, 'settingsBlkAssessments'),
          subtitle: tr(lang, 'settingsBlkAssessmentsDesc'),
          checked: hb.assessments,
          onTap: () => widget.onUpdateSettings(
            _patchSettings(
              homeBlocks: HomeBlocksConfig(
                clock: hb.clock,
                countdown: hb.countdown,
                lessons: hb.lessons,
                homework: hb.homework,
                assessments: !hb.assessments,
                tutor: hb.tutor,
                pomodoro: hb.pomodoro,
                quickNotes: hb.quickNotes,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _ToggleTile(
          title: tr(lang, 'settingsBlkTutor'),
          subtitle: tr(lang, 'settingsBlkTutorDesc'),
          checked: hb.tutor,
          onTap: () => widget.onUpdateSettings(
            _patchSettings(
              homeBlocks: HomeBlocksConfig(
                clock: hb.clock,
                countdown: hb.countdown,
                lessons: hb.lessons,
                homework: hb.homework,
                assessments: hb.assessments,
                tutor: !hb.tutor,
                pomodoro: hb.pomodoro,
                quickNotes: hb.quickNotes,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _ToggleTile(
          title: tr(lang, 'settingsBlkPomodoro'),
          subtitle: tr(lang, 'settingsBlkPomodoroDesc'),
          checked: hb.pomodoro,
          onTap: () => widget.onUpdateSettings(
            _patchSettings(
              homeBlocks: HomeBlocksConfig(
                clock: hb.clock,
                countdown: hb.countdown,
                lessons: hb.lessons,
                homework: hb.homework,
                assessments: hb.assessments,
                tutor: hb.tutor,
                pomodoro: !hb.pomodoro,
                quickNotes: hb.quickNotes,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _ToggleTile(
          title: tr(lang, 'settingsBlkQuickNotes'),
          subtitle: tr(lang, 'settingsBlkQuickNotesDesc'),
          checked: hb.quickNotes,
          onTap: () => widget.onUpdateSettings(
            _patchSettings(
              homeBlocks: HomeBlocksConfig(
                clock: hb.clock,
                countdown: hb.countdown,
                lessons: hb.lessons,
                homework: hb.homework,
                assessments: hb.assessments,
                tutor: hb.tutor,
                pomodoro: hb.pomodoro,
                quickNotes: !hb.quickNotes,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ToggleTile(
          title: tr(lang, 'settingsTutorMode'),
          subtitle: tr(lang, 'settingsTutorModeDesc'),
          checked: s.tutorModeEnabled,
          onTap: () => widget.onUpdateSettings(
            _patchSettings(tutorModeEnabled: !s.tutorModeEnabled),
          ),
        ),
        const SizedBox(height: 8),
        _ToggleTile(
          title: tr(lang, 'settingsClockSeconds'),
          subtitle: tr(lang, 'settingsClockSecondsDesc'),
          checked: s.showClockSeconds,
          onTap: () => widget.onUpdateSettings(
            _patchSettings(showClockSeconds: !s.showClockSeconds),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          tr(lang, 'settingsClockFormat'),
          style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            ('24h', tr(lang, 'settingsClock24')),
            ('12h', tr(lang, 'settingsClock12')),
          ].map((f) {
            final sel = s.clockFormat == f.$1;
            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => widget.onUpdateSettings(_patchSettings(clockFormat: f.$1)),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  constraints: const BoxConstraints(minHeight: 42),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? tokens.accent : tokens.bgInset,
                    borderRadius: BorderRadius.circular(tokens.radiusControl),
                  ),
                  child: Text(
                    f.$2,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: sel ? tokens.accentFg : tokens.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBellsSection(ResolvedThemeTokens tokens, String lang) {
    final s = widget.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                tr(lang, 'settingsPreBell'),
                style: TextStyle(fontSize: 13 * tokens.textScale, color: tokens.textPrimary),
              ),
            ),
            UiOutlineButton(
              minHeight: 36,
              onTap: () => AlarmService.requestNotificationPermission(),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.bellRing, size: 14, color: tokens.accentText),
                  const SizedBox(width: 5),
                  Text(tr(lang, 'settingsNotifAllow'), style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [0, 2, 5, 10].map((minVal) {
            final sel = s.notifyBeforeBellMin == minVal;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () async {
                final next = _patchSettings(notifyBeforeBellMin: minVal);
                widget.onUpdateSettings(next);
                await AlarmService.syncUpcomingBellAlarms(lang);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: sel ? tokens.accent : tokens.bgInset,
                  borderRadius: BorderRadius.circular(tokens.radiusControl),
                ),
                child: Text(
                  minVal == 0
                      ? tr(lang, 'settingsPreBellOff')
                      : tr(lang, 'settingsPreBellBefore', {'n': minVal}),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: sel ? tokens.accentFg : tokens.textSecondary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        Text(
          '${tr(lang, 'settingsVolume')}: ${(s.soundVolume * 100).round()}%',
          style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
        ),
        Slider(
          value: s.soundVolume.clamp(0.0, 1.0),
          min: 0,
          max: 1,
          activeColor: tokens.accent,
          inactiveColor: tokens.bgElevated,
          onChanged: (v) => widget.onUpdateSettings(_patchSettings(soundVolume: v)),
        ),
        const SizedBox(height: 8),
        Text(
          tr(lang, 'settingsBellFirstStart'),
          style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
        ),
        const SizedBox(height: 4),
        UiInset(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: TextField(
            controller: _bellStartCtrl,
            style: GoogleFonts.jetBrainsMono(fontSize: 14, color: tokens.textPrimary),
            decoration: const InputDecoration(isDense: true, border: InputBorder.none),
            onSubmitted: (v) async {
              final next = _patchSettings(bellStartTime: v.trim());
              widget.onUpdateSettings(next);
              await rust_api.regenerateBellsFromSettings(settings: next);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAiSection(ResolvedThemeTokens tokens, String lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tr(lang, 'settingsAiScheduleTitle'),
          style: GoogleFonts.outfit(
            fontSize: 14 * tokens.textScale,
            fontWeight: FontWeight.w600,
            color: tokens.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          tr(lang, 'settingsAiScheduleDesc'),
          style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
        ),
        const SizedBox(height: 12),
        Text(
          tr(lang, 'settingsAiServerUrl'),
          style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
        ),
        const SizedBox(height: 4),
        UiInset(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: TextField(
            controller: _serverUrlCtrl,
            style: GoogleFonts.jetBrainsMono(fontSize: 13, color: tokens.textPrimary),
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: 'https://your-server.example.com',
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          tr(lang, 'settingsAiToken'),
          style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
        ),
        const SizedBox(height: 4),
        UiInset(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: TextField(
            controller: _serverTokenCtrl,
            obscureText: true,
            style: GoogleFonts.jetBrainsMono(fontSize: 13, color: tokens.textPrimary),
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: 'Bearer token',
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: UiOutlineButton(
                minHeight: 42,
                onTap: () async {
                  await rust_api.saveServerConfig(
                    config: ServerConfig(
                      baseUrl: _serverUrlCtrl.text,
                      clientToken: _serverTokenCtrl.text,
                    ),
                  );
                  _flashStatus(tr(lang, 'settingsAiServerSaved'));
                },
                child: Text(tr(lang, 'settingsAiSaveServer')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: UiAccentButton(
                minHeight: 42,
                onTap: _checkStatus == 'checking'
                    ? null
                    : () async {
                        setState(() {
                          _checkStatus = 'checking';
                          _checkMsg = '';
                        });
                        try {
                          final cfg = await rust_api.saveServerConfig(
                            config: ServerConfig(
                              baseUrl: _serverUrlCtrl.text,
                              clientToken: _serverTokenCtrl.text,
                            ),
                          );
                          final msg = await GeminiApiClient.testConnection(cfg);
                          if (!mounted) return;
                          setState(() {
                            _checkStatus = 'ok';
                            _checkMsg = msg;
                          });
                        } catch (e) {
                          if (!mounted) return;
                          setState(() {
                            _checkStatus = 'error';
                            _checkMsg = e.toString().replaceFirst('Exception: ', '');
                          });
                        }
                      },
                child: Text(
                  _checkStatus == 'checking'
                      ? tr(lang, 'settingsAiTestingBtn')
                      : tr(lang, 'settingsAiTestBtn'),
                ),
              ),
            ),
          ],
        ),
        if (_checkMsg.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _checkStatus == 'ok' ? tokens.colorSuccessSoft : tokens.colorDangerSoft,
              borderRadius: BorderRadius.circular(tokens.radiusControl),
              border: Border.all(
                color: _checkStatus == 'ok' ? tokens.colorSuccessBorder : tokens.colorDangerBorder,
              ),
            ),
            child: Text(
              _checkMsg,
              style: TextStyle(
                fontSize: 12,
                color: _checkStatus == 'ok' ? tokens.colorSuccess : tokens.colorDanger,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildProfileSection(ResolvedThemeTokens tokens, String lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tr(lang, 'settingsAppTitleLabel'),
          style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
        ),
        const SizedBox(height: 4),
        UiInset(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: TextField(
            controller: _appTitleCtrl,
            style: TextStyle(fontSize: 14, color: tokens.textPrimary),
            decoration: const InputDecoration(isDense: true, border: InputBorder.none),
            onChanged: (v) => widget.onUpdateSettings(_patchSettings(appTitle: v)),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          tr(lang, 'settingsNicknameLabel'),
          style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
        ),
        const SizedBox(height: 4),
        UiInset(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: TextField(
            controller: _nicknameCtrl,
            style: TextStyle(fontSize: 14, color: tokens.textPrimary),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: tr(lang, 'settingsNicknamePlaceholder'),
              hintStyle: TextStyle(color: tokens.textMuted),
            ),
            onChanged: (v) => widget.onUpdateSettings(_patchSettings(nickname: v)),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          tr(lang, 'settingsExportImport'),
          style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
        ),
        const SizedBox(height: 8),
        UiOutlineButton(
          minHeight: 42,
          onTap: () => _exportJson(allData: false),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.download, size: 15, color: tokens.accentText),
              const SizedBox(width: 8),
              Text(tr(lang, 'settingsExportSettings')),
            ],
          ),
        ),
        const SizedBox(height: 8),
        UiOutlineButton(
          minHeight: 42,
          onTap: () => _exportJson(allData: true),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.download, size: 15, color: tokens.accentText),
              const SizedBox(width: 8),
              Text(tr(lang, 'settingsExportAll')),
            ],
          ),
        ),
        const SizedBox(height: 8),
        UiOutlineButton(
          minHeight: 42,
          onTap: _importJson,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.upload, size: 15, color: tokens.accentText),
              const SizedBox(width: 8),
              Text(tr(lang, 'settingsImportJson')),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () async {
            if (!_confirmClear) {
              setState(() => _confirmClear = true);
              Future.delayed(const Duration(seconds: 4), () {
                if (mounted) setState(() => _confirmClear = false);
              });
              return;
            }
            final reset = await rust_api.clearAllData();
            widget.onUpdateSettings(reset);
            setState(() => _confirmClear = false);
            _flashStatus(tr(lang, 'settingsDataResetDone'));
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _confirmClear ? const Color(0xFFE11D48) : tokens.colorDangerSoft,
              borderRadius: BorderRadius.circular(tokens.radiusControl),
              border: Border.all(color: tokens.colorDangerBorder),
            ),
            child: Text(
              _confirmClear ? tr(lang, 'settingsClearConfirm') : tr(lang, 'settingsClearAllData'),
              style: TextStyle(
                fontSize: 13 * tokens.textScale,
                fontWeight: FontWeight.w600,
                color: _confirmClear ? Colors.white : tokens.colorDanger,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ToggleTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool checked;
  final VoidCallback onTap;

  const _ToggleTile({
    required this.title,
    required this.subtitle,
    required this.checked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: UiInset(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13 * tokens.textScale,
                      fontWeight: FontWeight.w500,
                      color: tokens.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5 * tokens.textScale,
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 48,
              height: 28,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: checked ? tokens.accent : tokens.bgElevated,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: checked ? Colors.transparent : tokens.borderStrong),
              ),
              alignment: checked ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

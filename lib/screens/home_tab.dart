import 'dart:async';
import 'dart:math' as math;
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../data/assessments.dart';
import '../i18n/app_translations.dart';
import '../src/rust/api.dart' as rust_api;
import '../src/rust/models.dart';
import '../theme/theme_presets.dart';
import '../widgets/ui_primitives.dart';

const List<String> _weekdayOrder = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat'];

class HomeTab extends StatefulWidget {
  final AppSettings settings;
  final ScrollController scrollController;
  final bool isActive;
  final ValueChanged<String> onNavigateTab;
  final PomodoroSnapshot pomodoro;
  final ValueChanged<String> onSelectPomoPreset;
  final ValueChanged<String> onSwitchPomoPhase;
  final VoidCallback onTogglePomoRunning;
  final VoidCallback onResetPomo;

  const HomeTab({
    super.key,
    required this.settings,
    required this.scrollController,
    this.isActive = true,
    required this.onNavigateTab,
    required this.pomodoro,
    required this.onSelectPomoPreset,
    required this.onSwitchPomoPhase,
    required this.onTogglePomoRunning,
    required this.onResetPomo,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  Timer? _clockTimer;
  DateTime _now = DateTime.now();
  LiveScheduleStatus? _live;
  WeeklySchedule _schedule = const WeeklySchedule(
    mon: [],
    tue: [],
    wed: [],
    thu: [],
    fri: [],
    sat: [],
  );
  Map<String, WeeklySchedule> _weeklyMap = const {};
  WeeklyTutorSchedule _tutorSchedule = const WeeklyTutorSchedule(
    mon: [],
    tue: [],
    wed: [],
    thu: [],
    fri: [],
    sat: [],
  );
  String _currentWeekIso = '';
  String _longDate = '';
  final TextEditingController _notesController = TextEditingController();
  bool _notesLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadData();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !widget.isActive) return;
      setState(() => _now = DateTime.now());
      _refreshLive();
    });
  }

  @override
  void didUpdateWidget(covariant HomeTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      setState(() => _now = DateTime.now());
      _refreshDateAndLive();
    } else if (oldWidget.settings.language != widget.settings.language) {
      _refreshDateAndLive();
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final weekIso = await rust_api.getCurrentWeekStartIso();
    final results = await Future.wait([
      rust_api.getEffectiveScheduleForWeek(weekStartIso: weekIso),
      rust_api.getWeeklySchedulesMap(),
      rust_api.getTutorSchedule(),
      rust_api.getLiveScheduleStatus(),
      rust_api.getTodayLongDate(lang: widget.settings.language),
      rust_api.getQuickNotes(),
    ]);
    if (!mounted) return;
    final eff = results[0] as WeeklySchedule;
    final weeklyMap = results[1] as Map<String, WeeklySchedule>;
    final tutor = results[2] as WeeklyTutorSchedule;
    final live = results[3] as LiveScheduleStatus;
    final longDate = results[4] as String;
    final notes = results[5] as String;
    setState(() {
      _currentWeekIso = weekIso;
      _schedule = eff;
      _weeklyMap = weeklyMap;
      _tutorSchedule = tutor;
      _live = live;
      _longDate = longDate;
      if (!_notesLoaded) {
        _notesController.text = notes;
        _notesLoaded = true;
      }
    });
  }

  Future<void> _refreshDateAndLive() async {
    final longDate = await rust_api.getTodayLongDate(lang: widget.settings.language);
    final live = await rust_api.getLiveScheduleStatus();
    if (!mounted) return;
    setState(() {
      _longDate = longDate;
      _live = live;
    });
  }

  Future<void> _refreshLive() async {
    final live = await rust_api.getLiveScheduleStatus();
    if (!mounted) return;
    setState(() => _live = live);
  }

  String _todayWeekdayKey() {
    return switch (_now.weekday) {
      DateTime.monday => 'mon',
      DateTime.tuesday => 'tue',
      DateTime.wednesday => 'wed',
      DateTime.thursday => 'thu',
      DateTime.friday => 'fri',
      DateTime.saturday => 'sat',
      _ => 'sun',
    };
  }

  List<LessonItem> _lessonsForDay(WeeklySchedule s, String day) {
    return switch (day) {
      'mon' => s.mon,
      'tue' => s.tue,
      'wed' => s.wed,
      'thu' => s.thu,
      'fri' => s.fri,
      'sat' => s.sat,
      _ => const [],
    };
  }

  WeeklySchedule _replaceDayLessons(WeeklySchedule s, String day, List<LessonItem> next) {
    return WeeklySchedule(
      mon: day == 'mon' ? next : s.mon,
      tue: day == 'tue' ? next : s.tue,
      wed: day == 'wed' ? next : s.wed,
      thu: day == 'thu' ? next : s.thu,
      fri: day == 'fri' ? next : s.fri,
      sat: day == 'sat' ? next : s.sat,
    );
  }

  List<TutorSessionItem> _tutorForDay(WeeklyTutorSchedule s, String day) {
    return switch (day) {
      'mon' => s.mon,
      'tue' => s.tue,
      'wed' => s.wed,
      'thu' => s.thu,
      'fri' => s.fri,
      'sat' => s.sat,
      _ => const [],
    };
  }

  WeeklyTutorSchedule _replaceTutorDay(
    WeeklyTutorSchedule s,
    String day,
    List<TutorSessionItem> next,
  ) {
    return WeeklyTutorSchedule(
      mon: day == 'mon' ? next : s.mon,
      tue: day == 'tue' ? next : s.tue,
      wed: day == 'wed' ? next : s.wed,
      thu: day == 'thu' ? next : s.thu,
      fri: day == 'fri' ? next : s.fri,
      sat: day == 'sat' ? next : s.sat,
    );
  }

  Future<void> _toggleHomeworkDone(String lessonId) async {
    final todayKey = _todayWeekdayKey();
    final targetDay = todayKey == 'sun' ? 'mon' : todayKey;
    final currentList = _lessonsForDay(_schedule, targetDay);
    final updatedList = currentList
        .map(
          (l) => l.id == lessonId
              ? LessonItem(
                  id: l.id,
                  number: l.number,
                  startTime: l.startTime,
                  endTime: l.endTime,
                  subject: l.subject,
                  room: l.room,
                  homework: l.homework,
                  done: !l.done,
                  assessmentType: l.assessmentType,
                  assessmentNote: l.assessmentNote,
                )
              : l,
        )
        .toList();
    final nextSched = _replaceDayLessons(_schedule, targetDay, updatedList);
    setState(() => _schedule = nextSched);

    if (_weeklyMap.containsKey(_currentWeekIso)) {
      final nextMap = Map<String, WeeklySchedule>.from(_weeklyMap);
      nextMap[_currentWeekIso] = nextSched;
      _weeklyMap = nextMap;
      await rust_api.saveWeeklySchedulesMap(map: nextMap);
    } else {
      await rust_api.saveSchedule(schedule: nextSched);
    }
    await _refreshLive();
  }

  Future<void> _toggleTutorDone(String day, String sessionId) async {
    final list = _tutorForDay(_tutorSchedule, day);
    final updated = list
        .map(
          (s) => s.id == sessionId
              ? TutorSessionItem(
                  id: s.id,
                  startTime: s.startTime,
                  endTime: s.endTime,
                  title: s.title,
                  category: s.category,
                  person: s.person,
                  place: s.place,
                  note: s.note,
                  done: !s.done,
                )
              : s,
        )
        .toList();
    final next = _replaceTutorDay(_tutorSchedule, day, updated);
    setState(() => _tutorSchedule = next);
    await rust_api.saveTutorSchedule(schedule: next);
  }

  String _formatHHMM(String hhmm) {
    if (!hhmm.contains(':') || widget.settings.clockFormat == '24h') return hhmm;
    final parts = hhmm.split(':');
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return hhmm;
    final period = h >= 12 ? 'PM' : 'AM';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${m.toString().padLeft(2, '0')} $period';
  }

  String _formatMMSS(int totalSeconds) {
    final clamped = math.max(0, totalSeconds);
    final hrs = clamped ~/ 3600;
    final mins = (clamped % 3600) ~/ 60;
    final secs = clamped % 60;
    if (hrs > 0) {
      return '${hrs.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  int _parseSeconds(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return 0;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return h * 3600 + m * 60;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final lang = widget.settings.language;
    final blocks = widget.settings.homeBlocks;
    final showTutor = blocks.tutor && widget.settings.tutorModeEnabled;
    final hasTop = blocks.clock || blocks.countdown;
    final hasRight = blocks.lessons ||
        blocks.homework ||
        blocks.assessments ||
        showTutor ||
        blocks.pomodoro ||
        blocks.quickNotes;

    if (!hasTop && !hasRight) {
      return SingleChildScrollView(
        controller: widget.scrollController,
        padding: const EdgeInsets.fromLTRB(15, 40, 15, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: UiCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tr(lang, 'homeAllHiddenTitle'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 18 * tokens.textScale,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr(lang, 'homeAllHiddenDesc'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14 * tokens.textScale,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  UiAccentButton(
                    onTap: () => widget.onNavigateTab('settings'),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.slidersHorizontal, size: 16),
                        const SizedBox(width: 8),
                        Text(tr(lang, 'homeOpenSettings')),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final live = _live;
    final todayKey = _todayWeekdayKey();
    final hwDay = todayKey == 'sun' ? 'mon' : todayKey;
    final hwLessons = _lessonsForDay(_schedule, hwDay)
        .where((l) => l.homework.trim().isNotEmpty)
        .toList()
      ..sort((a, b) => a.number.compareTo(b.number));
    final hwDoneCount = hwLessons.where((l) => l.done).length;

    // Weekly assessments
    final startIdx = todayKey == 'sun' ? 0 : math.max(0, _weekdayOrder.indexOf(todayKey));
    final orderedDays = [
      ..._weekdayOrder.sublist(startIdx),
      ..._weekdayOrder.sublist(0, startIdx),
    ];
    final assessCounts = <String, int>{
      for (final a in assessmentList) a.id: 0,
    };
    final upcomingAssessments = <({String day, bool isToday, LessonItem lesson})>[];
    for (final d in orderedDays) {
      final list = List<LessonItem>.from(_lessonsForDay(_schedule, d))
        ..sort((a, b) => a.number.compareTo(b.number));
      for (final lesson in list) {
        final at = lesson.assessmentType;
        if (at != null && at.isNotEmpty) {
          assessCounts[at] = (assessCounts[at] ?? 0) + 1;
          upcomingAssessments.add((day: d, isToday: d == todayKey, lesson: lesson));
        }
      }
    }

    // Tutor display
    String tutorDay = hwDay;
    bool tutorIsToday = hwDay == todayKey;
    List<TutorSessionItem> tutorSessions = const [];
    for (final d in orderedDays) {
      final list = _tutorForDay(_tutorSchedule, d);
      if (list.isNotEmpty) {
        tutorDay = d;
        tutorIsToday = d == todayKey;
        tutorSessions = List<TutorSessionItem>.from(list)
          ..sort((a, b) => a.startTime.compareTo(b.startTime));
        break;
      }
    }

    final gap = tokens.cardGap;
    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW >= 1024 && hasTop && hasRight;
    final isSm = screenW >= 640;

    final leftColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (blocks.clock) _buildClockBlock(tokens),
        if (blocks.clock && blocks.countdown) SizedBox(height: gap),
        if (blocks.countdown && live != null) _buildHeroCountdown(tokens, lang, live),
      ],
    );

    final rightWidgets = <Widget>[
      if (blocks.lessons && live != null) _buildLessonsCard(tokens, lang, live),
      if (blocks.assessments)
        _buildAssessmentsCard(tokens, lang, assessCounts, upcomingAssessments),
      if (blocks.homework)
        _buildHomeworkCard(tokens, lang, todayKey, hwLessons, hwDoneCount),
      if (showTutor)
        _buildTutorCard(tokens, lang, tutorDay, tutorIsToday, tutorSessions),
      if (blocks.pomodoro || blocks.quickNotes)
        if (isSm && blocks.pomodoro && blocks.quickNotes)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildPomodoroCard(tokens, lang)),
              SizedBox(width: gap),
              Expanded(child: _buildQuickNotesCard(tokens, lang)),
            ],
          )
        else ...[
          if (blocks.pomodoro) _buildPomodoroCard(tokens, lang),
          if (blocks.pomodoro && blocks.quickNotes) SizedBox(height: gap),
          if (blocks.quickNotes) _buildQuickNotesCard(tokens, lang),
        ],
    ];

    final rightColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < rightWidgets.length; i++) ...[
          if (i > 0) SizedBox(height: gap),
          rightWidgets[i],
        ],
      ],
    );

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
          child: isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 360, child: leftColumn),
                    SizedBox(width: gap),
                    Expanded(child: rightColumn),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (hasTop) leftColumn,
                    if (hasTop && hasRight) SizedBox(height: gap),
                    if (hasRight) rightColumn,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildClockBlock(ResolvedThemeTokens tokens) {
    final is12h = widget.settings.clockFormat == '12h';
    final h = _now.hour;
    final hDisp = is12h ? (h % 12 == 0 ? 12 : h % 12) : h;
    final timeStr = '${hDisp.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}';
    final secStr = _now.second.toString().padLeft(2, '0');
    final period = is12h ? (h >= 12 ? 'PM' : 'AM') : null;

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 2),
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                timeStr,
                style: GoogleFonts.outfit(
                  fontSize: 50 * tokens.textScale,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                  letterSpacing: -1.0,
                  color: tokens.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (period != null || widget.settings.showClockSeconds) ...[
                const SizedBox(width: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (period != null)
                      Text(
                        period,
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.accentText,
                        ),
                      ),
                    if (widget.settings.showClockSeconds)
                      Text(
                        secStr,
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 18 * tokens.textScale,
                          fontWeight: FontWeight.w500,
                          color: tokens.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _longDate,
            style: TextStyle(
              fontSize: 13 * tokens.textScale,
              fontWeight: FontWeight.w500,
              color: tokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCountdown(
    ResolvedThemeTokens tokens,
    String lang,
    LiveScheduleStatus live,
  ) {
    final (kicker, headline, ringLabel, statusLine, detailLine, leftLabel, rightLabel) =
        _resolveLiveTexts(lang, live);

    final isBreak = live.kind == 'break';
    final gradStart = isBreak
        ? const Color(0xFF0A6E53)
        : Color.lerp(const Color(0xFF131121), tokens.accent, 0.52)!;
    final gradEnd = isBreak
        ? const Color(0xFF074636)
        : Color.lerp(const Color(0xFF0B0A14), tokens.accent, 0.26)!;

    final leftVal = live.leftStatValue.contains(':')
        ? _formatHHMM(live.leftStatValue)
        : live.leftStatValue;
    final rightVal = live.rightStatValue.contains(':')
        ? _formatHHMM(live.rightStatValue)
        : live.rightStatValue;

    final glowColor = isBreak
        ? const Color(0xFF34D399).withValues(alpha: 0.34)
        : Color.lerp(tokens.accent, Colors.white, 0.14)!.withValues(alpha: 0.48);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: const Alignment(-0.6, -1.0),
          end: const Alignment(0.6, 1.0),
          colors: [gradStart, gradEnd],
        ),
        borderRadius: BorderRadius.circular(tokens.radiusCard),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.48),
            blurRadius: 36,
            spreadRadius: -18,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(tokens.radiusCard),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.64, -1.0),
                    radius: 1.25,
                    colors: [glowColor, Colors.transparent],
                    stops: const [0.0, 0.58],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(tokens.cardPad),
              child: Column(
                children: [
          Text(
            kicker.toUpperCase(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11 * tokens.textScale,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.3,
              color: Colors.white.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            headline,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 24 * tokens.textScale,
              fontWeight: FontWeight.w700,
              height: 1.2,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 184,
            height: 184,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(184, 184),
                  painter: _HeroRingPainter(progress: live.progress / 100.0),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        live.remainingSeconds > 0
                            ? _formatMMSS(live.remainingSeconds.toInt())
                            : '00:00',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 33,
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                          letterSpacing: -0.5,
                          color: Colors.white,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 6),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 120),
                        child: Text(
                          ringLabel,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            height: 1.25,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            statusLine,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 15 * tokens.textScale,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detailLine,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12 * tokens.textScale,
              color: Colors.white.withValues(alpha: 0.80),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _HeroStatBox(
                  label: leftLabel,
                  value: leftVal,
                  radius: tokens.radiusControl,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeroStatBox(
                  label: rightLabel,
                  value: rightVal,
                  radius: tokens.radiusControl,
                ),
              ),
            ],
          ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  (String, String, String, String, String, String, String) _resolveLiveTexts(
    String lang,
    LiveScheduleStatus live,
  ) {
    final remMin = (live.remainingSeconds / 60.0).ceil();
    switch (live.kind) {
      case 'weekend':
        final detail = live.monCount > 0
            ? tr(lang, 'liveWeekendDetail', {
                'time': live.monFirstStart,
                'subject': live.nextSubject ?? '',
              })
            : tr(lang, 'liveWeekendDetailEmpty');
        return (
          tr(lang, 'sunFull'),
          tr(lang, 'liveWeekendHeadline'),
          tr(lang, 'liveWeekendRing'),
          tr(lang, 'liveWeekendStatus'),
          detail,
          tr(lang, 'liveFirstMon'),
          tr(lang, 'liveLessonsMon'),
        );
      case 'before':
        final n = live.nextLessonNumber ?? 1;
        final room = live.nextRoom;
        final kicker = room != null && room.isNotEmpty
            ? '${tr(lang, 'liveSoonLesson', {'n': n})} · $room'
            : tr(lang, 'liveSoonLesson', {'n': n});
        return (
          kicker,
          live.nextSubject ?? '',
          tr(lang, 'liveUntilStart'),
          tr(lang, 'liveFirstLesson', {'subject': live.nextSubject ?? ''}),
          tr(lang, 'liveStartsIn', {'m': remMin}),
          tr(lang, 'liveLessonStart'),
          tr(lang, 'liveLessonsEnd'),
        );
      case 'lesson':
        final n = live.lessonNumber ?? 1;
        final room = live.currentRoom;
        final kicker = room != null && room.isNotEmpty
            ? '${tr(lang, 'liveLessonPrefix', {'n': n})} · $room'
            : tr(lang, 'liveLessonPrefix', {'n': n});
        final hasNext = live.nextSubject != null;
        return (
          kicker,
          live.currentSubject ?? '',
          hasNext ? tr(lang, 'liveUntilBreak') : tr(lang, 'liveUntilLessonEnd'),
          tr(lang, 'liveNowPlaying', {'subject': live.currentSubject ?? ''}),
          hasNext
              ? tr(lang, 'liveNextBreak', {'m': remMin, 'subject': live.nextSubject ?? ''})
              : tr(lang, 'liveLastLesson', {'m': remMin}),
          hasNext ? tr(lang, 'liveLessonEnd') : tr(lang, 'liveStart'),
          tr(lang, 'liveLessonsEnd'),
        );
      case 'break':
        final n = live.lessonNumber ?? 1;
        final nextN = live.nextLessonNumber ?? (n + 1);
        final room = live.nextRoom;
        final nextLine = tr(lang, 'liveNextPrefix', {'subject': live.nextSubject ?? ''}) +
            (room != null && room.isNotEmpty ? ' ($room)' : '');
        return (
          tr(lang, 'liveBreakAfter', {'n': n}),
          tr(lang, 'liveBreakHeadline'),
          tr(lang, 'liveUntilBreakEnd'),
          nextLine,
          tr(lang, 'liveUntilLessonStart', {'n': nextN, 'm': remMin}),
          tr(lang, 'liveLessonStart'),
          tr(lang, 'liveLessonsEnd'),
        );
      default:
        if (live.todayLessons.isEmpty) {
          return (
            tr(lang, 'navSchedule'),
            tr(lang, 'liveNoLessonsHeadline'),
            tr(lang, 'liveNoLessonsRing'),
            tr(lang, 'liveNoLessonsStatus'),
            tr(lang, 'liveNoLessonsDetail'),
            tr(lang, 'liveStart'),
            tr(lang, 'liveEnd'),
          );
        }
        return (
          tr(lang, 'liveTotalLessons', {'n': live.todayLessons.length}),
          tr(lang, 'liveLessonsOverHeadline'),
          tr(lang, 'liveLessonsOverRing'),
          tr(lang, 'liveLessonsOverStatus'),
          tr(lang, 'liveLastBell', {'time': live.rightStatValue}),
          tr(lang, 'liveStart'),
          tr(lang, 'liveLessonsEnd'),
        );
    }
  }

  Widget _buildLessonsCard(
    ResolvedThemeTokens tokens,
    String lang,
    LiveScheduleStatus live,
  ) {
    final nowSec = _now.hour * 3600 + _now.minute * 60 + _now.second;

    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(lang, 'homeTodayLessons'),
                      style: GoogleFonts.outfit(
                        fontSize: 16 * tokens.textScale,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Text(
                      live.todayLessons.isNotEmpty
                          ? tr(lang, 'homeTotalCount', {'n': live.todayLessons.length})
                          : tr(lang, 'homeFreeDay'),
                      style: TextStyle(
                        fontSize: 12 * tokens.textScale,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              UiOutlineButton(
                minHeight: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                onTap: () => widget.onNavigateTab('schedule'),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tr(lang, 'navSchedule'),
                      style: TextStyle(
                        fontSize: 12 * tokens.textScale,
                        fontWeight: FontWeight.w500,
                        color: tokens.accentText,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(LucideIcons.arrowRight, size: 14, color: tokens.accentText),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (live.todayLessons.isEmpty)
            UiInset(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    tr(lang, 'homeNoLessonsToday'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14 * tokens.textScale,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  UiAccentButton(
                    minHeight: 44,
                    onTap: () => widget.onNavigateTab('schedule'),
                    child: Text(tr(lang, 'homeOpenSchedule')),
                  ),
                ],
              ),
            )
          else
            UiInset(
              child: ClipRRect(
                borderRadius: BorderRadius.circular((tokens.radiusControl - 1).clamp(4.0, 24.0)),
                child: Column(
                  children: [
                    for (int i = 0; i < live.todayLessons.length; i++) ...[
                      if (i > 0) Container(height: 1, color: tokens.borderSubtle),
                      _buildLessonRow(tokens, lang, live.todayLessons[i], live, nowSec),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLessonRow(
    ResolvedThemeTokens tokens,
    String lang,
    LessonItem lesson,
    LiveScheduleStatus live,
    int nowSec,
  ) {
    final startSec = _parseSeconds(lesson.startTime);
    final endSec = _parseSeconds(lesson.endTime);
    final isCurrent = nowSec >= startSec && nowSec < endSec;
    final isPast = nowSec >= endSec;
    final isNext = !isCurrent && live.nextLesson?.id == lesson.id;
    final assessment = lesson.assessmentType != null && lesson.assessmentType!.isNotEmpty
        ? getAssessmentMeta(lesson.assessmentType!, lang)
        : null;
    final startDisp = _formatHHMM(lesson.startTime);
    final endDisp = _formatHHMM(lesson.endTime);

    return Container(
      color: isCurrent ? tokens.accentSoft : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isCurrent ? tokens.accent : tokens.bgSurface,
              borderRadius: BorderRadius.circular(tokens.radiusControl),
              border: isCurrent ? null : Border.all(color: tokens.borderSubtle),
            ),
            alignment: Alignment.center,
            child: isPast
                ? Icon(LucideIcons.check, size: 14, color: tokens.textMuted)
                : Text(
                    '${lesson.number}',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isCurrent ? tokens.accentFg : tokens.textPrimary,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      lesson.subject,
                      style: TextStyle(
                        fontSize: 14 * tokens.textScale,
                        fontWeight: FontWeight.w500,
                        color: isPast ? tokens.textMuted : tokens.textPrimary,
                      ),
                    ),
                    if (assessment != null)
                      Text(
                        '• ${assessment.shortLabel}',
                        style: TextStyle(
                          fontSize: 11 * tokens.textScale,
                          fontWeight: FontWeight.w600,
                          color: assessment.color,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '$startDisp–$endDisp',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 12 * tokens.textScale,
                        color: tokens.textSecondary,
                      ),
                    ),
                    if (lesson.room.isNotEmpty) ...[
                      Text('·', style: TextStyle(color: tokens.textSecondary, fontSize: 12)),
                      Text(
                        lesson.room,
                        style: TextStyle(
                          fontSize: 12 * tokens.textScale,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
                if (assessment != null && (lesson.assessmentNote?.trim().isNotEmpty ?? false))
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      lesson.assessmentNote!.trim(),
                      style: TextStyle(
                        fontSize: 11 * tokens.textScale,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isCurrent)
            Text(
              tr(lang, 'homeStatusNow'),
              style: TextStyle(
                fontSize: 12 * tokens.textScale,
                fontWeight: FontWeight.w600,
                color: tokens.accentText,
              ),
            )
          else if (isNext)
            Text(
              tr(lang, 'homeStatusNext'),
              style: TextStyle(
                fontSize: 12 * tokens.textScale,
                fontWeight: FontWeight.w500,
                color: tokens.textPrimary,
              ),
            )
          else if (isPast)
            Text(
              tr(lang, 'homeStatusPast'),
              style: TextStyle(
                fontSize: 12 * tokens.textScale,
                color: tokens.textMuted,
              ),
            )
          else
            Text(
              startDisp,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 12 * tokens.textScale,
                color: tokens.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAssessmentsCard(
    ResolvedThemeTokens tokens,
    String lang,
    Map<String, int> counts,
    List<({String day, bool isToday, LessonItem lesson})> upcoming,
  ) {
    final total = upcoming.length;
    final isWide = MediaQuery.sizeOf(context).width >= 640;

    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeader(
            icon: LucideIcons.clipboardCheck,
            title: tr(lang, 'homeAssessmentsTitle'),
            subtitle: total > 0
                ? tr(lang, 'homeAssessmentsPlanned', {'n': total})
                : tr(lang, 'homeAssessmentsEmptyHint'),
            actionLabel: tr(lang, 'open'),
            onAction: () => widget.onNavigateTab('schedule'),
          ),
          const SizedBox(height: 12),
          if (total == 0)
            UiInset(
              padding: const EdgeInsets.all(14),
              child: Text(
                tr(lang, 'homeAssessmentsDesc'),
                style: TextStyle(
                  fontSize: 12 * tokens.textScale,
                  height: 1.5,
                  color: tokens.textSecondary,
                ),
              ),
            )
          else ...[
            GridView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isWide ? 5 : 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: 40,
              ),
              itemCount: assessmentList.length,
              itemBuilder: (_, idx) {
                final meta = getAssessmentMeta(assessmentList[idx].id, lang);
                final count = counts[meta.id] ?? 0;
                return UiInset(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  borderColor: count > 0 ? meta.color.withValues(alpha: 0.30) : null,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          meta.shortLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11 * tokens.textScale,
                            fontWeight: FontWeight.w600,
                            color: count > 0 ? meta.color : tokens.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$count',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 12 * tokens.textScale,
                          fontWeight: FontWeight.w700,
                          color: count > 0 ? tokens.textPrimary : tokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            UiInset(
              child: Column(
                children: [
                  for (int i = 0; i < math.min(6, upcoming.length); i++) ...[
                    if (i > 0) Container(height: 1, color: tokens.borderSubtle),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    Text(
                                      getAssessmentMeta(
                                        upcoming[i].lesson.assessmentType!,
                                        lang,
                                      ).shortLabel,
                                      style: TextStyle(
                                        fontSize: 12 * tokens.textScale,
                                        fontWeight: FontWeight.w600,
                                        color: getAssessmentMeta(
                                          upcoming[i].lesson.assessmentType!,
                                          lang,
                                        ).color,
                                      ),
                                    ),
                                    Text(
                                      upcoming[i].lesson.subject,
                                      style: TextStyle(
                                        fontSize: 14 * tokens.textScale,
                                        fontWeight: FontWeight.w500,
                                        color: tokens.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                if (upcoming[i].lesson.assessmentNote?.trim().isNotEmpty ?? false)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      upcoming[i].lesson.assessmentNote!.trim(),
                                      style: TextStyle(
                                        fontSize: 12 * tokens.textScale,
                                        color: tokens.textSecondary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                upcoming[i].isToday
                                    ? tr(lang, 'today')
                                    : getWeekdayName(upcoming[i].day, lang),
                                style: TextStyle(
                                  fontSize: 12 * tokens.textScale,
                                  fontWeight: FontWeight.w600,
                                  color: upcoming[i].isToday
                                      ? tokens.accentText
                                      : tokens.textPrimary,
                                ),
                              ),
                              Text(
                                _formatHHMM(upcoming[i].lesson.startTime),
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 11 * tokens.textScale,
                                  color: tokens.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHomeworkCard(
    ResolvedThemeTokens tokens,
    String lang,
    String todayKey,
    List<LessonItem> hwLessons,
    int hwDoneCount,
  ) {
    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeader(
            icon: LucideIcons.bookOpen,
            title: todayKey == 'sun' ? tr(lang, 'homeHwMonday') : tr(lang, 'homeHwTitle'),
            subtitle: hwLessons.isNotEmpty
                ? tr(lang, 'homeHwDoneCount', {'done': hwDoneCount, 'total': hwLessons.length})
                : tr(lang, 'homeHwEmpty'),
            actionLabel: tr(lang, 'editLabel'),
            actionMinHeight: 44,
            onAction: () => widget.onNavigateTab('schedule'),
          ),
          const SizedBox(height: 12),
          if (hwLessons.isEmpty)
            UiInset(
              padding: const EdgeInsets.all(14),
              child: Text(
                tr(lang, 'homeHwEmptyHint'),
                style: TextStyle(
                  fontSize: 12 * tokens.textScale,
                  color: tokens.textSecondary,
                ),
              ),
            )
          else
            Column(
              children: [
                for (int i = 0; i < hwLessons.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _ChecklistRow(
                    checked: hwLessons[i].done,
                    title: hwLessons[i].subject,
                    body: hwLessons[i].homework,
                    onTap: () => _toggleHomeworkDone(hwLessons[i].id),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildTutorCard(
    ResolvedThemeTokens tokens,
    String lang,
    String tutorDay,
    bool tutorIsToday,
    List<TutorSessionItem> sessions,
  ) {
    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionHeader(
            icon: LucideIcons.users,
            title: tr(lang, 'homeTutorTitle'),
            subtitle: sessions.isNotEmpty
                ? (tutorIsToday
                    ? tr(lang, 'homeTutorToday', {'n': sessions.length})
                    : tr(lang, 'homeTutorNearest', {
                        'day': getWeekdayName(tutorDay, lang, full: true),
                        'n': sessions.length,
                      }))
                : tr(lang, 'homeTutorEmpty'),
            actionLabel: tr(lang, 'open'),
            actionMinHeight: 44,
            onAction: () => widget.onNavigateTab('schedule'),
          ),
          const SizedBox(height: 12),
          if (sessions.isEmpty)
            UiInset(
              padding: const EdgeInsets.all(14),
              child: Text(
                tr(lang, 'homeTutorEmptyHint'),
                style: TextStyle(
                  fontSize: 12 * tokens.textScale,
                  color: tokens.textSecondary,
                ),
              ),
            )
          else
            Column(
              children: [
                for (int i = 0; i < sessions.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _TutorSessionRow(
                    session: sessions[i],
                    cat: getTutorCategoryMeta(sessions[i].category, lang),
                    timeRange:
                        '${_formatHHMM(sessions[i].startTime)}–${_formatHHMM(sessions[i].endTime)}',
                    onTap: () => _toggleTutorDone(tutorDay, sessions[i].id),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildPomodoroCard(ResolvedThemeTokens tokens, String lang) {
    final pomo = widget.pomodoro;
    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _IconBadge(icon: LucideIcons.timer),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr(lang, 'homePomoTitle'),
                  style: GoogleFonts.outfit(
                    fontSize: 16 * tokens.textScale,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              UiInset(
                padding: const EdgeInsets.all(2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: ['25/5', '45/10'].map((preset) {
                    final active = pomo.preset == preset;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => widget.onSelectPomoPreset(preset),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 34),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.center,
                        decoration: active
                            ? BoxDecoration(
                                color: tokens.accent,
                                borderRadius: BorderRadius.circular(tokens.radiusControl),
                              )
                            : null,
                        child: Text(
                          preset,
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: active ? tokens.accentFg : tokens.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          UiInset(
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                Expanded(
                  child: _PhaseTabButton(
                    label: tr(lang, 'homePomoFocus'),
                    active: pomo.phase == 'focus',
                    onTap: () => widget.onSwitchPomoPhase('focus'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _PhaseTabButton(
                    label: tr(lang, 'homePomoBreak'),
                    active: pomo.phase == 'break',
                    onTap: () => widget.onSwitchPomoPhase('break'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              _formatMMSS(pomo.secondsLeft.toInt()),
              style: GoogleFonts.jetBrainsMono(
                fontSize: 36,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
                letterSpacing: -0.5,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: tokens.bgInset,
              borderRadius: BorderRadius.circular(999),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: (pomo.progress / 100.0).clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  color: tokens.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: UiAccentButton(
                  minHeight: 44,
                  onTap: widget.onTogglePomoRunning,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(pomo.running ? LucideIcons.pause : LucideIcons.play, size: 16),
                      const SizedBox(width: 8),
                      Text(pomo.running ? tr(lang, 'homePomoPause') : tr(lang, 'homePomoStart')),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              UiOutlineButton(
                minHeight: 44,
                padding: EdgeInsets.zero,
                onTap: widget.onResetPomo,
                child: Icon(LucideIcons.rotateCcw, size: 16, color: tokens.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickNotesCard(ResolvedThemeTokens tokens, String lang) {
    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _IconBadge(icon: LucideIcons.stickyNote),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr(lang, 'homeNotesTitle'),
                  style: GoogleFonts.outfit(
                    fontSize: 16 * tokens.textScale,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              if (_notesController.text.isNotEmpty)
                UiOutlineButton(
                  minHeight: 38,
                  padding: EdgeInsets.zero,
                  onTap: () async {
                    _notesController.clear();
                    setState(() {});
                    await rust_api.saveQuickNotes(notes: '');
                  },
                  child: Icon(LucideIcons.trash2, size: 16, color: tokens.textSecondary),
                ),
            ],
          ),
          const SizedBox(height: 12),
          UiInset(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: TextField(
              controller: _notesController,
              minLines: 5,
              maxLines: 8,
              style: TextStyle(
                fontSize: 14 * tokens.textScale,
                color: tokens.textPrimary,
                height: 1.5,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: tr(lang, 'homeNotesPlaceholder'),
                hintStyle: TextStyle(
                  fontSize: 14 * tokens.textScale,
                  color: tokens.textMuted,
                ),
              ),
              onChanged: (val) {
                setState(() {});
                rust_api.saveQuickNotes(notes: val);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroRingPainter extends CustomPainter {
  final double progress;

  _HeroRingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    const center = Offset(92, 92);
    const radius = 74.0;

    // 24 precision ticks
    for (int i = 0; i < 24; i++) {
      final angle = (i / 24.0) * 2 * math.pi - math.pi / 2;
      final isMajor = i % 6 == 0;
      final r1 = isMajor ? 83.0 : 85.0;
      final r2 = 88.0;
      final p1 = Offset(center.dx + r1 * math.cos(angle), center.dy + r1 * math.sin(angle));
      final p2 = Offset(center.dx + r2 * math.cos(angle), center.dy + r2 * math.sin(angle));
      final tickPaint = Paint()
        ..color = Colors.white.withValues(alpha: isMajor ? 0.48 : 0.18)
        ..strokeWidth = isMajor ? 2.0 : 1.25
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p1, p2, tickPaint);
    }

    // Track
    final trackPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9.0;
    canvas.drawCircle(center, radius, trackPaint);

    // Active arc
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0) {
      final glowPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11.0
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      final arcPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9.0
        ..strokeCap = StrokeCap.round;
      final rect = Rect.fromCircle(center: center, radius: radius);
      final sweep = 2 * math.pi * clamped;
      canvas.drawArc(rect, -math.pi / 2, sweep, false, glowPaint);
      canvas.drawArc(rect, -math.pi / 2, sweep, false, arcPaint);
    }
  }

  @override
  bool shouldRepaint(_HeroRingPainter oldDelegate) => oldDelegate.progress != progress;
}

class _HeroStatBox extends StatelessWidget {
  final String label;
  final String value;
  final double radius;

  const _HeroStatBox({
    required this.label,
    required this.value,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.jetBrainsMono(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  final IconData icon;

  const _IconBadge({required this.icon});

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: tokens.accentSoft,
        borderRadius: BorderRadius.circular(tokens.radiusControl),
        border: Border.all(color: tokens.accentBorder),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 16, color: tokens.accentText),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final double actionMinHeight;
  final VoidCallback onAction;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
    this.actionMinHeight = 40,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    return Row(
      children: [
        _IconBadge(icon: icon),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.outfit(
                  fontSize: 16 * tokens.textScale,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12 * tokens.textScale,
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        UiOutlineButton(
          minHeight: actionMinHeight,
          onTap: onAction,
          child: Text(
            actionLabel,
            style: TextStyle(
              fontSize: 12 * tokens.textScale,
              fontWeight: FontWeight.w500,
              color: tokens.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  final bool checked;
  final String title;
  final String body;
  final VoidCallback onTap;

  const _ChecklistRow({
    required this.checked,
    required this.title,
    required this.body,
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 20,
              height: 20,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                color: checked ? tokens.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: checked ? tokens.accent : tokens.borderStrong),
              ),
              alignment: Alignment.center,
              child: checked
                  ? Icon(LucideIcons.check, size: 14, color: tokens.accentFg)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12 * tokens.textScale,
                      fontWeight: FontWeight.w600,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    body,
                    style: TextStyle(
                      fontSize: 14 * tokens.textScale,
                      color: checked ? tokens.textMuted : tokens.textPrimary,
                      decoration: checked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TutorSessionRow extends StatelessWidget {
  final TutorSessionItem session;
  final TutorCategoryMeta cat;
  final String timeRange;
  final VoidCallback onTap;

  const _TutorSessionRow({
    required this.session,
    required this.cat,
    required this.timeRange,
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 20,
              height: 20,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                color: session.done ? tokens.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: session.done ? tokens.accent : tokens.borderStrong),
              ),
              alignment: Alignment.center,
              child: session.done
                  ? Icon(LucideIcons.check, size: 14, color: tokens.accentFg)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          session.title,
                          style: TextStyle(
                            fontSize: 14 * tokens.textScale,
                            fontWeight: FontWeight.w500,
                            color: session.done ? tokens.textMuted : tokens.textPrimary,
                            decoration: session.done ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        timeRange,
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 12 * tokens.textScale,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 6,
                    children: [
                      Text(
                        cat.label,
                        style: TextStyle(
                          fontSize: 12 * tokens.textScale,
                          fontWeight: FontWeight.w600,
                          color: cat.color,
                        ),
                      ),
                      if (session.person.isNotEmpty)
                        Text(
                          '· ${session.person}',
                          style: TextStyle(
                            fontSize: 12 * tokens.textScale,
                            color: tokens.textSecondary,
                          ),
                        ),
                      if (session.place.isNotEmpty)
                        Text(
                          '· ${session.place}',
                          style: TextStyle(
                            fontSize: 12 * tokens.textScale,
                            color: tokens.textMuted,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhaseTabButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _PhaseTabButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 38),
        alignment: Alignment.center,
        decoration: active
            ? BoxDecoration(
                color: tokens.accent,
                borderRadius: BorderRadius.circular(tokens.radiusControl),
              )
            : null,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12 * tokens.textScale,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            color: active ? tokens.accentFg : tokens.textSecondary,
          ),
        ),
      ),
    );
  }
}

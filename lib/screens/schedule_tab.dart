import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../data/assessments.dart';
import '../i18n/app_translations.dart';
import '../services/alarm_service.dart';
import '../services/gemini_client.dart';
import '../src/rust/api.dart' as rust_api;
import '../src/rust/models.dart';
import '../theme/theme_presets.dart';
import '../widgets/confirm_modal.dart';
import '../widgets/ui_primitives.dart';
import 'tutor_schedule_panel.dart';

const List<String> _weekdays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat'];

class ScheduleTab extends StatefulWidget {
  final AppSettings settings;
  final ScrollController scrollController;
  final bool isActive;

  const ScheduleTab({
    super.key,
    required this.settings,
    required this.scrollController,
    this.isActive = true,
  });

  @override
  State<ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends State<ScheduleTab> {
  Timer? _timer;
  DateTime _now = DateTime.now();
  String _mode = 'school'; // 'school' | 'tutor'

  String _currentWeekIso = '';
  String _selectedWeekIso = '';
  String _weekRangeLabel = '';
  String _selectedDay = 'mon';

  WeeklySchedule _baseSchedule = const WeeklySchedule(
    mon: [],
    tue: [],
    wed: [],
    thu: [],
    fri: [],
    sat: [],
  );
  Map<String, WeeklySchedule> _weeklyMap = const {};
  List<BellSlot> _bells = const [];
  LiveScheduleStatus? _live;

  String? _editingHwId;
  final TextEditingController _editingHwCtrl = TextEditingController();
  String _aiToast = '';

  @override
  void initState() {
    super.initState();
    _selectedDay = _todayWeekday();
    _loadAll();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !widget.isActive) return;
      setState(() => _now = DateTime.now());
      _refreshLive();
    });
  }

  @override
  void didUpdateWidget(covariant ScheduleTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      setState(() => _now = DateTime.now());
      _refreshLive();
      _refreshWeekLabel();
    } else if (oldWidget.settings.language != widget.settings.language) {
      _refreshWeekLabel();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _editingHwCtrl.dispose();
    super.dispose();
  }

  String _todayWeekday() {
    return switch (DateTime.now().weekday) {
      DateTime.monday => 'mon',
      DateTime.tuesday => 'tue',
      DateTime.wednesday => 'wed',
      DateTime.thursday => 'thu',
      DateTime.friday => 'fri',
      DateTime.saturday => 'sat',
      _ => 'mon',
    };
  }

  Future<void> _loadAll() async {
    final weekIso = await rust_api.getCurrentWeekStartIso();
    final results = await Future.wait([
      rust_api.getSchedule(),
      rust_api.getWeeklySchedulesMap(),
      rust_api.getBells(),
      rust_api.getLiveScheduleStatus(),
      rust_api.getWeekRangeLabel(
        weekStartIso: weekIso,
        lang: widget.settings.language,
      ),
    ]);
    if (!mounted) return;
    final base = results[0] as WeeklySchedule;
    final wMap = results[1] as Map<String, WeeklySchedule>;
    final bells = results[2] as List<BellSlot>;
    final live = results[3] as LiveScheduleStatus;
    final label = results[4] as String;
    setState(() {
      _currentWeekIso = weekIso;
      if (_selectedWeekIso.isEmpty) _selectedWeekIso = weekIso;
      _weekRangeLabel = label;
      _baseSchedule = base;
      _weeklyMap = wMap;
      _bells = bells;
      _live = live;
    });
  }

  Future<void> _refreshLive() async {
    final live = await rust_api.getLiveScheduleStatus();
    if (!mounted) return;
    setState(() => _live = live);
  }

  Future<void> _refreshWeekLabel() async {
    if (_selectedWeekIso.isEmpty) return;
    final label = await rust_api.getWeekRangeLabel(
      weekStartIso: _selectedWeekIso,
      lang: widget.settings.language,
    );
    if (!mounted) return;
    setState(() => _weekRangeLabel = label);
  }

  Future<void> _shiftWeek(int delta) async {
    final next = await rust_api.shiftWeekIso(
      weekStartIso: _selectedWeekIso,
      deltaWeeks: delta,
    );
    final label = await rust_api.getWeekRangeLabel(
      weekStartIso: next,
      lang: widget.settings.language,
    );
    if (!mounted) return;
    setState(() {
      _selectedWeekIso = next;
      _weekRangeLabel = label;
    });
  }

  Future<void> _selectWeek(String iso) async {
    final label = await rust_api.getWeekRangeLabel(
      weekStartIso: iso,
      lang: widget.settings.language,
    );
    if (!mounted) return;
    setState(() {
      _selectedWeekIso = iso;
      _weekRangeLabel = label;
    });
  }

  WeeklySchedule get _activeSchedule =>
      _weeklyMap[_selectedWeekIso] ?? _baseSchedule;

  bool get _isCustomWeek => _weeklyMap.containsKey(_selectedWeekIso);

  List<LessonItem> _lessonsForDay(WeeklySchedule s, String day) {
    final list = switch (day) {
      'mon' => s.mon,
      'tue' => s.tue,
      'wed' => s.wed,
      'thu' => s.thu,
      'fri' => s.fri,
      'sat' => s.sat,
      _ => const <LessonItem>[],
    };
    return List<LessonItem>.from(list)..sort((a, b) => a.number.compareTo(b.number));
  }

  WeeklySchedule _replaceDay(WeeklySchedule s, String day, List<LessonItem> next) {
    return WeeklySchedule(
      mon: day == 'mon' ? next : s.mon,
      tue: day == 'tue' ? next : s.tue,
      wed: day == 'wed' ? next : s.wed,
      thu: day == 'thu' ? next : s.thu,
      fri: day == 'fri' ? next : s.fri,
      sat: day == 'sat' ? next : s.sat,
    );
  }

  Future<void> _commitWeekSchedule(
    WeeklySchedule Function(WeeklySchedule current) updater,
  ) async {
    if (_isCustomWeek || _selectedWeekIso != _currentWeekIso) {
      final current = _weeklyMap[_selectedWeekIso] ?? _baseSchedule;
      final updated = updater(current);
      final nextMap = Map<String, WeeklySchedule>.from(_weeklyMap);
      nextMap[_selectedWeekIso] = updated;
      setState(() => _weeklyMap = nextMap);
      await rust_api.saveWeeklySchedulesMap(map: nextMap);
    } else {
      final nextBase = updater(_baseSchedule);
      setState(() => _baseSchedule = nextBase);
      await rust_api.saveSchedule(schedule: nextBase);
    }
    await _refreshLive();
    await AlarmService.syncUpcomingBellAlarms(widget.settings.language);
  }

  Future<void> _resetWeekToBase() async {
    if (!_isCustomWeek) return;
    final nextMap = Map<String, WeeklySchedule>.from(_weeklyMap);
    nextMap.remove(_selectedWeekIso);
    setState(() => _weeklyMap = nextMap);
    await rust_api.saveWeeklySchedulesMap(map: nextMap);
    await _refreshLive();
    await AlarmService.syncUpcomingBellAlarms(widget.settings.language);
  }

  Future<void> _toggleLessonDone(LessonItem lesson) async {
    await _commitWeekSchedule((sched) {
      final list = _lessonsForDay(sched, _selectedDay)
          .map((l) => l.id == lesson.id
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
              : l)
          .toList();
      return _replaceDay(sched, _selectedDay, list);
    });
  }

  Future<void> _saveInlineHw(LessonItem lesson) async {
    final text = _editingHwCtrl.text.trim();
    setState(() => _editingHwId = null);
    await _commitWeekSchedule((sched) {
      final list = _lessonsForDay(sched, _selectedDay)
          .map((l) => l.id == lesson.id
              ? LessonItem(
                  id: l.id,
                  number: l.number,
                  startTime: l.startTime,
                  endTime: l.endTime,
                  subject: l.subject,
                  room: l.room,
                  homework: text,
                  done: l.done,
                  assessmentType: l.assessmentType,
                  assessmentNote: l.assessmentNote,
                )
              : l)
          .toList();
      return _replaceDay(sched, _selectedDay, list);
    });
  }

  Future<void> _deleteLesson(LessonItem lesson) async {
    final lang = widget.settings.language;
    final ok = await showStudyHubConfirmModal(
      context: context,
      title: tr(lang, 'schedDeleteLessonTitle', {'subject': lesson.subject}),
      description: tr(lang, 'schedDeleteLessonDesc'),
      confirmLabel: tr(lang, 'deleteLabel'),
      cancelLabel: tr(lang, 'cancel'),
    );
    if (!ok) return;
    await _commitWeekSchedule((sched) {
      final list = _lessonsForDay(sched, _selectedDay)
          .where((l) => l.id != lesson.id)
          .toList();
      return _replaceDay(sched, _selectedDay, list);
    });
  }

  Future<void> _openLessonModal({LessonItem? existing}) async {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final settings = StudyHubThemeScope.of(context).settings;
    final lang = settings.language;

    final dayLessons = _lessonsForDay(_activeSchedule, _selectedDay);
    final nextNum = existing?.number ?? (dayLessons.isEmpty ? 1 : dayLessons.last.number + 1);
    final matchingBell = _bells.where((b) => b.number == nextNum).firstOrNull;

    int numVal = existing?.number ?? nextNum.clamp(1, 12);
    final numCtrl = TextEditingController(text: '$numVal');
    final startCtrl = TextEditingController(
      text: existing?.startTime ?? matchingBell?.startTime ?? '08:30',
    );
    final endCtrl = TextEditingController(
      text: existing?.endTime ?? matchingBell?.endTime ?? '09:15',
    );
    final subjCtrl = TextEditingController(text: existing?.subject ?? '');
    final roomCtrl = TextEditingController(text: existing?.room ?? '');
    final hwCtrl = TextEditingController(text: existing?.homework ?? '');
    String assessType = existing?.assessmentType ?? '';
    final assessNoteCtrl = TextEditingController(text: existing?.assessmentNote ?? '');

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: tr(lang, 'close'),
      barrierColor: Colors.black.withValues(alpha: 0.70),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (dialogCtx, a1, a2) {
        return StudyHubThemeScope(
          tokens: tokens,
          settings: settings,
          child: StatefulBuilder(
            builder: (ctx, setModalState) {
              return Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 448,
                        maxHeight: MediaQuery.sizeOf(ctx).height * 0.9,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                          decoration: BoxDecoration(
                            color: tokens.bgSurface,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                            border: Border.all(color: tokens.cardBorderColor),
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Center(
                                  child: Container(
                                    width: 40,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: tokens.borderStrong,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            existing != null
                                                ? tr(lang, 'schedEditLesson')
                                                : tr(lang, 'schedNewLesson'),
                                            style: GoogleFonts.outfit(
                                              fontSize: 18 * tokens.textScale,
                                              fontWeight: FontWeight.w600,
                                              color: tokens.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            '${getWeekdayName(_selectedDay, lang, full: true)} · $_weekRangeLabel',
                                            style: TextStyle(
                                              fontSize: 12 * tokens.textScale,
                                              color: tokens.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => Navigator.of(dialogCtx).pop(),
                                      child: SizedBox(
                                        width: 44,
                                        height: 44,
                                        child: Icon(
                                          LucideIcons.x,
                                          size: 20,
                                          color: tokens.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _SheetField(
                                        label: tr(lang, 'schedLessonNum'),
                                        controller: numCtrl,
                                        mono: true,
                                        keyboardType: TextInputType.number,
                                        onChanged: (val) {
                                          final n = int.tryParse(val) ?? 1;
                                          numVal = n.clamp(1, 12);
                                          if (existing == null) {
                                            final slot = _bells
                                                .where((b) => b.number == numVal)
                                                .firstOrNull;
                                            if (slot != null) {
                                              startCtrl.text = slot.startTime;
                                              endCtrl.text = slot.endTime;
                                            }
                                          }
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _SheetField(
                                        label: tr(lang, 'schedStartTime'),
                                        controller: startCtrl,
                                        mono: true,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _SheetField(
                                        label: tr(lang, 'schedEndTime'),
                                        controller: endCtrl,
                                        mono: true,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _SheetField(
                                  label: tr(lang, 'schedSubject'),
                                  controller: subjCtrl,
                                  hint: tr(lang, 'schedSubjectPlaceholder'),
                                ),
                                const SizedBox(height: 12),
                                _SheetField(
                                  label: tr(lang, 'schedRoom'),
                                  controller: roomCtrl,
                                  hint: tr(lang, 'schedRoomPlaceholder'),
                                ),
                                const SizedBox(height: 12),
                                _SheetField(
                                  label: tr(lang, 'schedHomework'),
                                  controller: hwCtrl,
                                  hint: tr(lang, 'schedHomeworkPlaceholder'),
                                  maxLines: 2,
                                ),
                                const SizedBox(height: 12),
                                Container(height: 1, color: tokens.borderSubtle),
                                const SizedBox(height: 10),
                                Text(
                                  tr(lang, 'schedAssessmentLabel'),
                                  style: TextStyle(
                                    fontSize: 12 * tokens.textScale,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => setModalState(() => assessType = ''),
                                      child: Container(
                                        constraints: const BoxConstraints(minHeight: 38),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: assessType.isEmpty
                                              ? tokens.accent
                                              : tokens.bgInset,
                                          borderRadius: BorderRadius.circular(tokens.radiusControl),
                                          border: Border.all(
                                            color: assessType.isEmpty
                                                ? Colors.transparent
                                                : tokens.borderSubtle,
                                          ),
                                        ),
                                        child: Text(
                                          tr(lang, 'assessmentRegular'),
                                          style: TextStyle(
                                            fontSize: 12 * tokens.textScale,
                                            fontWeight: assessType.isEmpty
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                            color: assessType.isEmpty
                                                ? tokens.accentFg
                                                : tokens.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                    ...assessmentList.map((item) {
                                      final meta = getAssessmentMeta(item.id, lang);
                                      final selected = assessType == item.id;
                                      return GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => setModalState(() => assessType = item.id),
                                        child: Container(
                                          constraints: const BoxConstraints(minHeight: 38),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? meta.color
                                                : meta.color.withValues(alpha: 0.08),
                                            borderRadius: BorderRadius.circular(
                                              tokens.radiusControl,
                                            ),
                                            border: Border.all(
                                              color: selected
                                                  ? meta.color
                                                  : meta.color.withValues(alpha: 0.35),
                                            ),
                                          ),
                                          child: Text(
                                            meta.shortLabel,
                                            style: TextStyle(
                                              fontSize: 12 * tokens.textScale,
                                              fontWeight: FontWeight.w600,
                                              color: selected
                                                  ? getContrastForeground(meta.color)
                                                  : meta.color,
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                                if (assessType.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    getAssessmentMeta(assessType, lang).description,
                                    style: TextStyle(
                                      fontSize: 11 * tokens.textScale,
                                      color: tokens.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  _SheetField(
                                    label: '',
                                    controller: assessNoteCtrl,
                                    hint: tr(lang, 'schedAssessmentNotePlaceholder'),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                UiAccentButton(
                                  minHeight: 46,
                                  onTap: () async {
                                    final subj = subjCtrl.text.trim();
                                    if (subj.isEmpty) return;
                                    final item = LessonItem(
                                      id: existing?.id ??
                                          '$_selectedDay-${DateTime.now().microsecondsSinceEpoch}',
                                      number: numVal,
                                      startTime: startCtrl.text.trim().isEmpty
                                          ? '08:30'
                                          : startCtrl.text.trim(),
                                      endTime: endCtrl.text.trim().isEmpty
                                          ? '09:15'
                                          : endCtrl.text.trim(),
                                      subject: subj,
                                      room: roomCtrl.text.trim(),
                                      homework: hwCtrl.text.trim(),
                                      done: existing?.done ?? false,
                                      assessmentType: assessType.isEmpty ? null : assessType,
                                      assessmentNote: assessType.isEmpty ||
                                              assessNoteCtrl.text.trim().isEmpty
                                          ? null
                                          : assessNoteCtrl.text.trim(),
                                    );
                                    await _commitWeekSchedule((sched) {
                                      final curr = _lessonsForDay(sched, _selectedDay);
                                      final next = existing != null
                                          ? curr
                                              .map((l) => l.id == existing.id ? item : l)
                                              .toList()
                                          : [...curr, item];
                                      return _replaceDay(sched, _selectedDay, next);
                                    });
                                    if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                                  },
                                  child: Text(
                                    existing != null
                                        ? tr(lang, 'schedSaveChanges')
                                        : tr(lang, 'schedAddLessonSubmit'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );

    numCtrl.dispose();
    startCtrl.dispose();
    endCtrl.dispose();
    subjCtrl.dispose();
    roomCtrl.dispose();
    hwCtrl.dispose();
    assessNoteCtrl.dispose();
  }

  Future<void> _openBellsModal() async {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final settings = StudyHubThemeScope.of(context).settings;
    final lang = settings.language;
    final startCtrls = _bells.map((b) => TextEditingController(text: b.startTime)).toList();
    final endCtrls = _bells.map((b) => TextEditingController(text: b.endTime)).toList();

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: tr(lang, 'close'),
      barrierColor: Colors.black.withValues(alpha: 0.70),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (dialogCtx, a1, a2) {
        return StudyHubThemeScope(
          tokens: tokens,
          settings: settings,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(dialogCtx).bottom),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 448,
                    maxHeight: MediaQuery.sizeOf(dialogCtx).height * 0.85,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                        border: Border.all(color: tokens.cardBorderColor),
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Center(
                              child: Container(
                                width: 40,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: tokens.borderStrong,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    tr(lang, 'schedBellsTitle'),
                                    style: GoogleFonts.outfit(
                                      fontSize: 18 * tokens.textScale,
                                      fontWeight: FontWeight.w600,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => Navigator.of(dialogCtx).pop(),
                                  child: SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: Icon(
                                      LucideIcons.x,
                                      size: 20,
                                      color: tokens.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            for (int i = 0; i < _bells.length; i++) ...[
                              if (i > 0) const SizedBox(height: 8),
                              UiInset(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 68,
                                      child: Text(
                                        '${_bells[i].number} ${tr(lang, 'schedLessonWord')}',
                                        style: TextStyle(
                                          fontSize: 12 * tokens.textScale,
                                          fontWeight: FontWeight.w600,
                                          color: tokens.textSecondary,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: TextField(
                                        controller: startCtrls[i],
                                        style: GoogleFonts.jetBrainsMono(
                                          fontSize: 13,
                                          color: tokens.textPrimary,
                                        ),
                                        decoration: const InputDecoration(
                                          isDense: true,
                                          border: InputBorder.none,
                                        ),
                                      ),
                                    ),
                                    Text('—', style: TextStyle(color: tokens.textMuted)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextField(
                                        controller: endCtrls[i],
                                        style: GoogleFonts.jetBrainsMono(
                                          fontSize: 13,
                                          color: tokens.textPrimary,
                                        ),
                                        decoration: const InputDecoration(
                                          isDense: true,
                                          border: InputBorder.none,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            UiAccentButton(
                              minHeight: 46,
                              onTap: () async {
                                final updated = <BellSlot>[];
                                for (int i = 0; i < _bells.length; i++) {
                                  updated.add(BellSlot(
                                    number: _bells[i].number,
                                    startTime: startCtrls[i].text.trim(),
                                    endTime: endCtrls[i].text.trim(),
                                  ));
                                }
                                setState(() => _bells = updated);
                                await rust_api.saveBells(bells: updated);
                                await _refreshLive();
                                if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                              },
                              child: Text(tr(lang, 'schedSaveBells')),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    for (final c in startCtrls) {
      c.dispose();
    }
    for (final c in endCtrls) {
      c.dispose();
    }
  }

  Future<void> _openAiModal() async {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final settings = StudyHubThemeScope.of(context).settings;
    final lang = settings.language;

    final textCtrl = TextEditingController();
    String? imgMime;
    String? imgBase64;
    bool loading = false;
    String errorMsg = '';
    List<ParsedScheduleLesson> parsedLessons = const [];
    List<String> subjects = const [];
    Set<String> selectedSubjects = {};
    String detectedLabel = '';
    String targetWeek = 'base';
    String applyMode = 'replace';
    final nextWeekIso = await rust_api.shiftWeekIso(
      weekStartIso: _currentWeekIso,
      deltaWeeks: 1,
    );
    if (!mounted) {
      textCtrl.dispose();
      return;
    }

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: tr(lang, 'close'),
      barrierColor: Colors.black.withValues(alpha: 0.70),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (dialogCtx, a1, a2) {
        return StudyHubThemeScope(
          tokens: tokens,
          settings: settings,
          child: StatefulBuilder(
            builder: (ctx, setModalState) {
              return Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 448,
                        maxHeight: MediaQuery.sizeOf(ctx).height * 0.9,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                          decoration: BoxDecoration(
                            color: tokens.bgSurface,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                            border: Border.all(color: tokens.cardBorderColor),
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Center(
                                  child: Container(
                                    width: 40,
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: tokens.borderStrong,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            tr(lang, 'schedAiTitle'),
                                            style: GoogleFonts.outfit(
                                              fontSize: 18 * tokens.textScale,
                                              fontWeight: FontWeight.w600,
                                              color: tokens.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            tr(lang, 'schedAiSubtitle'),
                                            style: TextStyle(
                                              fontSize: 12 * tokens.textScale,
                                              color: tokens.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => Navigator.of(dialogCtx).pop(),
                                      child: SizedBox(
                                        width: 44,
                                        height: 44,
                                        child: Icon(
                                          LucideIcons.x,
                                          size: 20,
                                          color: tokens.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _SheetField(
                                  label: tr(lang, 'schedAiTextLabel'),
                                  controller: textCtrl,
                                  hint: tr(lang, 'schedAiPlaceholder'),
                                  maxLines: 4,
                                ),
                                const SizedBox(height: 10),
                                UiOutlineButton(
                                  minHeight: 44,
                                  onTap: () async {
                                    try {
                                      final picker = ImagePicker();
                                      final file = await picker.pickImage(
                                        source: ImageSource.gallery,
                                        maxWidth: 1600,
                                        imageQuality: 85,
                                      );
                                      if (file == null) return;
                                      final bytes = await file.readAsBytes();
                                      final ext = file.path.toLowerCase();
                                      final mime = ext.endsWith('.png')
                                          ? 'image/png'
                                          : ext.endsWith('.webp')
                                              ? 'image/webp'
                                              : 'image/jpeg';
                                      setModalState(() {
                                        imgMime = mime;
                                        imgBase64 = base64Encode(bytes);
                                      });
                                    } catch (_) {
                                      setModalState(() => errorMsg = tr(lang, 'schedAiErrPhoto'));
                                    }
                                  },
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        LucideIcons.imagePlus,
                                        size: 16,
                                        color: tokens.accentText,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        imgBase64 != null
                                            ? tr(lang, 'schedAiPhotoAttached')
                                            : tr(lang, 'schedAiUploadPhoto'),
                                        style: TextStyle(
                                          fontSize: 13 * tokens.textScale,
                                          color: tokens.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (errorMsg.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: tokens.colorDangerSoft,
                                      borderRadius: BorderRadius.circular(tokens.radiusControl),
                                      border: Border.all(color: tokens.colorDangerBorder),
                                    ),
                                    child: Text(
                                      errorMsg,
                                      style: TextStyle(
                                        fontSize: 12 * tokens.textScale,
                                        color: tokens.colorDanger,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                UiAccentButton(
                                  minHeight: 46,
                                  onTap: loading
                                      ? null
                                      : () async {
                                          final text = textCtrl.text.trim();
                                          if (text.isEmpty && imgBase64 == null) {
                                            setModalState(
                                              () => errorMsg = tr(lang, 'schedAiErrEmpty'),
                                            );
                                            return;
                                          }
                                          setModalState(() {
                                            loading = true;
                                            errorMsg = '';
                                          });
                                          try {
                                            final cfg = await rust_api.getServerConfig();
                                            final todayIso =
                                                DateTime.now().toIso8601String().substring(0, 10);
                                            final res = await GeminiApiClient.parseSchedule(
                                              config: cfg,
                                              text: text,
                                              imageMimeType: imgMime,
                                              imageBase64: imgBase64,
                                              bells: _bells,
                                              currentDate: todayIso,
                                              language: lang,
                                            );
                                            if (res.lessons.isEmpty) {
                                              setModalState(() {
                                                loading = false;
                                                errorMsg = tr(lang, 'schedAiErrNoLessons');
                                              });
                                              return;
                                            }
                                            setModalState(() {
                                              loading = false;
                                              parsedLessons = res.lessons;
                                              subjects = res.subjects;
                                              selectedSubjects = res.subjects.toSet();
                                              detectedLabel = res.weekLabel;
                                              if (res.weekStart.isNotEmpty) {
                                                targetWeek = res.weekStart;
                                              }
                                            });
                                          } catch (e) {
                                            setModalState(() {
                                              loading = false;
                                              errorMsg = e.toString().replaceFirst('Exception: ', '');
                                            });
                                          }
                                        },
                                  child: Text(
                                    loading
                                        ? tr(lang, 'schedAiRecognizing')
                                        : tr(lang, 'schedAiRecognizeBtn'),
                                  ),
                                ),
                                if (parsedLessons.isNotEmpty) ...[
                                  const SizedBox(height: 14),
                                  Text(
                                    tr(lang, 'schedAiFoundCount', {'n': parsedLessons.length}),
                                    style: TextStyle(
                                      fontSize: 13 * tokens.textScale,
                                      fontWeight: FontWeight.w600,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                  if (detectedLabel.isNotEmpty)
                                    Text(
                                      tr(lang, 'schedAiDetectedWeek', {'label': detectedLabel}),
                                      style: TextStyle(
                                        fontSize: 12 * tokens.textScale,
                                        color: tokens.accentText,
                                      ),
                                    ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      ('base', tr(lang, 'schedAiWeekBase')),
                                      (_currentWeekIso, tr(lang, 'schedAiWeekThis')),
                                      (nextWeekIso, tr(lang, 'schedAiWeekNext')),
                                    ].map((opt) {
                                      final sel = targetWeek == opt.$1;
                                      return GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => setModalState(() => targetWeek = opt.$1),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: sel ? tokens.accent : tokens.bgInset,
                                            borderRadius:
                                                BorderRadius.circular(tokens.radiusControl),
                                          ),
                                          child: Text(
                                            opt.$2,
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
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: subjects.map((subj) {
                                      final sel = selectedSubjects.contains(subj);
                                      return GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: () => setModalState(() {
                                          if (sel) {
                                            selectedSubjects.remove(subj);
                                          } else {
                                            selectedSubjects.add(subj);
                                          }
                                        }),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: sel ? tokens.accentSoft : tokens.bgInset,
                                            borderRadius:
                                                BorderRadius.circular(tokens.radiusControl),
                                            border: Border.all(
                                              color: sel ? tokens.accent : tokens.borderSubtle,
                                            ),
                                          ),
                                          child: Text(
                                            subj,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: sel ? tokens.accentText : tokens.textMuted,
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      ('replace', tr(lang, 'schedAiModeReplace')),
                                      ('merge', tr(lang, 'schedAiModeMerge')),
                                    ].map((m) {
                                      final sel = applyMode == m.$1;
                                      return Expanded(
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () => setModalState(() => applyMode = m.$1),
                                          child: Container(
                                            margin: const EdgeInsets.symmetric(horizontal: 3),
                                            padding: const EdgeInsets.symmetric(vertical: 8),
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: sel ? tokens.accent : tokens.bgInset,
                                              borderRadius:
                                                  BorderRadius.circular(tokens.radiusControl),
                                            ),
                                            child: Text(
                                              m.$2,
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
                                  const SizedBox(height: 12),
                                  Builder(builder: (_) {
                                    final filtered = parsedLessons
                                        .where((l) => selectedSubjects.contains(l.subject))
                                        .toList();
                                    return UiAccentButton(
                                      minHeight: 46,
                                      onTap: filtered.isEmpty
                                          ? null
                                          : () async {
                                              await _applyParsedLessons(
                                                filtered,
                                                targetWeek,
                                                applyMode,
                                              );
                                              if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                                            },
                                      child: Text(
                                        tr(lang, 'schedAiApplyBtn', {'n': filtered.length}),
                                      ),
                                    );
                                  }),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );

    textCtrl.dispose();
  }

  Future<void> _applyParsedLessons(
    List<ParsedScheduleLesson> filtered,
    String targetWeek,
    String applyMode,
  ) async {
    WeeklySchedule mergeInto(WeeklySchedule base) {
      var res = base;
      for (final d in _weekdays) {
        final incoming = filtered
            .where((l) => l.day == d)
            .map(
              (l) => LessonItem(
                id: '$d-ai-${DateTime.now().microsecondsSinceEpoch}-${l.number}',
                number: l.number,
                startTime: l.startTime,
                endTime: l.endTime,
                subject: l.subject,
                room: l.room,
                homework: l.homework,
                done: false,
                assessmentType: l.assessmentType,
                assessmentNote: l.assessmentNote,
              ),
            )
            .toList();
        if (incoming.isEmpty) continue;
        final nextList = applyMode == 'replace'
            ? incoming
            : [..._lessonsForDay(res, d), ...incoming];
        res = _replaceDay(res, d, nextList);
      }
      return res;
    }

    if (targetWeek == 'base') {
      final next = mergeInto(_baseSchedule);
      setState(() => _baseSchedule = next);
      await rust_api.saveSchedule(schedule: next);
    } else {
      final nextMap = Map<String, WeeklySchedule>.from(_weeklyMap);
      final current = nextMap[targetWeek] ?? _baseSchedule;
      nextMap[targetWeek] = mergeInto(current);
      setState(() => _weeklyMap = nextMap);
      await rust_api.saveWeeklySchedulesMap(map: nextMap);
      await _selectWeek(targetWeek);
    }

    final targetLabel = targetWeek == 'base'
        ? tr(widget.settings.language, 'schedBaseWeek')
        : _weekRangeLabel;
    setState(() {
      _aiToast = tr(widget.settings.language, 'schedAiAddedToast', {
        'n': filtered.length,
        'target': targetLabel,
      });
    });
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) setState(() => _aiToast = '');
    });
    await _refreshLive();
    await AlarmService.syncUpcomingBellAlarms(widget.settings.language);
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

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final lang = widget.settings.language;
    final gap = tokens.cardGap;
    final effectiveMode = widget.settings.tutorModeEnabled ? _mode : 'school';
    final dayLessons = _lessonsForDay(_activeSchedule, _selectedDay);
    final withHw = dayLessons.where((l) => l.homework.trim().isNotEmpty).toList();
    final hwDone = withHw.where((l) => l.done).length;
    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW >= 1024;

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
              if (widget.settings.tutorModeEnabled) ...[
                UiCard(
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ModeButton(
                          label: tr(lang, 'schedSchool'),
                          active: effectiveMode == 'school',
                          onTap: () => setState(() => _mode = 'school'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _ModeButton(
                          label: tr(lang, 'schedTutor'),
                          active: effectiveMode == 'tutor',
                          onTap: () => setState(() => _mode = 'tutor'),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: gap),
              ],
              if (effectiveMode == 'tutor')
                TutorSchedulePanel(
                  settings: widget.settings,
                  onDataChanged: _refreshLive,
                )
              else ...[
                if (_live != null) ...[
                  _buildLiveBanner(tokens, lang, _live!),
                  SizedBox(height: gap),
                ],
                _buildWeekSwitcher(tokens, lang),
                SizedBox(height: gap),
                _buildWeekdaySwitcher(tokens, lang),
                const SizedBox(height: 16),
                _buildDayHeader(tokens, lang, dayLessons.length, hwDone, withHw.length),
                if (_aiToast.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: EdgeInsets.all(tokens.cardPadSm),
                    decoration: BoxDecoration(
                      color: tokens.colorSuccessSoft,
                      borderRadius: BorderRadius.circular(tokens.radiusCard),
                      border: Border.all(color: tokens.colorSuccessBorder),
                    ),
                    child: Text(
                      _aiToast,
                      style: TextStyle(
                        fontSize: 12 * tokens.textScale,
                        fontWeight: FontWeight.w500,
                        color: tokens.colorSuccess,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (dayLessons.isEmpty)
                  UiCard(
                    child: Column(
                      children: [
                        Text(
                          tr(lang, 'schedEmptyDay'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14 * tokens.textScale,
                            color: tokens.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        UiAccentButton(
                          minHeight: 44,
                          onTap: () => _openLessonModal(),
                          child: Text(tr(lang, 'schedAddFirstLesson')),
                        ),
                      ],
                    ),
                  )
                else
                  Column(
                    children: [
                      for (int i = 0; i < dayLessons.length; i++) ...[
                        if (i > 0) SizedBox(height: gap),
                        _buildLessonCard(tokens, lang, dayLessons[i]),
                      ],
                    ],
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveBanner(
    ResolvedThemeTokens tokens,
    String lang,
    LiveScheduleStatus live,
  ) {
    final nowDisp = _formatHHMM(
      '${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}',
    );
    final remMin = (live.remainingSeconds / 60.0).ceil();

    final (detailLine, statusLine, rightLabel) = switch (live.kind) {
      'before' => (
          tr(lang, 'liveStartsIn', {'m': remMin}),
          tr(lang, 'liveFirstLesson', {'subject': live.nextSubject ?? ''}),
          _formatHHMM(live.leftStatValue),
        ),
      'lesson' => (
          live.nextSubject != null
              ? tr(lang, 'liveNextBreak', {'m': remMin, 'subject': live.nextSubject!})
              : tr(lang, 'liveLastLesson', {'m': remMin}),
          tr(lang, 'liveNowPlaying', {'subject': live.currentSubject ?? ''}),
          '${live.nextSubject != null ? tr(lang, 'liveUntilBreak') : tr(lang, 'liveUntilLessonEnd')} · ${live.progress}%',
        ),
      'break' => (
          tr(lang, 'liveUntilLessonStart', {
            'n': live.nextLessonNumber ?? 1,
            'm': remMin,
          }),
          tr(lang, 'liveNextPrefix', {'subject': live.nextSubject ?? ''}),
          '${tr(lang, 'liveBreakHeadline')} · ${live.progress}%',
        ),
      _ => (
          tr(lang, 'liveLessonsOverRing'),
          tr(lang, 'liveLessonsOverStatus'),
          tr(lang, 'schedCompleted'),
        ),
    };

    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(LucideIcons.clock, size: 14, color: tokens.accentText),
                        const SizedBox(width: 6),
                        Text(
                          nowDisp,
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 12 * tokens.textScale,
                            color: tokens.textSecondary,
                          ),
                        ),
                        Text(' · ', style: TextStyle(color: tokens.textSecondary, fontSize: 12)),
                        Expanded(
                          child: Text(
                            detailLine,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12 * tokens.textScale,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      statusLine,
                      style: GoogleFonts.outfit(
                        fontSize: 18 * tokens.textScale,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              UiOutlineButton(
                minHeight: 42,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                onTap: _openBellsModal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.slidersHorizontal, size: 14, color: tokens.accentText),
                    const SizedBox(width: 6),
                    Text(
                      tr(lang, 'schedBells'),
                      style: TextStyle(
                        fontSize: 12 * tokens.textScale,
                        fontWeight: FontWeight.w500,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                live.remainingSeconds > 0
                    ? _formatMMSS(live.remainingSeconds.toInt())
                    : '00:00',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                  color: tokens.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  rightLabel,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 12 * tokens.textScale,
                    color: tokens.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: tokens.bgElevated,
              borderRadius: BorderRadius.circular(999),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: (live.progress / 100.0).clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  color: live.kind == 'break' ? tokens.colorSuccess : tokens.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekSwitcher(ResolvedThemeTokens tokens, String lang) {
    return UiCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              UiOutlineButton(
                minHeight: 42,
                padding: EdgeInsets.zero,
                onTap: () => _shiftWeek(-1),
                child: Icon(LucideIcons.chevronLeft, size: 16, color: tokens.textSecondary),
              ),
              Expanded(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.calendar, size: 14, color: tokens.accentText),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _weekRangeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14 * tokens.textScale,
                              fontWeight: FontWeight.w600,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _isCustomWeek ? tr(lang, 'schedCustomWeek') : tr(lang, 'schedBaseWeek'),
                      style: TextStyle(
                        fontSize: 11 * tokens.textScale,
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              UiOutlineButton(
                minHeight: 42,
                padding: EdgeInsets.zero,
                onTap: () => _shiftWeek(1),
                child: Icon(LucideIcons.chevronRight, size: 16, color: tokens.textSecondary),
              ),
            ],
          ),
          if (_selectedWeekIso != _currentWeekIso || _isCustomWeek) ...[
            const SizedBox(height: 8),
            Container(height: 1, color: tokens.borderSubtle),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                if (_selectedWeekIso != _currentWeekIso)
                  UiOutlineButton(
                    minHeight: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    onTap: () => _selectWeek(_currentWeekIso),
                    child: Text(
                      tr(lang, 'schedCurrentWeek'),
                      style: TextStyle(
                        fontSize: 12 * tokens.textScale,
                        fontWeight: FontWeight.w500,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                if (_isCustomWeek)
                  UiOutlineButton(
                    minHeight: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    onTap: _resetWeekToBase,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.rotateCcw, size: 12, color: tokens.textSecondary),
                        const SizedBox(width: 6),
                        Text(
                          tr(lang, 'schedResetToBase'),
                          style: TextStyle(
                            fontSize: 12 * tokens.textScale,
                            fontWeight: FontWeight.w500,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWeekdaySwitcher(ResolvedThemeTokens tokens, String lang) {
    return UiCard(
      padding: const EdgeInsets.all(4),
      child: Row(
        children: _weekdays.map((day) {
          final active = _selectedDay == day;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _selectedDay = day),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                alignment: Alignment.center,
                decoration: active
                    ? BoxDecoration(
                        color: tokens.accent,
                        borderRadius: BorderRadius.circular(tokens.radiusControl),
                      )
                    : null,
                child: Text(
                  getWeekdayName(day, lang),
                  style: TextStyle(
                    fontSize: 12 * tokens.textScale,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    color: active ? tokens.accentFg : tokens.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDayHeader(
    ResolvedThemeTokens tokens,
    String lang,
    int count,
    int hwDone,
    int totalHw,
  ) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                getWeekdayName(_selectedDay, lang, full: true),
                style: GoogleFonts.outfit(
                  fontSize: 16 * tokens.textScale,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              ),
              Text(
                totalHw > 0
                    ? '${tr(lang, 'schedLessonsCount', {'n': count})} · ${tr(lang, 'schedHwDone', {'done': hwDone, 'total': totalHw})}'
                    : tr(lang, 'schedLessonsCount', {'n': count}),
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
          minHeight: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          onTap: _openAiModal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.sparkles, size: 16, color: tokens.accentText),
              const SizedBox(width: 6),
              Text(
                tr(lang, 'schedAiBtn'),
                style: TextStyle(
                  fontSize: 14 * tokens.textScale,
                  fontWeight: FontWeight.w500,
                  color: tokens.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _openLessonModal(),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: tokens.accentSoft,
              borderRadius: BorderRadius.circular(tokens.radiusControl),
              border: Border.all(color: tokens.accentBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.plus, size: 16, color: tokens.accentText),
                const SizedBox(width: 6),
                Text(
                  tr(lang, 'schedAddLessonBtn'),
                  style: TextStyle(
                    fontSize: 14 * tokens.textScale,
                    fontWeight: FontWeight.w500,
                    color: tokens.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLessonCard(
    ResolvedThemeTokens tokens,
    String lang,
    LessonItem lesson,
  ) {
    final startDisp = _formatHHMM(lesson.startTime);
    final endDisp = _formatHHMM(lesson.endTime);
    final assessment = lesson.assessmentType != null && lesson.assessmentType!.isNotEmpty
        ? getAssessmentMeta(lesson.assessmentType!, lang)
        : null;
    final isEditingHw = _editingHwId == lesson.id;

    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: tokens.bgInset,
                  borderRadius: BorderRadius.circular(tokens.radiusControl),
                  border: Border.all(color: tokens.borderSubtle),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${lesson.number}',
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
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
                          style: GoogleFonts.outfit(
                            fontSize: 16 * tokens.textScale,
                            fontWeight: FontWeight.w600,
                            color: tokens.textPrimary,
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
                    if (assessment != null &&
                        (lesson.assessmentNote?.trim().isNotEmpty ?? false))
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
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _openLessonModal(existing: lesson),
                child: SizedBox(
                  width: 38,
                  height: 38,
                  child: Icon(LucideIcons.pencil, size: 15, color: tokens.textSecondary),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _deleteLesson(lesson),
                child: SizedBox(
                  width: 38,
                  height: 38,
                  child: Icon(LucideIcons.trash2, size: 15, color: tokens.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(height: 1, color: tokens.borderSubtle),
          const SizedBox(height: 8),
          if (isEditingHw)
            Row(
              children: [
                Expanded(
                  child: UiInset(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: TextField(
                      controller: _editingHwCtrl,
                      autofocus: true,
                      style: TextStyle(
                        fontSize: 13 * tokens.textScale,
                        color: tokens.textPrimary,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: tr(lang, 'schedAddHwPlaceholder'),
                        hintStyle: TextStyle(color: tokens.textMuted),
                      ),
                      onSubmitted: (_) => _saveInlineHw(lesson),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                UiAccentButton(
                  minHeight: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  onTap: () => _saveInlineHw(lesson),
                  child: const Icon(LucideIcons.check, size: 16),
                ),
              ],
            )
          else
            Row(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _toggleLessonDone(lesson),
                  child: SizedBox(
                    width: 32,
                    height: 32,
                    child: Center(
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: lesson.done ? tokens.accent : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: lesson.done ? tokens.accent : tokens.borderStrong,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: lesson.done
                            ? Icon(LucideIcons.check, size: 14, color: tokens.accentFg)
                            : null,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      _editingHwCtrl.text = lesson.homework;
                      setState(() => _editingHwId = lesson.id);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        lesson.homework.isNotEmpty
                            ? lesson.homework
                            : tr(lang, 'schedAddHwPlaceholder'),
                        style: TextStyle(
                          fontSize: 13 * tokens.textScale,
                          color: lesson.homework.isNotEmpty
                              ? (lesson.done ? tokens.textMuted : tokens.textPrimary)
                              : tokens.textMuted,
                          decoration: lesson.done && lesson.homework.isNotEmpty
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ModeButton({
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
        constraints: const BoxConstraints(minHeight: 44),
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
            fontSize: 14 * tokens.textScale,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            color: active ? tokens.accentFg : tokens.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool mono;
  final int maxLines;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  const _SheetField({
    required this.label,
    required this.controller,
    this.hint,
    this.mono = false,
    this.maxLines = 1,
    this.keyboardType,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) ...[
          Text(
            label,
            style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
          ),
          const SizedBox(height: 4),
        ],
        UiInset(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            onChanged: onChanged,
            style: mono
                ? GoogleFonts.jetBrainsMono(
                    fontSize: 14 * tokens.textScale,
                    color: tokens.textPrimary,
                  )
                : TextStyle(
                    fontSize: 14 * tokens.textScale,
                    color: tokens.textPrimary,
                  ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: hint,
              hintStyle: TextStyle(
                fontSize: 14 * tokens.textScale,
                color: tokens.textMuted,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

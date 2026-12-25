import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../data/assessments.dart';
import '../i18n/app_translations.dart';
import '../src/rust/api.dart' as rust_api;
import '../src/rust/models.dart';
import '../theme/theme_presets.dart';
import '../widgets/confirm_modal.dart';
import '../widgets/ui_primitives.dart';

const List<String> _weekdays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat'];

class TutorSchedulePanel extends StatefulWidget {
  final AppSettings settings;
  final VoidCallback? onDataChanged;

  const TutorSchedulePanel({
    super.key,
    required this.settings,
    this.onDataChanged,
  });

  @override
  State<TutorSchedulePanel> createState() => _TutorSchedulePanelState();
}

class _TutorSchedulePanelState extends State<TutorSchedulePanel> {
  WeeklyTutorSchedule _tutorSchedule = const WeeklyTutorSchedule(
    mon: [],
    tue: [],
    wed: [],
    thu: [],
    fri: [],
    sat: [],
  );
  late String _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = _todayWeekday();
    _load();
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

  Future<void> _load() async {
    final s = await rust_api.getTutorSchedule();
    if (!mounted) return;
    setState(() => _tutorSchedule = s);
  }

  List<TutorSessionItem> _forDay(String day) {
    final list = switch (day) {
      'mon' => _tutorSchedule.mon,
      'tue' => _tutorSchedule.tue,
      'wed' => _tutorSchedule.wed,
      'thu' => _tutorSchedule.thu,
      'fri' => _tutorSchedule.fri,
      'sat' => _tutorSchedule.sat,
      _ => const <TutorSessionItem>[],
    };
    return List<TutorSessionItem>.from(list)
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  WeeklyTutorSchedule _replaceDay(String day, List<TutorSessionItem> next) {
    return WeeklyTutorSchedule(
      mon: day == 'mon' ? next : _tutorSchedule.mon,
      tue: day == 'tue' ? next : _tutorSchedule.tue,
      wed: day == 'wed' ? next : _tutorSchedule.wed,
      thu: day == 'thu' ? next : _tutorSchedule.thu,
      fri: day == 'fri' ? next : _tutorSchedule.fri,
      sat: day == 'sat' ? next : _tutorSchedule.sat,
    );
  }

  Future<void> _commit(WeeklyTutorSchedule next) async {
    setState(() => _tutorSchedule = next);
    await rust_api.saveTutorSchedule(schedule: next);
    widget.onDataChanged?.call();
  }

  Future<void> _toggleDone(TutorSessionItem item) async {
    final next = _forDay(_selectedDay)
        .map((s) => s.id == item.id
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
            : s)
        .toList();
    await _commit(_replaceDay(_selectedDay, next));
  }

  Future<void> _deleteSession(TutorSessionItem item) async {
    final lang = widget.settings.language;
    final ok = await showStudyHubConfirmModal(
      context: context,
      title: tr(lang, 'tutorDeleteTitle', {'title': item.title}),
      description: tr(lang, 'tutorDeleteDesc'),
      confirmLabel: tr(lang, 'deleteLabel'),
      cancelLabel: tr(lang, 'cancel'),
    );
    if (!ok) return;
    final next = _forDay(_selectedDay).where((s) => s.id != item.id).toList();
    await _commit(_replaceDay(_selectedDay, next));
  }

  Future<void> _openEditor({TutorSessionItem? existing}) async {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final settings = StudyHubThemeScope.of(context).settings;
    final lang = settings.language;

    String category = existing?.category ?? 'tutor';
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final startCtrl = TextEditingController(text: existing?.startTime ?? '16:00');
    final endCtrl = TextEditingController(text: existing?.endTime ?? '17:00');
    final personCtrl = TextEditingController(text: existing?.person ?? '');
    final placeCtrl = TextEditingController(text: existing?.place ?? '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');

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
              final catMeta = getTutorCategoryMeta(category, lang);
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
                                                ? tr(lang, 'tutorEditSession')
                                                : tr(lang, 'tutorNewSession'),
                                            style: GoogleFonts.outfit(
                                              fontSize: 18 * tokens.textScale,
                                              fontWeight: FontWeight.w600,
                                              color: tokens.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            getWeekdayName(_selectedDay, lang, full: true),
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
                                Text(
                                  tr(lang, 'tutorCategory'),
                                  style: TextStyle(
                                    fontSize: 12 * tokens.textScale,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: tutorCategories.map((c) {
                                    final meta = getTutorCategoryMeta(c.id, lang);
                                    final selected = category == c.id;
                                    return GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => setModalState(() => category = c.id),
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
                                          borderRadius: BorderRadius.circular(tokens.radiusControl),
                                          border: Border.all(
                                            color: selected
                                                ? meta.color
                                                : meta.color.withValues(alpha: 0.35),
                                          ),
                                        ),
                                        child: Text(
                                          meta.label,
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
                                  }).toList(),
                                ),
                                const SizedBox(height: 12),
                                _ModalField(
                                  label: tr(lang, 'tutorTitleLabel'),
                                  controller: titleCtrl,
                                  hint: tr(lang, 'tutorTitlePlaceholder'),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _ModalField(
                                        label: tr(lang, 'schedStartTime'),
                                        controller: startCtrl,
                                        hint: '16:00',
                                        mono: true,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _ModalField(
                                        label: tr(lang, 'schedEndTime'),
                                        controller: endCtrl,
                                        hint: '17:00',
                                        mono: true,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                _ModalField(
                                  label: catMeta.personLabel,
                                  controller: personCtrl,
                                  hint: catMeta.personLabel,
                                ),
                                const SizedBox(height: 10),
                                _ModalField(
                                  label: tr(lang, 'tutorPlaceLabel'),
                                  controller: placeCtrl,
                                  hint: tr(lang, 'tutorPlacePlaceholder'),
                                ),
                                const SizedBox(height: 10),
                                _ModalField(
                                  label: tr(lang, 'tutorNoteLabel'),
                                  controller: noteCtrl,
                                  hint: tr(lang, 'tutorNotePlaceholder'),
                                  maxLines: 2,
                                ),
                                const SizedBox(height: 16),
                                UiAccentButton(
                                  minHeight: 46,
                                  onTap: () async {
                                    final title = titleCtrl.text.trim();
                                    if (title.isEmpty) return;
                                    final item = TutorSessionItem(
                                      id: existing?.id ??
                                          'tutor-${DateTime.now().microsecondsSinceEpoch}',
                                      startTime: startCtrl.text.trim().isEmpty
                                          ? '16:00'
                                          : startCtrl.text.trim(),
                                      endTime: endCtrl.text.trim().isEmpty
                                          ? '17:00'
                                          : endCtrl.text.trim(),
                                      title: title,
                                      category: category,
                                      person: personCtrl.text.trim(),
                                      place: placeCtrl.text.trim(),
                                      note: noteCtrl.text.trim(),
                                      done: existing?.done ?? false,
                                    );
                                    final current = _forDay(_selectedDay);
                                    final next = existing != null
                                        ? current
                                            .map((x) => x.id == existing.id ? item : x)
                                            .toList()
                                        : [...current, item];
                                    await _commit(_replaceDay(_selectedDay, next));
                                    if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                                  },
                                  child: Text(
                                    existing != null
                                        ? tr(lang, 'schedSaveChanges')
                                        : tr(lang, 'tutorSaveBtn'),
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

    titleCtrl.dispose();
    startCtrl.dispose();
    endCtrl.dispose();
    personCtrl.dispose();
    placeCtrl.dispose();
    noteCtrl.dispose();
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

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final lang = widget.settings.language;
    final daySessions = _forDay(_selectedDay);
    final totalWeek = _weekdays.fold<int>(0, (sum, d) => sum + _forDay(d).length);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UiCard(
          padding: const EdgeInsets.all(4),
          child: Row(
            children: _weekdays.map((day) {
              final active = _selectedDay == day;
              final count = _forDay(day).length;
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          getWeekdayName(day, lang),
                          style: TextStyle(
                            fontSize: 12 * tokens.textScale,
                            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                            color: active ? tokens.accentFg : tokens.textSecondary,
                          ),
                        ),
                        if (count > 0 && !active)
                          Text(
                            '$count',
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 9,
                              color: tokens.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        Row(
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
                    totalWeek > 0
                        ? tr(lang, 'tutorTotalWeek', {'n': totalWeek})
                        : tr(lang, 'tutorEmptyWeek'),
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
              onTap: () => _openEditor(),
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
                      tr(lang, 'tutorAddBtn'),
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
        ),
        const SizedBox(height: 16),
        if (daySessions.isEmpty)
          UiCard(
            child: Column(
              children: [
                Text(
                  tr(lang, 'tutorEmptyDay'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14 * tokens.textScale,
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                UiAccentButton(
                  minHeight: 44,
                  onTap: () => _openEditor(),
                  child: Text(tr(lang, 'tutorAddFirst')),
                ),
              ],
            ),
          )
        else
          Column(
            children: [
              for (int i = 0; i < daySessions.length; i++) ...[
                if (i > 0) SizedBox(height: tokens.cardGap),
                _buildSessionCard(tokens, lang, daySessions[i]),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildSessionCard(
    ResolvedThemeTokens tokens,
    String lang,
    TutorSessionItem session,
  ) {
    final cat = getTutorCategoryMeta(session.category, lang);
    final startDisp = _formatHHMM(session.startTime);
    final endDisp = _formatHHMM(session.endTime);

    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _toggleDone(session),
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Center(
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: session.done ? cat.color : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: session.done ? cat.color : tokens.borderStrong,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: session.done
                          ? Icon(
                              LucideIcons.check,
                              size: 14,
                              color: getContrastForeground(cat.color),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.title,
                      style: GoogleFonts.outfit(
                        fontSize: 16 * tokens.textScale,
                        fontWeight: FontWeight.w600,
                        color: session.done ? tokens.textMuted : tokens.textPrimary,
                        decoration: session.done ? TextDecoration.lineThrough : null,
                      ),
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
                        Text('·', style: TextStyle(color: tokens.textSecondary, fontSize: 12)),
                        Text(
                          cat.label,
                          style: TextStyle(
                            fontSize: 12 * tokens.textScale,
                            fontWeight: FontWeight.w600,
                            color: cat.color,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _openEditor(existing: session),
                child: SizedBox(
                  width: 38,
                  height: 38,
                  child: Icon(LucideIcons.pencil, size: 15, color: tokens.textSecondary),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _deleteSession(session),
                child: SizedBox(
                  width: 38,
                  height: 38,
                  child: Icon(LucideIcons.trash2, size: 15, color: tokens.textSecondary),
                ),
              ),
            ],
          ),
          if (session.person.isNotEmpty || session.place.isNotEmpty || session.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(height: 1, color: tokens.borderSubtle),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (session.person.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.user, size: 14, color: cat.color),
                      const SizedBox(width: 4),
                      Text(
                        session.person,
                        style: TextStyle(
                          fontSize: 12 * tokens.textScale,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                if (session.place.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.mapPin, size: 14, color: tokens.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        session.place,
                        style: TextStyle(
                          fontSize: 12 * tokens.textScale,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            if (session.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  session.note,
                  style: TextStyle(
                    fontSize: 12 * tokens.textScale,
                    color: tokens.textPrimary.withValues(alpha: 0.9),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ModalField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final bool mono;
  final int maxLines;

  const _ModalField({
    required this.label,
    required this.controller,
    required this.hint,
    this.mono = false,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
        ),
        const SizedBox(height: 4),
        UiInset(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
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

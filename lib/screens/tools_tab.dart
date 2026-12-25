import 'package:flutter/services.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../data/formulas_data.dart';
import '../data/tables_data.dart';
import '../i18n/app_translations.dart';
import '../src/rust/api.dart' as rust_api;
import '../src/rust/models.dart';
import '../src/rust/solver.dart';
import '../theme/theme_presets.dart';
import '../widgets/ui_primitives.dart';

class ToolsTab extends StatefulWidget {
  final AppSettings settings;
  final ScrollController scrollController;

  const ToolsTab({
    super.key,
    required this.settings,
    required this.scrollController,
  });

  @override
  State<ToolsTab> createState() => _ToolsTabState();
}

class _ToolsTabState extends State<ToolsTab> {
  String _section = 'formulas'; // 'solver' | 'formulas' | 'favorites'
  String _query = '';
  String _subjectFilter = 'Все';
  String _gradeFilter = 'Все';
  bool _showTables = false;
  String? _expandedFormulaId;
  Set<String> _favoriteIds = {};
  String? _copiedId;
  final Map<String, bool> _openTopics = {};
  final TextEditingController _searchCtrl = TextEditingController();

  // Solver states
  String _solverMode = 'quadratic';
  String _quadMode = 'solve'; // 'solve' | 'vieta'
  final _aCtrl = TextEditingController(text: '1');
  final _bCtrl = TextEditingController(text: '-5');
  final _cCtrl = TextEditingController(text: '6');
  final _vX1Ctrl = TextEditingController(text: '2');
  final _vX2Ctrl = TextEditingController(text: '3');
  final _vACtrl = TextEditingController(text: '1');

  final _linKCtrl = TextEditingController(text: '2');
  final _linBCtrl = TextEditingController(text: '-6');
  final _linCCtrl = TextEditingController(text: '4');

  String _pctMode = 'of'; // 'of' | 'whole' | 'change'
  final _pct1Ctrl = TextEditingController(text: '15');
  final _pct2Ctrl = TextEditingController(text: '200');

  final _propACtrl = TextEditingController(text: '4');
  final _propBCtrl = TextEditingController(text: '12');
  final _propCCtrl = TextEditingController(text: '5');

  final _avgCtrl = TextEditingController(text: '4, 5, 5, 3, 4');

  QuadraticSolveResult? _quadRes;
  VietaReverseResult? _vietaRes;
  LinearSolveResult? _linRes;
  PercentCalcResult? _pctRes;
  ProportionCalcResult? _propRes;
  AverageCalcResult? _avgRes;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _recomputeSolver(all: true);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _aCtrl.dispose();
    _bCtrl.dispose();
    _cCtrl.dispose();
    _vX1Ctrl.dispose();
    _vX2Ctrl.dispose();
    _vACtrl.dispose();
    _linKCtrl.dispose();
    _linBCtrl.dispose();
    _linCCtrl.dispose();
    _pct1Ctrl.dispose();
    _pct2Ctrl.dispose();
    _propACtrl.dispose();
    _propBCtrl.dispose();
    _propCCtrl.dispose();
    _avgCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    final ids = await rust_api.getFavoriteFormulas();
    if (!mounted) return;
    setState(() => _favoriteIds = ids.toSet());
  }

  Future<void> _toggleFavorite(String id) async {
    final next = await rust_api.toggleFavoriteFormula(id: id);
    if (!mounted) return;
    setState(() => _favoriteIds = next.toSet());
  }

  Future<void> _copyText(String id, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() => _copiedId = id);
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted && _copiedId == id) setState(() => _copiedId = null);
    });
  }

  Future<void> _recomputeSolver({bool all = false}) async {
    if (all) {
      final results = await Future.wait([
        rust_api.solverQuadratic(a: _aCtrl.text, b: _bCtrl.text, c: _cCtrl.text),
        rust_api.solverVietaReverse(x1: _vX1Ctrl.text, x2: _vX2Ctrl.text, a: _vACtrl.text),
        rust_api.solverLinear(k: _linKCtrl.text, b: _linBCtrl.text, c: _linCCtrl.text),
        rust_api.solverPercent(mode: _pctMode, v1: _pct1Ctrl.text, v2: _pct2Ctrl.text),
        rust_api.solverProportion(a: _propACtrl.text, b: _propBCtrl.text, c: _propCCtrl.text),
        rust_api.solverAverage(input: _avgCtrl.text),
      ]);
      if (!mounted) return;
      setState(() {
        _quadRes = results[0] as QuadraticSolveResult;
        _vietaRes = results[1] as VietaReverseResult;
        _linRes = results[2] as LinearSolveResult;
        _pctRes = results[3] as PercentCalcResult;
        _propRes = results[4] as ProportionCalcResult;
        _avgRes = results[5] as AverageCalcResult;
      });
      return;
    }

    switch (_solverMode) {
      case 'quadratic':
        if (_quadMode == 'vieta') {
          final v = await rust_api.solverVietaReverse(
            x1: _vX1Ctrl.text,
            x2: _vX2Ctrl.text,
            a: _vACtrl.text,
          );
          if (!mounted) return;
          setState(() => _vietaRes = v);
        } else {
          final q = await rust_api.solverQuadratic(a: _aCtrl.text, b: _bCtrl.text, c: _cCtrl.text);
          if (!mounted) return;
          setState(() => _quadRes = q);
        }
      case 'linear':
        final l = await rust_api.solverLinear(k: _linKCtrl.text, b: _linBCtrl.text, c: _linCCtrl.text);
        if (!mounted) return;
        setState(() => _linRes = l);
      case 'percent':
        final p = await rust_api.solverPercent(
          mode: _pctMode,
          v1: _pct1Ctrl.text,
          v2: _pct2Ctrl.text,
        );
        if (!mounted) return;
        setState(() => _pctRes = p);
      case 'proportion':
        final pr = await rust_api.solverProportion(
          a: _propACtrl.text,
          b: _propBCtrl.text,
          c: _propCCtrl.text,
        );
        if (!mounted) return;
        setState(() => _propRes = pr);
      case 'average':
        final av = await rust_api.solverAverage(input: _avgCtrl.text);
        if (!mounted) return;
        setState(() => _avgRes = av);
    }
  }

  String _norm(String s) => s.toLowerCase().replaceAll('ё', 'е').trim();

  String _formatFormulaCount(int count, String lang) {
    if (lang == 'en') return '$count ${count == 1 ? 'formula' : 'formulas'}';
    if (lang == 'kk') return '$count формула';
    final mod100 = count % 100;
    final mod10 = count % 10;
    if (lang == 'uk') {
      if (mod100 >= 11 && mod100 <= 14) return '$count формул';
      if (mod10 == 1) return '$count формула';
      if (mod10 >= 2 && mod10 <= 4) return '$count формули';
      return '$count формул';
    }
    if (mod100 >= 11 && mod100 <= 14) return '$count формул';
    if (mod10 == 1) return '$count формула';
    if (mod10 >= 2 && mod10 <= 4) return '$count формулы';
    return '$count формул';
  }

  String _fmtNum(double n) {
    if (n == 0 || n.abs() < 1e-10) return '0';
    final rounded = (n * 10000).round() / 10000;
    if ((rounded - rounded.truncateToDouble()).abs() < 1e-10) {
      return '${rounded.truncate()}';
    }
    return rounded.toString().replaceFirst(RegExp(r'\.?0+$'), '');
  }

  String _subjectLabel(String subj, String lang) {
    return switch (subj) {
      'Алгебра' => tr(lang, 'toolsAlgebra'),
      'Геометрия' => tr(lang, 'toolsGeometry'),
      'Физика' => tr(lang, 'toolsPhysics'),
      _ => tr(lang, 'toolsAllSubjects'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final lang = widget.settings.language;
    final gap = tokens.cardGap;
    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW >= 1024;
    final favFormulas = allFormulas.where((f) => _favoriteIds.contains(f.id)).toList();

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
                tr(lang, 'navTools'),
                style: GoogleFonts.outfit(
                  fontSize: 18 * tokens.textScale,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              ),
              Text(
                tr(lang, 'toolsHeaderSubtitle'),
                style: TextStyle(
                  fontSize: 12 * tokens.textScale,
                  color: tokens.textSecondary,
                ),
              ),
              SizedBox(height: gap),
              UiCard(
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    ('solver', tr(lang, 'toolsSectionSolver')),
                    ('formulas', tr(lang, 'toolsSectionFormulas')),
                    (
                      'favorites',
                      favFormulas.isNotEmpty
                          ? '${tr(lang, 'toolsSectionFavorites')} (${favFormulas.length})'
                          : tr(lang, 'toolsSectionFavorites'),
                    ),
                  ].map((tab) {
                    final active = _section == tab.$1;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _section = tab.$1),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          alignment: Alignment.center,
                          decoration: active
                              ? BoxDecoration(
                                  color: tokens.accent,
                                  borderRadius: BorderRadius.circular(tokens.radiusControl),
                                )
                              : null,
                          child: Text(
                            tab.$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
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
              ),
              SizedBox(height: gap),
              if (_section == 'formulas') _buildFormulasSection(tokens, lang),
              if (_section == 'favorites') _buildFavoritesSection(tokens, lang, favFormulas),
              if (_section == 'solver') _buildSolverSection(tokens, lang),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormulasSection(ResolvedThemeTokens tokens, String lang) {
    final q = _norm(_query);
    final filtered = allFormulas.where((item) {
      if (_subjectFilter != 'Все' && item.subject != _subjectFilter) return false;
      if (_gradeFilter != 'Все' && item.grade != _gradeFilter) return false;
      if (q.isEmpty) return true;
      final nameN = _norm(item.name);
      final kwN = _norm(item.keywords);
      if (q.length == 1) {
        return kwN.split(RegExp(r'\s+')).contains(q) || nameN.startsWith(q);
      }
      return nameN.contains(q) ||
          _norm(item.topic).contains(q) ||
          _norm(item.subject).contains(q) ||
          _norm(item.plain ?? item.expression).contains(q) ||
          _norm(item.description).contains(q) ||
          kwN.contains(q);
    }).toList();

    final grouped = <String, List<FormulaItem>>{};
    for (final item in filtered) {
      final key = _subjectFilter == 'Все' ? '${item.subject} · ${item.topic}' : item.topic;
      grouped.putIfAbsent(key, () => []).add(item);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                    hintText: tr(lang, 'toolsSearchPlaceholder'),
                    hintStyle: TextStyle(color: tokens.textMuted),
                  ),
                  onChanged: (val) => setState(() {
                    _query = val;
                    if (_showTables && val.trim().isNotEmpty) _showTables = false;
                  }),
                ),
              ),
              if (_query.isNotEmpty)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    _searchCtrl.clear();
                    setState(() => _query = '');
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
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final subj in ['Все', 'Алгебра', 'Геометрия', 'Физика']) ...[
                _ChipButton(
                  label: _subjectLabel(subj, lang),
                  active: !_showTables && _subjectFilter == subj,
                  onTap: () => setState(() {
                    _showTables = false;
                    _subjectFilter = subj;
                  }),
                ),
                const SizedBox(width: 6),
              ],
              _ChipButton(
                label: tr(lang, 'toolsTables'),
                active: _showTables,
                icon: LucideIcons.table2,
                onTap: () => setState(() => _showTables = !_showTables),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (!_showTables) ...[
          Row(
            children: [
              for (final gr in ['Все', '1–9', '10–11']) ...[
                _ChipButton(
                  label: gr == 'Все'
                      ? tr(lang, 'toolsAllGrades')
                      : '$gr ${tr(lang, 'toolsGradeSuffix')}',
                  active: _gradeFilter == gr,
                  small: true,
                  onTap: () => setState(() => _gradeFilter = gr),
                ),
                const SizedBox(width: 6),
              ],
              const Spacer(),
              Text(
                _formatFormulaCount(filtered.length, lang),
                style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Text(
                  '${tr(lang, 'toolsFrequent')}:',
                  style: TextStyle(fontSize: 11 * tokens.textScale, color: tokens.textMuted),
                ),
                const SizedBox(width: 6),
                for (final link in frequentFormulaLinks) ...[
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      final found = allFormulas.where((f) => f.id == link.id).firstOrNull;
                      if (found == null) return;
                      setState(() {
                        _query = '';
                        _searchCtrl.clear();
                        _showTables = false;
                        _subjectFilter = 'Все';
                        _gradeFilter = 'Все';
                        _openTopics['${found.subject} · ${found.topic}'] = true;
                        _expandedFormulaId = found.id;
                      });
                    },
                    child: UiInset(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      child: Text(
                        link.label,
                        style: TextStyle(
                          fontSize: 11 * tokens.textScale,
                          fontWeight: FontWeight.w500,
                          color: tokens.accentText,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            UiCard(
              child: Text(
                tr(lang, 'toolsNoResults'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14 * tokens.textScale, color: tokens.textSecondary),
              ),
            )
          else
            Column(
              children: [
                for (int idx = 0; idx < grouped.entries.length; idx++) ...[
                  if (idx > 0) const SizedBox(height: 10),
                  _buildTopicGroup(
                    tokens,
                    lang,
                    grouped.entries.elementAt(idx).key,
                    grouped.entries.elementAt(idx).value,
                    idx,
                  ),
                ],
              ],
            ),
        ] else
          Column(
            children: [
              for (int i = 0; i < referenceTables.length; i++) ...[
                if (i > 0) SizedBox(height: tokens.cardGap),
                _buildTableCard(tokens, referenceTables[i]),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildTopicGroup(
    ResolvedThemeTokens tokens,
    String lang,
    String groupKey,
    List<FormulaItem> items,
    int idx,
  ) {
    final isOpen = _query.trim().isNotEmpty ? true : (_openTopics[groupKey] ?? (idx == 0));
    return UiCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _openTopics[groupKey] = !isOpen),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      groupKey,
                      style: GoogleFonts.outfit(
                        fontSize: 15 * tokens.textScale,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    '${items.length}',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 12,
                      color: tokens.textMuted,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isOpen ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                    size: 16,
                    color: tokens.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (isOpen)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                children: [
                  for (int i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _buildFormulaCard(tokens, lang, items[i]),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFormulaCard(
    ResolvedThemeTokens tokens,
    String lang,
    FormulaItem formula,
  ) {
    final isExpanded = _expandedFormulaId == formula.id;
    final isFav = _favoriteIds.contains(formula.id);
    final isCopied = _copiedId == formula.id;

    return UiInset(
      padding: EdgeInsets.all(tokens.cardPadSm),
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
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: tokens.accentSoft,
                            borderRadius: BorderRadius.circular(tokens.radiusControl),
                            border: Border.all(color: tokens.accentBorder),
                          ),
                          child: Text(
                            _subjectLabel(formula.subject, lang),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: tokens.accentText,
                            ),
                          ),
                        ),
                        if (formula.grade != null)
                          Text(
                            '${formula.grade} ${tr(lang, 'toolsGradeSuffix')}',
                            style: TextStyle(fontSize: 11, color: tokens.textMuted),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formula.name,
                      style: GoogleFonts.outfit(
                        fontSize: 15 * tokens.textScale,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _toggleFavorite(formula.id),
                child: SizedBox(
                  width: 38,
                  height: 38,
                  child: Icon(
                    LucideIcons.star,
                    size: 16,
                    color: isFav ? const Color(0xFFF59E0B) : tokens.textMuted,
                  ),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _copyText(formula.id, formula.expression),
                child: SizedBox(
                  width: 38,
                  height: 38,
                  child: Icon(
                    isCopied ? LucideIcons.check : LucideIcons.copy,
                    size: 16,
                    color: isCopied ? tokens.colorSuccess : tokens.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              borderRadius: BorderRadius.circular(tokens.radiusControl),
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Math.tex(
                formula.expression,
                mathStyle: MathStyle.display,
                textStyle: TextStyle(
                  fontSize: 16 * tokens.textScale,
                  color: tokens.textPrimary,
                ),
                onErrorFallback: (_) => Text(
                  formula.plain ?? formula.expression,
                  style: GoogleFonts.jetBrainsMono(
                    fontSize: 14 * tokens.textScale,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(
              () => _expandedFormulaId = isExpanded ? null : formula.id,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    formula.description,
                    maxLines: isExpanded ? null : 2,
                    overflow: isExpanded ? null : TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5 * tokens.textScale,
                      height: 1.45,
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  isExpanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                  size: 16,
                  color: tokens.textMuted,
                ),
              ],
            ),
          ),
          if (isExpanded) ...[
            if (formula.legend != null) ...[
              const SizedBox(height: 8),
              _DetailBox(
                label: tr(lang, 'toolsLegend'),
                text: formula.legend!,
              ),
            ],
            if (formula.conditions != null) ...[
              const SizedBox(height: 6),
              _DetailBox(
                label: tr(lang, 'toolsConditions'),
                text: formula.conditions!,
              ),
            ],
            if (formula.example != null) ...[
              const SizedBox(height: 6),
              _DetailBox(
                label: tr(lang, 'toolsExample'),
                text: formula.example!,
                mono: true,
              ),
            ],
            if (formula.tip != null) ...[
              const SizedBox(height: 6),
              _DetailBox(
                label: tr(lang, 'toolsTip'),
                text: formula.tip!,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildTableCard(ResolvedThemeTokens tokens, ReferenceTableData table) {
    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            table.title,
            style: GoogleFonts.outfit(
              fontSize: 16 * tokens.textScale,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
          Text(
            table.subtitle,
            style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 36,
              dataRowMinHeight: 34,
              dataRowMaxHeight: 40,
              horizontalMargin: 12,
              columnSpacing: 18,
              border: TableBorder.all(color: tokens.borderSubtle, borderRadius: BorderRadius.circular(8)),
              columns: table.headers
                  .map((h) => DataColumn(
                        label: Text(
                          h,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: tokens.accentText,
                          ),
                        ),
                      ))
                  .toList(),
              rows: table.rows
                  .map((r) => DataRow(
                        cells: r
                            .map((cell) => DataCell(
                                  Text(
                                    cell,
                                    style: GoogleFonts.jetBrainsMono(
                                      fontSize: 12,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                ))
                            .toList(),
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFavoritesSection(
    ResolvedThemeTokens tokens,
    String lang,
    List<FormulaItem> favs,
  ) {
    if (favs.isEmpty) {
      return UiCard(
        child: Column(
          children: [
            Icon(LucideIcons.star, size: 28, color: tokens.textMuted),
            const SizedBox(height: 8),
            Text(
              tr(lang, 'toolsFavEmptyTitle'),
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 16 * tokens.textScale,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tr(lang, 'toolsFavEmptyDesc'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5 * tokens.textScale, color: tokens.textSecondary),
            ),
            const SizedBox(height: 12),
            UiAccentButton(
              minHeight: 44,
              onTap: () => setState(() => _section = 'formulas'),
              child: Text(tr(lang, 'toolsSectionFormulas')),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < favs.length; i++) ...[
          if (i > 0) SizedBox(height: tokens.cardGap),
          UiCard(child: _buildFormulaCard(tokens, lang, favs[i])),
        ],
      ],
    );
  }

  Widget _buildSolverSection(ResolvedThemeTokens tokens, String lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UiCard(
          padding: const EdgeInsets.all(6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ('quadratic', tr(lang, 'solverTabQuadratic')),
                ('linear', tr(lang, 'solverTabLinear')),
                ('percent', tr(lang, 'solverTabPercent')),
                ('proportion', tr(lang, 'solverTabProportion')),
                ('average', tr(lang, 'solverTabAverage')),
              ].map((m) {
                final active = _solverMode == m.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _solverMode = m.$1),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 42),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: active
                          ? BoxDecoration(
                              color: tokens.accent,
                              borderRadius: BorderRadius.circular(tokens.radiusControl),
                            )
                          : null,
                      child: Text(
                        m.$2,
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
          ),
        ),
        SizedBox(height: tokens.cardGap),
        if (_solverMode == 'quadratic') _buildQuadraticCard(tokens, lang),
        if (_solverMode == 'linear') _buildLinearCard(tokens, lang),
        if (_solverMode == 'percent') _buildPercentCard(tokens, lang),
        if (_solverMode == 'proportion') _buildProportionCard(tokens, lang),
        if (_solverMode == 'average') _buildAverageCard(tokens, lang),
      ],
    );
  }

  Widget _buildQuadraticCard(ResolvedThemeTokens tokens, String lang) {
    final q = _quadRes;
    final v = _vietaRes;
    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiInset(
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                Expanded(
                  child: _SubModeBtn(
                    label: tr(lang, 'solverQuadFindRoots'),
                    active: _quadMode == 'solve',
                    onTap: () => setState(() => _quadMode = 'solve'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _SubModeBtn(
                    label: tr(lang, 'solverQuadReverseVieta'),
                    active: _quadMode == 'vieta',
                    onTap: () => setState(() => _quadMode = 'vieta'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_quadMode == 'solve') ...[
            Text(
              tr(lang, 'solverQuadTitle'),
              style: GoogleFonts.outfit(
                fontSize: 16 * tokens.textScale,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
              ),
            ),
            Text(
              'ax² + bx + c = 0',
              style: GoogleFonts.jetBrainsMono(fontSize: 12, color: tokens.textSecondary),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _NumField(label: 'a', controller: _aCtrl, onChanged: _recomputeSolver)),
                const SizedBox(width: 8),
                Expanded(child: _NumField(label: 'b', controller: _bCtrl, onChanged: _recomputeSolver)),
                const SizedBox(width: 8),
                Expanded(child: _NumField(label: 'c', controller: _cCtrl, onChanged: _recomputeSolver)),
              ],
            ),
            const SizedBox(height: 14),
            if (q == null || !q.valid)
              Text(tr(lang, 'solverInvalid'), style: TextStyle(color: tokens.colorDanger))
            else
              UiInset(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      q.equation,
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: tokens.accentText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (q.kind == 'two' || q.kind == 'one' || q.kind == 'complex') ...[
                      Text(
                        'D = b² − 4ac = ${_fmtNum(q.discriminant)}',
                        style: GoogleFonts.jetBrainsMono(fontSize: 13, color: tokens.textPrimary),
                      ),
                      if (q.isEvenB)
                        Text(
                          'D₁ = k² − ac = ${_fmtNum(q.d1)} (k = ${_fmtNum(q.k)})',
                          style: GoogleFonts.jetBrainsMono(fontSize: 12, color: tokens.textSecondary),
                        ),
                      const SizedBox(height: 6),
                      if (q.kind == 'two') ...[
                        Text(
                          'x₁ = ${_fmtNum(q.x1)}   ·   x₂ = ${_fmtNum(q.x2)}',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: tokens.colorSuccess,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${tr(lang, 'solverVietaCheck')}: x₁ + x₂ = ${_fmtNum(q.sumRoots)}, x₁·x₂ = ${_fmtNum(q.prodRoots)}',
                          style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                        ),
                        Text(
                          '${tr(lang, 'solverFactorization')}: ${q.factorization}',
                          style: GoogleFonts.jetBrainsMono(fontSize: 12, color: tokens.textPrimary),
                        ),
                      ] else if (q.kind == 'one') ...[
                        Text(
                          'x = ${_fmtNum(q.x1)}',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: tokens.colorSuccess,
                          ),
                        ),
                        Text(
                          '${tr(lang, 'solverFactorization')}: ${q.factorization}',
                          style: GoogleFonts.jetBrainsMono(fontSize: 12, color: tokens.textPrimary),
                        ),
                      ] else
                        Text(
                          'x₁,₂ = ${_fmtNum(q.realPart)} ± ${_fmtNum(q.imagPart)}i',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: tokens.colorWarning,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        '${tr(lang, 'solverVertex')}: (${_fmtNum(q.vertexX)}; ${_fmtNum(q.vertexY)})',
                        style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                      ),
                    ] else if (q.kind == 'linear')
                      Text(
                        'x = ${_fmtNum(q.x1)}',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: tokens.colorSuccess,
                        ),
                      )
                    else
                      Text(
                        q.kind == 'degenerate_inf' ? 'x ∈ ℝ (∞)' : '∅',
                        style: GoogleFonts.jetBrainsMono(fontSize: 14, color: tokens.colorWarning),
                      ),
                  ],
                ),
              ),
          ] else ...[
            Text(
              tr(lang, 'solverVietaTitle'),
              style: GoogleFonts.outfit(
                fontSize: 16 * tokens.textScale,
                fontWeight: FontWeight.w600,
                color: tokens.textPrimary,
              ),
            ),
            Text(
              tr(lang, 'solverVietaDesc'),
              style: TextStyle(fontSize: 12, color: tokens.textSecondary),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _NumField(label: 'x₁', controller: _vX1Ctrl, onChanged: _recomputeSolver)),
                const SizedBox(width: 8),
                Expanded(child: _NumField(label: 'x₂', controller: _vX2Ctrl, onChanged: _recomputeSolver)),
                const SizedBox(width: 8),
                Expanded(child: _NumField(label: 'a', controller: _vACtrl, onChanged: _recomputeSolver)),
              ],
            ),
            const SizedBox(height: 14),
            if (v == null || !v.valid)
              Text(tr(lang, 'solverInvalid'), style: TextStyle(color: tokens.colorDanger))
            else
              UiInset(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${tr(lang, 'solverSum')}: x₁ + x₂ = ${_fmtNum(v.sum)}',
                      style: GoogleFonts.jetBrainsMono(fontSize: 13, color: tokens.textPrimary),
                    ),
                    Text(
                      '${tr(lang, 'solverProduct')}: x₁ · x₂ = ${_fmtNum(v.prod)}',
                      style: GoogleFonts.jetBrainsMono(fontSize: 13, color: tokens.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      v.monicEquation,
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: tokens.accentText,
                      ),
                    ),
                    if (v.a != 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'a = ${_fmtNum(v.a)}: ${v.scaledEquation}',
                          style: GoogleFonts.jetBrainsMono(fontSize: 13, color: tokens.colorSuccess),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildLinearCard(ResolvedThemeTokens tokens, String lang) {
    final l = _linRes;
    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'kx + b = c',
            style: GoogleFonts.jetBrainsMono(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _NumField(label: 'k', controller: _linKCtrl, onChanged: _recomputeSolver)),
              const SizedBox(width: 8),
              Expanded(child: _NumField(label: 'b', controller: _linBCtrl, onChanged: _recomputeSolver)),
              const SizedBox(width: 8),
              Expanded(child: _NumField(label: 'c', controller: _linCCtrl, onChanged: _recomputeSolver)),
            ],
          ),
          const SizedBox(height: 14),
          if (l != null && l.valid)
            UiInset(
              padding: const EdgeInsets.all(14),
              child: Text(
                l.degenerate
                    ? (l.infinite ? 'x ∈ ℝ (∞)' : '∅')
                    : 'x = ${_fmtNum(l.rhs)} / ${_fmtNum(l.k)} = ${_fmtNum(l.x)}',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: tokens.accentText,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPercentCard(ResolvedThemeTokens tokens, String lang) {
    final p = _pctRes;
    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiInset(
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                ('of', tr(lang, 'solverPctOf')),
                ('whole', tr(lang, 'solverPctWhole')),
                ('change', tr(lang, 'solverPctChange')),
              ].map((m) {
                final sel = _pctMode == m.$1;
                return Expanded(
                  child: _SubModeBtn(
                    label: m.$2,
                    active: sel,
                    onTap: () {
                      setState(() => _pctMode = m.$1);
                      _recomputeSolver();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _NumField(label: '%', controller: _pct1Ctrl, onChanged: _recomputeSolver)),
              const SizedBox(width: 8),
              Expanded(
                child: _NumField(
                  label: _pctMode == 'whole' ? 'Часть' : 'Число',
                  controller: _pct2Ctrl,
                  onChanged: _recomputeSolver,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (p != null && p.valid)
            UiInset(
              padding: const EdgeInsets.all(14),
              child: Text(
                p.zeroError
                    ? '÷ 0'
                    : _pctMode == 'change'
                        ? '+${_fmtNum(p.v1)}%: ${_fmtNum(p.plusVal)}  ·  −${_fmtNum(p.v1)}%: ${_fmtNum(p.minusVal)}'
                        : '= ${_fmtNum(p.result)}',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: tokens.accentText,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProportionCard(ResolvedThemeTokens tokens, String lang) {
    final pr = _propRes;
    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'a : b = c : x',
            style: GoogleFonts.jetBrainsMono(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _NumField(label: 'a', controller: _propACtrl, onChanged: _recomputeSolver)),
              const SizedBox(width: 8),
              Expanded(child: _NumField(label: 'b', controller: _propBCtrl, onChanged: _recomputeSolver)),
              const SizedBox(width: 8),
              Expanded(child: _NumField(label: 'c', controller: _propCCtrl, onChanged: _recomputeSolver)),
            ],
          ),
          const SizedBox(height: 14),
          if (pr != null && pr.valid)
            UiInset(
              padding: const EdgeInsets.all(14),
              child: Text(
                pr.zeroA ? 'a ≠ 0' : 'x = (${_fmtNum(pr.b)} · ${_fmtNum(pr.c)}) / ${_fmtNum(pr.a)} = ${_fmtNum(pr.x)}',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: tokens.accentText,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAverageCard(ResolvedThemeTokens tokens, String lang) {
    final av = _avgRes;
    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _NumField(label: 'Числа (через запятую или пробел)', controller: _avgCtrl, onChanged: _recomputeSolver),
          const SizedBox(height: 14),
          if (av != null && av.valid)
            UiInset(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mean = ${_fmtNum(av.mean)}   ·   Median = ${_fmtNum(av.median)}',
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: tokens.accentText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'n = ${av.count} · Sum = ${_fmtNum(av.sum)} · Min = ${_fmtNum(av.min)} · Max = ${_fmtNum(av.max)}',
                    style: GoogleFonts.jetBrainsMono(fontSize: 12, color: tokens.textSecondary),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ChipButton extends StatelessWidget {
  final String label;
  final bool active;
  final bool small;
  final IconData? icon;
  final VoidCallback onTap;

  const _ChipButton({
    required this.label,
    required this.active,
    required this.onTap,
    this.small = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: small ? 34 : 38),
        padding: EdgeInsets.symmetric(horizontal: small ? 10 : 12),
        decoration: BoxDecoration(
          color: active ? tokens.accent : tokens.bgSurface,
          borderRadius: BorderRadius.circular(tokens.radiusControl),
          border: Border.all(color: active ? Colors.transparent : tokens.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: active ? tokens.accentFg : tokens.textSecondary),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: (small ? 11.5 : 12.5) * tokens.textScale,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                color: active ? tokens.accentFg : tokens.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailBox extends StatelessWidget {
  final String label;
  final String text;
  final bool mono;

  const _DetailBox({required this.label, required this.text, this.mono = false});

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(tokens.radiusControl),
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: tokens.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            text,
            style: mono
                ? GoogleFonts.jetBrainsMono(
                    fontSize: 12 * tokens.textScale,
                    color: tokens.textPrimary,
                  )
                : TextStyle(
                    fontSize: 12.5 * tokens.textScale,
                    height: 1.4,
                    color: tokens.textPrimary,
                  ),
          ),
        ],
      ),
    );
  }
}

class _SubModeBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SubModeBtn({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: active
            ? BoxDecoration(
                color: tokens.accent,
                borderRadius: BorderRadius.circular(tokens.radiusControl),
              )
            : null,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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

class _NumField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final VoidCallback onChanged;

  const _NumField({
    required this.label,
    required this.controller,
    required this.onChanged,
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: TextField(
            controller: controller,
            onChanged: (_) => onChanged(),
            style: GoogleFonts.jetBrainsMono(
              fontSize: 14 * tokens.textScale,
              color: tokens.textPrimary,
            ),
            decoration: const InputDecoration(isDense: true, border: InputBorder.none),
          ),
        ),
      ],
    );
  }
}

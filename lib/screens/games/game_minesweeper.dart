import 'dart:async';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../i18n/app_translations.dart';
import '../../src/rust/api.dart' as rust_api;
import '../../src/rust/games.dart';
import '../../src/rust/models.dart';
import '../../theme/theme_presets.dart';
import '../../widgets/ui_primitives.dart';

class GameMinesweeper extends StatefulWidget {
  final String lang;
  final bool muted;
  final VoidCallback onToggleMute;

  const GameMinesweeper({
    super.key,
    required this.lang,
    required this.muted,
    required this.onToggleMute,
  });

  @override
  State<GameMinesweeper> createState() => _GameMinesweeperState();
}

class _GameMinesweeperState extends State<GameMinesweeper> {
  String _difficulty = 'easy';
  MinesGameState? _game;
  bool _flagMode = false;
  int _elapsed = 0;
  Timer? _timer;
  GamesRecords? _records;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    final rec = await rust_api.getGamesRecords();
    final g = await rust_api.gameMinesNew(difficulty: _difficulty);
    if (!mounted) return;
    setState(() {
      _records = rec;
      _game = g;
      _elapsed = 0;
    });
  }

  Future<void> _newGame(String diff) async {
    _timer?.cancel();
    final g = await rust_api.gameMinesNew(difficulty: diff);
    if (!mounted) return;
    setState(() {
      _difficulty = diff;
      _game = g;
      _elapsed = 0;
    });
  }

  void _startTimerIfNeeded() {
    if (_timer != null && _timer!.isActive) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _game?.status == 'playing') {
        setState(() => _elapsed++);
      }
    });
  }

  Future<void> _onCellTap(int r, int c) async {
    final g = _game;
    if (g == null || g.status != 'playing') return;
    if (_flagMode) {
      await _onCellFlag(r, c);
      return;
    }
    _startTimerIfNeeded();
    final next = await rust_api.gameMinesReveal(state: g, row: r, col: c);
    if (!mounted) return;
    setState(() => _game = next);
    if (next.status != 'playing') {
      _timer?.cancel();
      if (next.status == 'won') {
        await _saveBestTime(_elapsed);
      }
    }
  }

  Future<void> _onCellFlag(int r, int c) async {
    final g = _game;
    if (g == null || g.status != 'playing') return;
    final next = await rust_api.gameMinesToggleFlag(state: g, row: r, col: c);
    if (!mounted) return;
    setState(() => _game = next);
  }

  Future<void> _saveBestTime(int sec) async {
    final rec = _records;
    if (rec == null) return;
    final prev = _difficulty == 'easy' ? rec.minesBest.easy : rec.minesBest.medium;
    if (prev != null && prev <= sec) return;
    final nextBest = MinesBest(
      easy: _difficulty == 'easy' ? sec : rec.minesBest.easy,
      medium: _difficulty == 'medium' ? sec : rec.minesBest.medium,
    );
    final updated = GamesRecords(
      best2048: rec.best2048,
      state2048: rec.state2048,
      minesBest: nextBest,
      memoryBest: rec.memoryBest,
      reactionBest: rec.reactionBest,
      tttStats: rec.tttStats,
      gamesMuted: rec.gamesMuted,
    );
    _records = updated;
    await rust_api.saveGamesRecords(records: updated);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final lang = widget.lang;
    final g = _game;
    final flaggedCount = g == null
        ? 0
        : g.grid.expand((r) => r).where((c) => c.flagged).length;
    final minesLeft = (g?.minesCount ?? 10) - flaggedCount;
    final best = _difficulty == 'easy'
        ? _records?.minesBest.easy
        : _records?.minesBest.medium;

    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: UiInset(
                  padding: const EdgeInsets.all(3),
                  child: Row(
                    children: [
                      ('easy', tr(lang, 'minesEasy')),
                      ('medium', tr(lang, 'minesMedium')),
                    ].map((d) {
                      final active = _difficulty == d.$1;
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _newGame(d.$1),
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
                              d.$2,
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
              ),
              const SizedBox(width: 8),
              UiOutlineButton(
                minHeight: 40,
                padding: EdgeInsets.zero,
                onTap: widget.onToggleMute,
                child: Icon(
                  widget.muted ? LucideIcons.volumeX : LucideIcons.volume2,
                  size: 16,
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              UiOutlineButton(
                minHeight: 40,
                padding: EdgeInsets.zero,
                onTap: () => _newGame(_difficulty),
                child: Icon(LucideIcons.rotateCcw, size: 16, color: tokens.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${tr(lang, 'minesMines')}: $minesLeft',
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              ),
              Text(
                '${tr(lang, 'gameTime')}: ${_elapsed}s${best != null ? ' · ${tr(lang, 'gameBest')}: ${best}s' : ''}',
                style: GoogleFonts.jetBrainsMono(fontSize: 12, color: tokens.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _flagMode = false),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: !_flagMode ? tokens.accent : tokens.bgInset,
                      borderRadius: BorderRadius.circular(tokens.radiusControl),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.mousePointerClick,
                          size: 15,
                          color: !_flagMode ? tokens.accentFg : tokens.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tr(lang, 'minesReveal'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: !_flagMode ? tokens.accentFg : tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _flagMode = true),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _flagMode ? tokens.accent : tokens.bgInset,
                      borderRadius: BorderRadius.circular(tokens.radiusControl),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.flag,
                          size: 15,
                          color: _flagMode ? tokens.accentFg : tokens.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tr(lang, 'minesFlag'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _flagMode ? tokens.accentFg : tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (g != null)
            AspectRatio(
              aspectRatio: 1,
              child: Column(
                children: [
                  for (int r = 0; r < g.size; r++)
                    Expanded(
                      child: Row(
                        children: [
                          for (int c = 0; c < g.size; c++)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(1.5),
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _onCellTap(r, c),
                                  onLongPress: () => _onCellFlag(r, c),
                                  child: Builder(builder: (_) {
                                    final cell = g.grid[r][c];
                                    return Container(
                                      decoration: BoxDecoration(
                                        color: cell.revealed
                                            ? (cell.isMine
                                                ? tokens.colorDangerSoft
                                                : tokens.bgInset)
                                            : tokens.bgElevated,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: cell.revealed
                                              ? tokens.borderSubtle
                                              : tokens.borderStrong,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: cell.revealed
                                          ? (cell.isMine
                                              ? Icon(
                                                  LucideIcons.bomb,
                                                  size: 14,
                                                  color: tokens.colorDanger,
                                                )
                                              : cell.adjacent > 0
                                                  ? Text(
                                                      '${cell.adjacent}',
                                                      style: GoogleFonts.jetBrainsMono(
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.w700,
                                                        color: tokens.accentText,
                                                      ),
                                                    )
                                                  : null)
                                          : (cell.flagged
                                              ? Icon(
                                                  LucideIcons.flag,
                                                  size: 13,
                                                  color: tokens.colorWarning,
                                                )
                                              : null),
                                    );
                                  }),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (g != null && g.status != 'playing') ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: g.status == 'won' ? tokens.colorSuccessSoft : tokens.colorDangerSoft,
                borderRadius: BorderRadius.circular(tokens.radiusControl),
                border: Border.all(
                  color: g.status == 'won' ? tokens.colorSuccessBorder : tokens.colorDangerBorder,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    g.status == 'won' ? tr(lang, 'gameWin') : tr(lang, 'gameLose'),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: g.status == 'won' ? tokens.colorSuccess : tokens.colorDanger,
                    ),
                  ),
                  UiAccentButton(
                    minHeight: 36,
                    onTap: () => _newGame(_difficulty),
                    child: Text(tr(lang, 'gamePlayAgain')),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            tr(lang, 'minesHint'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5 * tokens.textScale, color: tokens.textMuted),
          ),
        ],
      ),
    );
  }
}

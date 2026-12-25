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

class Game2048 extends StatefulWidget {
  final String lang;
  final bool muted;
  final VoidCallback onToggleMute;

  const Game2048({
    super.key,
    required this.lang,
    required this.muted,
    required this.onToggleMute,
  });

  @override
  State<Game2048> createState() => _Game2048State();
}

class _Game2048State extends State<Game2048> {
  State2048? _state;
  int _best = 0;
  GamesRecords? _records;
  Offset? _dragStart;
  Offset? _dragLast;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final rec = await rust_api.getGamesRecords();
    final st = rec.state2048 ?? await rust_api.game2048New();
    if (!mounted) return;
    setState(() {
      _records = rec;
      _best = rec.best2048;
      _state = st;
    });
  }

  Future<void> _persist(State2048 next) async {
    final rec = _records;
    if (rec == null) return;
    final nextBest = next.score > _best ? next.score : _best;
    final updated = GamesRecords(
      best2048: nextBest,
      state2048: next,
      minesBest: rec.minesBest,
      memoryBest: rec.memoryBest,
      reactionBest: rec.reactionBest,
      tttStats: rec.tttStats,
      gamesMuted: rec.gamesMuted,
    );
    _records = updated;
    if (mounted) setState(() => _best = nextBest);
    await rust_api.saveGamesRecords(records: updated);
  }

  Future<void> _move(String dir) async {
    final st = _state;
    if (st == null || st.over) return;
    final (next, moved, _) = await rust_api.game2048Move(state: st, dir: dir);
    if (!moved || !mounted) return;
    setState(() => _state = next);
    unawaited(_persist(next));
  }

  Future<void> _undo() async {
    final st = _state;
    if (st == null || st.prevBoard == null) return;
    final next = await rust_api.game2048Undo(state: st);
    if (!mounted) return;
    setState(() => _state = next);
    unawaited(_persist(next));
  }

  Future<void> _newGame() async {
    final next = await rust_api.game2048New();
    if (!mounted) return;
    setState(() => _state = next);
    unawaited(_persist(next));
  }

  (Color bg, Color fg) _tileColors(int val, ResolvedThemeTokens tokens) {
    return switch (val) {
      0 => (tokens.bgInset, Colors.transparent),
      2 => (const Color(0xFFEEE4DA), const Color(0xFF1F2937)),
      4 => (const Color(0xFFEDE0C8), const Color(0xFF1F2937)),
      8 => (const Color(0xFFF2B179), Colors.white),
      16 => (const Color(0xFFF59563), Colors.white),
      32 => (const Color(0xFFF67C5F), Colors.white),
      64 => (const Color(0xFFF65E3B), Colors.white),
      128 => (const Color(0xFFEDCF72), const Color(0xFF1F2937)),
      256 => (const Color(0xFFEDCC61), const Color(0xFF1F2937)),
      512 => (const Color(0xFFEDC850), const Color(0xFF1F2937)),
      1024 => (const Color(0xFFEDC53F), Colors.white),
      _ => (tokens.accent, tokens.accentFg),
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final lang = widget.lang;
    final st = _state;

    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    _StatPill(label: tr(lang, 'gameScore'), value: '${st?.score ?? 0}'),
                    const SizedBox(width: 8),
                    _StatPill(label: tr(lang, 'gameBest'), value: '$_best'),
                  ],
                ),
              ),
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
                onTap: st?.prevBoard != null ? _undo : null,
                child: Icon(
                  LucideIcons.undo2,
                  size: 16,
                  color: st?.prevBoard != null ? tokens.textPrimary : tokens.textMuted,
                ),
              ),
              const SizedBox(width: 6),
              UiOutlineButton(
                minHeight: 40,
                padding: EdgeInsets.zero,
                onTap: _newGame,
                child: Icon(LucideIcons.rotateCcw, size: 16, color: tokens.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (st != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (d) {
                _dragStart = d.localPosition;
                _dragLast = d.localPosition;
              },
              onPanUpdate: (d) => _dragLast = d.localPosition,
              onPanEnd: (d) {
                if (_dragStart == null) return;
                final v = d.velocity.pixelsPerSecond;
                final delta = (_dragLast ?? _dragStart!) - _dragStart!;
                _dragStart = null;
                _dragLast = null;
                if (delta.dx.abs() > delta.dy.abs() && (delta.dx.abs() > 24 || v.dx.abs() > 80)) {
                  _move((delta.dx.abs() > 24 ? delta.dx : v.dx) > 0 ? 'right' : 'left');
                } else if (delta.dy.abs() > 24 || v.dy.abs() > 80) {
                  _move((delta.dy.abs() > 24 ? delta.dy : v.dy) > 0 ? 'down' : 'up');
                }
              },
              child: AspectRatio(
                aspectRatio: 1,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: tokens.bgElevated,
                    borderRadius: BorderRadius.circular(tokens.radiusCard),
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Stack(
                    children: [
                      Column(
                        children: [
                          for (int r = 0; r < 4; r++) ...[
                            if (r > 0) const SizedBox(height: 8),
                            Expanded(
                              child: Row(
                                children: [
                                  for (int c = 0; c < 4; c++) ...[
                                    if (c > 0) const SizedBox(width: 8),
                                    Expanded(
                                      child: Builder(builder: (_) {
                                        final val = st.board[r][c];
                                        final (bg, fg) = _tileColors(val, tokens);
                                        return Container(
                                          decoration: BoxDecoration(
                                            color: bg,
                                            borderRadius:
                                                BorderRadius.circular(tokens.radiusControl),
                                          ),
                                          alignment: Alignment.center,
                                          child: val > 0
                                              ? Text(
                                                  '$val',
                                                  style: GoogleFonts.jetBrainsMono(
                                                    fontSize: val >= 1000
                                                        ? 18
                                                        : val >= 100
                                                            ? 22
                                                            : 26,
                                                    fontWeight: FontWeight.w700,
                                                    color: fg,
                                                  ),
                                                )
                                              : null,
                                        );
                                      }),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (st.over)
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(tokens.radiusControl),
                            ),
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  st.won ? tr(lang, 'gameWin') : tr(lang, 'gameLose'),
                                  style: GoogleFonts.outfit(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                UiAccentButton(
                                  onTap: _newGame,
                                  child: Text(tr(lang, 'gamePlayAgain')),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ArrowBtn(icon: LucideIcons.arrowLeft, onTap: () => _move('left')),
              const SizedBox(width: 8),
              Column(
                children: [
                  _ArrowBtn(icon: LucideIcons.arrowUp, onTap: () => _move('up')),
                  const SizedBox(height: 8),
                  _ArrowBtn(icon: LucideIcons.arrowDown, onTap: () => _move('down')),
                ],
              ),
              const SizedBox(width: 8),
              _ArrowBtn(icon: LucideIcons.arrowRight, onTap: () => _move('right')),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tr(lang, 'game2048Hint'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5 * tokens.textScale, color: tokens.textMuted),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  const _StatPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    return UiInset(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 10, color: tokens.textMuted)),
          Text(
            value,
            style: GoogleFonts.jetBrainsMono(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ArrowBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _ArrowBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    return UiOutlineButton(
      minHeight: 42,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      onTap: onTap,
      child: Icon(icon, size: 18, color: tokens.textPrimary),
    );
  }
}

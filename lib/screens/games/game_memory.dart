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

const List<IconData> _iconPool = [
  LucideIcons.atom,
  LucideIcons.bookOpen,
  LucideIcons.compass,
  LucideIcons.flame,
  LucideIcons.flaskConical,
  LucideIcons.globe,
  LucideIcons.headphones,
  LucideIcons.lightbulb,
  LucideIcons.music,
  LucideIcons.palette,
];

const List<Color> _iconColors = [
  Color(0xFF38BDF8),
  Color(0xFF34D399),
  Color(0xFFFBBF24),
  Color(0xFFFB7185),
  Color(0xFFA78BFA),
  Color(0xFF22D3EE),
  Color(0xFFF472B6),
  Color(0xFFA3E635),
  Color(0xFFFB923C),
  Color(0xFF818CF8),
];

class GameMemory extends StatefulWidget {
  final String lang;
  final bool muted;
  final VoidCallback onToggleMute;

  const GameMemory({
    super.key,
    required this.lang,
    required this.muted,
    required this.onToggleMute,
  });

  @override
  State<GameMemory> createState() => _GameMemoryState();
}

class _GameMemoryState extends State<GameMemory> {
  String _mode = 'easy';
  List<MemoryCard> _cards = const [];
  final List<int> _selected = [];
  int _moves = 0;
  int _elapsed = 0;
  bool _started = false;
  bool _locked = false;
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
    final deck = await rust_api.gameMemoryNew(mode: _mode);
    if (!mounted) return;
    setState(() {
      _records = rec;
      _cards = deck;
    });
  }

  Future<void> _restart(String mode) async {
    _timer?.cancel();
    final deck = await rust_api.gameMemoryNew(mode: mode);
    if (!mounted) return;
    setState(() {
      _mode = mode;
      _cards = deck;
      _selected.clear();
      _moves = 0;
      _elapsed = 0;
      _started = false;
      _locked = false;
    });
  }

  void _startTimer() {
    if (_started) return;
    _started = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsed++);
    });
  }

  Future<void> _onTapCard(int idx) async {
    if (_locked) return;
    final card = _cards[idx];
    if (card.flipped || card.matched) return;
    _startTimer();

    final next = List<MemoryCard>.from(_cards);
    next[idx] = MemoryCard(
      id: card.id,
      pairId: card.pairId,
      flipped: true,
      matched: false,
    );
    _selected.add(idx);
    setState(() => _cards = next);

    if (_selected.length == 2) {
      final i1 = _selected[0];
      final i2 = _selected[1];
      _moves++;
      _locked = true;
      final c1 = next[i1];
      final c2 = next[i2];
      if (c1.pairId == c2.pairId) {
        next[i1] = MemoryCard(id: c1.id, pairId: c1.pairId, flipped: true, matched: true);
        next[i2] = MemoryCard(id: c2.id, pairId: c2.pairId, flipped: true, matched: true);
        _selected.clear();
        _locked = false;
        setState(() => _cards = next);
        if (next.every((c) => c.matched)) {
          _timer?.cancel();
          await _saveBestMoves(_moves);
        }
      } else {
        Future.delayed(const Duration(milliseconds: 650), () {
          if (!mounted) return;
          final reset = List<MemoryCard>.from(_cards);
          reset[i1] = MemoryCard(id: c1.id, pairId: c1.pairId, flipped: false, matched: false);
          reset[i2] = MemoryCard(id: c2.id, pairId: c2.pairId, flipped: false, matched: false);
          _selected.clear();
          _locked = false;
          setState(() => _cards = reset);
        });
      }
    }
  }

  Future<void> _saveBestMoves(int moves) async {
    final rec = _records;
    if (rec == null) return;
    final prev = _mode == 'easy' ? rec.memoryBest.easy : rec.memoryBest.hard;
    if (prev != null && prev <= moves) return;
    final updated = GamesRecords(
      best2048: rec.best2048,
      state2048: rec.state2048,
      minesBest: rec.minesBest,
      memoryBest: MemoryBest(
        easy: _mode == 'easy' ? moves : rec.memoryBest.easy,
        hard: _mode == 'hard' ? moves : rec.memoryBest.hard,
      ),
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
    final allMatched = _cards.isNotEmpty && _cards.every((c) => c.matched);
    final best = _mode == 'easy' ? _records?.memoryBest.easy : _records?.memoryBest.hard;

    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr(lang, 'memorySubtitle'),
                  style: TextStyle(fontSize: 12 * tokens.textScale, color: tokens.textSecondary),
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
                onTap: () => _restart(_mode),
                child: Icon(LucideIcons.rotateCcw, size: 16, color: tokens.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          UiInset(
            padding: const EdgeInsets.all(3),
            child: Row(
              children: [
                ('easy', tr(lang, 'memoryEasy')),
                ('hard', tr(lang, 'memoryHard')),
              ].map((m) {
                final active = _mode == m.$1;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _restart(m.$1),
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
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${tr(lang, 'gameMoves')}: $_moves${best != null ? ' · ${tr(lang, 'gameBest')}: $best' : ''}',
                style: GoogleFonts.jetBrainsMono(fontSize: 12, color: tokens.textSecondary),
              ),
              Text(
                '${tr(lang, 'gameTime')}: ${_elapsed}s',
                style: GoogleFonts.jetBrainsMono(fontSize: 12, color: tokens.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1,
            ),
            itemCount: _cards.length,
            itemBuilder: (_, idx) {
              final c = _cards[idx];
              final show = c.flipped || c.matched;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _onTapCard(idx),
                child: Container(
                  decoration: BoxDecoration(
                    color: c.matched
                        ? tokens.accentSoft
                        : show
                            ? tokens.bgSurface
                            : tokens.bgElevated,
                    borderRadius: BorderRadius.circular(tokens.radiusControl),
                    border: Border.all(
                      color: c.matched ? tokens.accent : tokens.borderSubtle,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: show
                      ? Icon(
                          _iconPool[c.pairId % _iconPool.length],
                          size: 24,
                          color: _iconColors[c.pairId % _iconColors.length],
                        )
                      : Icon(LucideIcons.sparkles, size: 16, color: tokens.textMuted),
                ),
              );
            },
          ),
          if (allMatched) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: tokens.colorSuccessSoft,
                borderRadius: BorderRadius.circular(tokens.radiusControl),
                border: Border.all(color: tokens.colorSuccessBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      tr(lang, 'memoryWinMsg'),
                      style: TextStyle(fontSize: 12.5, color: tokens.colorSuccess),
                    ),
                  ),
                  const SizedBox(width: 8),
                  UiAccentButton(
                    minHeight: 36,
                    onTap: () => _restart(_mode),
                    child: Text(tr(lang, 'gamePlayAgain')),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

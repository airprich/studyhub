import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../i18n/app_translations.dart';
import '../src/rust/api.dart' as rust_api;
import '../src/rust/games.dart';
import '../src/rust/models.dart';
import '../theme/theme_presets.dart';
import '../widgets/ui_primitives.dart';
import 'games/game_2048.dart';
import 'games/game_memory.dart';
import 'games/game_minesweeper.dart';
import 'games/game_reaction.dart';
import 'games/game_tictactoe.dart';

class GamesTab extends StatefulWidget {
  final AppSettings settings;
  final ScrollController scrollController;

  const GamesTab({
    super.key,
    required this.settings,
    required this.scrollController,
  });

  @override
  State<GamesTab> createState() => _GamesTabState();
}

class _GamesTabState extends State<GamesTab> {
  String _activeGame = '2048';
  bool _muted = false;
  GamesRecords? _records;

  @override
  void initState() {
    super.initState();
    _loadMuted();
  }

  Future<void> _loadMuted() async {
    final rec = await rust_api.getGamesRecords();
    if (!mounted) return;
    setState(() {
      _records = rec;
      _muted = rec.gamesMuted;
    });
  }

  Future<void> _toggleMute() async {
    final next = !_muted;
    setState(() => _muted = next);
    final rec = _records ?? await rust_api.getGamesRecords();
    final updated = GamesRecords(
      best2048: rec.best2048,
      state2048: rec.state2048,
      minesBest: rec.minesBest,
      memoryBest: rec.memoryBest,
      reactionBest: rec.reactionBest,
      tttStats: rec.tttStats,
      gamesMuted: next,
    );
    _records = updated;
    await rust_api.saveGamesRecords(records: updated);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final lang = widget.settings.language;
    final gap = tokens.cardGap;
    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW >= 1024;

    final games = [
      ('2048', tr(lang, 'game2048'), LucideIcons.layoutGrid),
      ('minesweeper', tr(lang, 'gameMines'), LucideIcons.bomb),
      ('memory', tr(lang, 'gameMemory'), LucideIcons.grid2x2),
      ('reaction', tr(lang, 'gameReaction'), LucideIcons.zap),
      ('tictactoe', tr(lang, 'gameTicTacToe'), LucideIcons.hash),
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
                tr(lang, 'gamesTitle'),
                style: GoogleFonts.outfit(
                  fontSize: 18 * tokens.textScale,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              ),
              Text(
                tr(lang, 'gamesSubtitle'),
                style: TextStyle(
                  fontSize: 12 * tokens.textScale,
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              UiCard(
                padding: const EdgeInsets.all(6),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: games.map((g) {
                      final active = _activeGame == g.$1;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _activeGame = g.$1),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: active
                                ? BoxDecoration(
                                    color: tokens.accent,
                                    borderRadius: BorderRadius.circular(tokens.radiusControl),
                                  )
                                : null,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  g.$3,
                                  size: 16,
                                  color: active ? tokens.accentFg : tokens.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  g.$2,
                                  style: TextStyle(
                                    fontSize: 12.5 * tokens.textScale,
                                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                                    color: active ? tokens.accentFg : tokens.textSecondary,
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
              ),
              SizedBox(height: gap),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 576),
                  child: switch (_activeGame) {
                    'minesweeper' => GameMinesweeper(
                        lang: lang,
                        muted: _muted,
                        onToggleMute: _toggleMute,
                      ),
                    'memory' => GameMemory(
                        lang: lang,
                        muted: _muted,
                        onToggleMute: _toggleMute,
                      ),
                    'reaction' => GameReaction(
                        lang: lang,
                        muted: _muted,
                        onToggleMute: _toggleMute,
                      ),
                    'tictactoe' => GameTicTacToe(
                        lang: lang,
                        muted: _muted,
                        onToggleMute: _toggleMute,
                      ),
                    _ => Game2048(
                        lang: lang,
                        muted: _muted,
                        onToggleMute: _toggleMute,
                      ),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

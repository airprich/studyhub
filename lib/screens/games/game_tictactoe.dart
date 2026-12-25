import 'dart:typed_data';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../i18n/app_translations.dart';
import '../../src/rust/api.dart' as rust_api;
import '../../src/rust/games.dart';
import '../../src/rust/models.dart';
import '../../theme/theme_presets.dart';
import '../../widgets/ui_primitives.dart';

class GameTicTacToe extends StatefulWidget {
  final String lang;
  final bool muted;
  final VoidCallback onToggleMute;

  const GameTicTacToe({
    super.key,
    required this.lang,
    required this.muted,
    required this.onToggleMute,
  });

  @override
  State<GameTicTacToe> createState() => _GameTicTacToeState();
}

class _GameTicTacToeState extends State<GameTicTacToe> {
  String _difficulty = 'easy';
  List<String> _board = List.filled(9, '');
  bool _playerTurn = true;
  TttWinnerResult _result = TttWinnerResult(winner: null, line: Int32List(0));
  GamesRecords? _records;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final rec = await rust_api.getGamesRecords();
    if (!mounted) return;
    setState(() => _records = rec);
  }

  Future<void> _onCellTap(int idx) async {
    if (!_playerTurn || _board[idx].isNotEmpty || _result.winner != null) return;
    final next = List<String>.from(_board)..[idx] = 'X';
    setState(() {
      _board = next;
      _playerTurn = false;
    });

    final res = await rust_api.gameTttWinner(board: next);
    if (!mounted) return;
    if (res.winner != null) {
      setState(() => _result = res);
      await _recordOutcome(res.winner!);
      return;
    }

    await Future.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    final botIdx = await rust_api.gameTttBotMove(board: next, difficulty: _difficulty);
    if (botIdx >= 0 && botIdx < 9) {
      next[botIdx] = 'O';
    }
    final botRes = await rust_api.gameTttWinner(board: next);
    if (!mounted) return;
    setState(() {
      _board = next;
      _result = botRes;
      _playerTurn = true;
    });
    if (botRes.winner != null) {
      await _recordOutcome(botRes.winner!);
    }
  }

  Future<void> _recordOutcome(String winner) async {
    final rec = _records;
    if (rec == null) return;
    final s = rec.tttStats;
    final nextStats = TttStats(
      wins: s.wins + (winner == 'X' ? 1 : 0),
      losses: s.losses + (winner == 'O' ? 1 : 0),
      draws: s.draws + (winner == 'draw' ? 1 : 0),
    );
    final updated = GamesRecords(
      best2048: rec.best2048,
      state2048: rec.state2048,
      minesBest: rec.minesBest,
      memoryBest: rec.memoryBest,
      reactionBest: rec.reactionBest,
      tttStats: nextStats,
      gamesMuted: rec.gamesMuted,
    );
    _records = updated;
    await rust_api.saveGamesRecords(records: updated);
    if (mounted) setState(() {});
  }

  void _restart() {
    setState(() {
      _board = List.filled(9, '');
      _playerTurn = true;
      _result = TttWinnerResult(winner: null, line: Int32List(0));
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final lang = widget.lang;
    final stats = _records?.tttStats;

    final statusText = switch (_result.winner) {
      'X' => tr(lang, 'tttYouWin'),
      'O' => tr(lang, 'tttBotWins'),
      'draw' => tr(lang, 'tttDraw'),
      _ => _playerTurn ? tr(lang, 'tttYourTurn') : tr(lang, 'tttBotTurn'),
    };

    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr(lang, 'tttSubtitle'),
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
                onTap: _restart,
                child: Icon(LucideIcons.rotateCcw, size: 16, color: tokens.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          UiInset(
            padding: const EdgeInsets.all(3),
            child: Row(
              children: [
                ('easy', tr(lang, 'tttEasy')),
                ('hard', tr(lang, 'tttHard')),
              ].map((d) {
                final active = _difficulty == d.$1;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      setState(() => _difficulty = d.$1);
                      _restart();
                    },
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
          Text(
            statusText,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 16 * tokens.textScale,
              fontWeight: FontWeight.w600,
              color: _result.winner == 'X'
                  ? tokens.colorSuccess
                  : _result.winner == 'O'
                      ? tokens.colorDanger
                      : tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: AspectRatio(
                aspectRatio: 1,
                child: GridView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: 9,
                  itemBuilder: (_, idx) {
                    final val = _board[idx];
                    final isWinCell = _result.line.contains(idx);
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _onCellTap(idx),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isWinCell ? tokens.accentSoft : tokens.bgInset,
                          borderRadius: BorderRadius.circular(tokens.radiusControl),
                          border: Border.all(
                            color: isWinCell ? tokens.accent : tokens.borderSubtle,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: val == 'X'
                            ? Icon(LucideIcons.x, size: 34, color: tokens.accentText)
                            : val == 'O'
                                ? Icon(LucideIcons.circle, size: 30, color: tokens.colorInfo)
                                : null,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Text(
                '${tr(lang, 'tttWins')}: ${stats?.wins ?? 0}',
                style: GoogleFonts.jetBrainsMono(fontSize: 12, color: tokens.colorSuccess),
              ),
              Text(
                '${tr(lang, 'tttDraws')}: ${stats?.draws ?? 0}',
                style: GoogleFonts.jetBrainsMono(fontSize: 12, color: tokens.textSecondary),
              ),
              Text(
                '${tr(lang, 'tttLosses')}: ${stats?.losses ?? 0}',
                style: GoogleFonts.jetBrainsMono(fontSize: 12, color: tokens.colorDanger),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

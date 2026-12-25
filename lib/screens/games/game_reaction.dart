import 'dart:async';
import 'dart:math' as math;
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../i18n/app_translations.dart';
import '../../src/rust/api.dart' as rust_api;
import '../../src/rust/games.dart';
import '../../theme/theme_presets.dart';
import '../../widgets/ui_primitives.dart';

class GameReaction extends StatefulWidget {
  final String lang;
  final bool muted;
  final VoidCallback onToggleMute;

  const GameReaction({
    super.key,
    required this.lang,
    required this.muted,
    required this.onToggleMute,
  });

  @override
  State<GameReaction> createState() => _GameReactionState();
}

class _GameReactionState extends State<GameReaction> {
  String _phase = 'idle'; // idle | waiting | go | early | result | done
  final List<int> _times = [];
  int? _lastMs;
  int? _bestAvg;
  Timer? _waitTimer;
  DateTime? _goStart;
  GamesRecords? _records;

  @override
  void initState() {
    super.initState();
    _loadBest();
  }

  @override
  void dispose() {
    _waitTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadBest() async {
    final rec = await rust_api.getGamesRecords();
    if (!mounted) return;
    setState(() {
      _records = rec;
      _bestAvg = rec.reactionBest?.toInt();
    });
  }

  void _scheduleGreen() {
    _waitTimer?.cancel();
    setState(() => _phase = 'waiting');
    final delayMs = 1400 + math.Random().nextInt(2400);
    _waitTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted) return;
      _goStart = DateTime.now();
      setState(() => _phase = 'go');
    });
  }

  Future<void> _onPadTap() async {
    if (_phase == 'idle' || _phase == 'result' || _phase == 'early') {
      _scheduleGreen();
      return;
    }
    if (_phase == 'waiting') {
      _waitTimer?.cancel();
      setState(() => _phase = 'early');
      return;
    }
    if (_phase == 'go' && _goStart != null) {
      final delta = math.max(1, DateTime.now().difference(_goStart!).inMilliseconds);
      _times.add(delta);
      _lastMs = delta;
      if (_times.length >= 5) {
        final avg = (_times.reduce((a, b) => a + b) / _times.length).round();
        setState(() => _phase = 'done');
        await _saveBestAvg(avg);
      } else {
        setState(() => _phase = 'result');
      }
    }
  }

  Future<void> _saveBestAvg(int avg) async {
    final rec = _records;
    if (rec == null) return;
    if (_bestAvg != null && _bestAvg! <= avg) return;
    final updated = GamesRecords(
      best2048: rec.best2048,
      state2048: rec.state2048,
      minesBest: rec.minesBest,
      memoryBest: rec.memoryBest,
      reactionBest: avg,
      tttStats: rec.tttStats,
      gamesMuted: rec.gamesMuted,
    );
    _records = updated;
    if (mounted) setState(() => _bestAvg = avg);
    await rust_api.saveGamesRecords(records: updated);
  }

  void _restart() {
    _waitTimer?.cancel();
    setState(() {
      _times.clear();
      _lastMs = null;
      _phase = 'idle';
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = StudyHubThemeScope.of(context).tokens;
    final lang = widget.lang;
    final avg = _times.isEmpty ? null : (_times.reduce((a, b) => a + b) / _times.length).round();

    final (padColor, title, sub) = switch (_phase) {
      'waiting' => (
          const Color(0xFFBE123C),
          tr(lang, 'reactionWaitTitle'),
          tr(lang, 'reactionWaitSub'),
        ),
      'go' => (
          const Color(0xFF059669),
          tr(lang, 'reactionGoTitle'),
          tr(lang, 'reactionGoSub'),
        ),
      'early' => (
          const Color(0xFFD97706),
          tr(lang, 'reactionEarlyTitle'),
          tr(lang, 'reactionEarlySub'),
        ),
      'result' => (
          tokens.bgElevated,
          '${_lastMs ?? 0} ms',
          tr(lang, 'reactionIdleTitle'),
        ),
      'done' => (
          tokens.accentSoft,
          '${tr(lang, 'reactionDoneTitle')} ${avg ?? 0} ms',
          tr(lang, 'gamePlayAgain'),
        ),
      _ => (
          tokens.bgInset,
          tr(lang, 'reactionIdleTitle'),
          tr(lang, 'reactionIdleSub'),
        ),
    };

    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr(lang, 'reactionSubtitle'),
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
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${tr(lang, 'reactionRound')}: ${_times.length}/5',
                style: GoogleFonts.jetBrainsMono(fontSize: 12, color: tokens.textSecondary),
              ),
              Text(
                '${tr(lang, 'reactionAverage')}: ${avg != null ? '${avg}ms' : '—'} · ${tr(lang, 'gameBest')}: ${_bestAvg != null ? '${_bestAvg}ms' : '—'}',
                style: GoogleFonts.jetBrainsMono(fontSize: 12, color: tokens.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _phase == 'done' ? _restart() : _onPadTap(),
            child: Container(
              height: 200,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: padColor,
                borderRadius: BorderRadius.circular(tokens.radiusCard),
                border: Border.all(color: tokens.borderSubtle),
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: (_phase == 'waiting' || _phase == 'go' || _phase == 'early')
                          ? Colors.white
                          : tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    sub,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: (_phase == 'waiting' || _phase == 'go' || _phase == 'early')
                          ? Colors.white.withValues(alpha: 0.85)
                          : tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/level_data.dart';
import '../providers/progress_provider.dart';
import '../widgets/isometric_board.dart';
import '../widgets/starry_background.dart';

class GameScreen extends ConsumerStatefulWidget {
  final int initialLevel;
  final RandomDifficulty? randomDifficulty;
  final bool isDaily;

  const GameScreen({
    super.key,
    this.initialLevel = 1,
    this.randomDifficulty,
    this.isDaily = false,
  });

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  late LevelData _level;
  late GridPos _playerPos;
  Set<GridPos> _collectedStars = {};
  Set<GridPos> _visitedTiles = {};
  GridPos? _pulseTile;
  int _pulseTick = 0;
  GridPos? _burstPos;
  int _burstTick = 0;
  bool _isGoalBurst = false;
  GridPos? _missedPos;
  GamePhase _phase = GamePhase.memorize;
  int _memorizeTotalMs = 7000;
  int _memorizeRemainingMs = 7000;
  int _playElapsedMs = 0;
  bool _hasMoved = false;
  bool _shakeBoard = false;
  bool _skippedEarly = false;
  bool _flashUsed = false;
  bool _isFlashing = false;
  bool _isPerfectRun = false;
  bool _isNewBest = false;
  int _winStreak = 0;
  int _stepCombo = 0;
  bool _hitStopActive = false;
  bool _showResultOverlay = false;
  double _screenFlashAlpha = 0.0;

  Timer? _tickTimer;
  Timer? _flashTimer;
  Timer? _hitStopTimer;
  Timer? _flashEffectTimer;
  Timer? _resultDelayTimer;
  Offset? _dragStart;
  bool _swipeConsumed = false;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.isDaily) {
      _loadDailyLevel();
    } else if (widget.randomDifficulty != null) {
      _loadRandomLevel();
    } else {
      _loadLevel(widget.initialLevel);
    }
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _flashTimer?.cancel();
    _hitStopTimer?.cancel();
    _flashEffectTimer?.cancel();
    _resultDelayTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  void _loadLevel(int levelNumber) {
    _applyLevel(LevelGenerator.generate(levelNumber));
  }

  void _loadDailyLevel() {
    _applyLevel(LevelGenerator.generateDaily(DateTime.now()));
  }

  void _loadRandomLevel() {
    _applyLevel(LevelGenerator.generateRandom(widget.randomDifficulty!));
  }

  void _retryCurrentLevel() {
    _applyLevel(_level);
  }

  void _applyLevel(LevelData level) {
    _tickTimer?.cancel();
    _flashTimer?.cancel();
    _hitStopTimer?.cancel();
    _flashEffectTimer?.cancel();
    _resultDelayTimer?.cancel();
    setState(() {
      _level = level;
      _playerPos = level.start;
      _collectedStars = {};
      _visitedTiles = {level.start};
      _pulseTile = null;
      _burstPos = null;
      _missedPos = null;
      _phase = GamePhase.memorize;
      _memorizeTotalMs = level.memorizeSeconds * 1000;
      _memorizeRemainingMs = _memorizeTotalMs;
      _playElapsedMs = 0;
      _hasMoved = false;
      _shakeBoard = false;
      _skippedEarly = false;
      _flashUsed = false;
      _isFlashing = false;
      _isPerfectRun = false;
      _isNewBest = false;
      _stepCombo = 0;
      _hitStopActive = false;
      _showResultOverlay = false;
      _screenFlashAlpha = 0.0;
    });
    _startTicker();
  }

  void _startTicker() {
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted) return;
      if (_phase == GamePhase.memorize) {
        setState(() {
          _memorizeRemainingMs -= 50;
          if (_memorizeRemainingMs <= 0) {
            _memorizeRemainingMs = 0;
            _phase = GamePhase.playing;
          }
        });
      } else if (_phase == GamePhase.playing && !_hitStopActive) {
        setState(() {
          _playElapsedMs += 50;
        });
      }
    });
  }

  void _haptic(Future<void> Function() fn) {
    if (ref.read(progressProvider).hapticsEnabled) {
      fn();
    }
  }

  void _skipMemorize() {
    if (_phase != GamePhase.memorize) return;
    _haptic(HapticFeedback.lightImpact);
    setState(() {
      _skippedEarly = _memorizeRemainingMs >= 2000;
      _memorizeRemainingMs = 0;
      _phase = GamePhase.playing;
    });
  }

  void _triggerFlash() {
    if (_phase != GamePhase.playing ||
        _flashUsed ||
        !ref.read(progressProvider).flashPeekEnabled) {
      return;
    }
    _haptic(HapticFeedback.lightImpact);
    _flashTimer?.cancel();
    setState(() {
      _flashUsed = true;
      _isFlashing = true;
    });
    _flashTimer = Timer(const Duration(milliseconds: 450), () {
      if (mounted) {
        setState(() {
          _isFlashing = false;
        });
      }
    });
  }

  void _triggerImpactFeedback(double flashAlpha) {
    _hitStopTimer?.cancel();
    _flashEffectTimer?.cancel();
    setState(() {
      _hitStopActive = true;
      _screenFlashAlpha = flashAlpha;
    });
    _hitStopTimer = Timer(const Duration(milliseconds: 55), () {
      if (mounted) {
        setState(() => _hitStopActive = false);
      }
    });
    _flashEffectTimer = Timer(const Duration(milliseconds: 80), () {
      if (mounted) {
        setState(() => _screenFlashAlpha = 0.0);
      }
    });
  }

  void _handleMove(MoveDirection direction) {
    if (_phase != GamePhase.playing) return;

    final nextPos = _playerPos.move(direction);
    if (!_level.contains(nextPos)) {
      _haptic(HapticFeedback.heavyImpact);
      _resultDelayTimer?.cancel();
      setState(() {
        _missedPos = nextPos;
        _phase = GamePhase.failed;
        _shakeBoard = true;
        _winStreak = 0;
        _stepCombo = 0;
        _showResultOverlay = false;
      });
      _resultDelayTimer = Timer(const Duration(milliseconds: 650), () {
        if (mounted && _phase == GamePhase.failed) {
          setState(() => _showResultOverlay = true);
        }
      });
      return;
    }

    final collectedStar =
        _level.starPositions.contains(nextPos) &&
        !_collectedStars.contains(nextPos);
    final wonLevel = nextPos == _level.goal;
    final nextCombo = _stepCombo + 1;

    if (wonLevel) {
      _haptic(HapticFeedback.vibrate);
      _triggerImpactFeedback(0.26);
    } else if (collectedStar) {
      _haptic(HapticFeedback.mediumImpact);
      _triggerImpactFeedback(0.16);
    } else if (nextCombo % 5 == 0) {
      _haptic(HapticFeedback.lightImpact);
    } else {
      _haptic(HapticFeedback.selectionClick);
    }

    final nextStarsCount =
        collectedStar ? _collectedStars.length + 1 : _collectedStars.length;
    final starsEarned = _level.starsForCompletion(nextStarsCount);
    final isPerfect =
        wonLevel &&
        starsEarned == 3 &&
        _playElapsedMs <= _level.parTimeMs &&
        !_flashUsed;
    final prevBest =
        ref.read(progressProvider).bestTimeForLevel(_level.levelNumber);
    final isNewBest =
        wonLevel &&
        widget.randomDifficulty == null &&
        !widget.isDaily &&
        (prevBest == null || _playElapsedMs < prevBest);

    setState(() {
      _hasMoved = true;
      _playerPos = nextPos;
      _stepCombo = nextCombo;
      _visitedTiles = {..._visitedTiles, nextPos};
      _pulseTile = nextPos;
      _pulseTick++;
      if (collectedStar) {
        _collectedStars = {..._collectedStars, nextPos};
      }
      if (collectedStar || wonLevel) {
        _burstPos = nextPos;
        _burstTick++;
        _isGoalBurst = wonLevel;
      }
      if (wonLevel) {
        _phase = GamePhase.won;
        _winStreak++;
        _isPerfectRun = isPerfect;
        _isNewBest = isNewBest;
        _showResultOverlay = false;
      }
    });
    if (wonLevel) {
      _resultDelayTimer?.cancel();
      _resultDelayTimer = Timer(const Duration(milliseconds: 300), () {
        if (mounted && _phase == GamePhase.won) {
          setState(() => _showResultOverlay = true);
        }
      });
      if (widget.isDaily) {
        ref.read(progressProvider.notifier).completeDaily(DateTime.now());
      } else if (widget.randomDifficulty == null) {
        ref.read(progressProvider.notifier).completeLevel(
              _level.levelNumber,
              starsEarned,
              elapsedMs: _playElapsedMs,
              isPerfect: isPerfect,
            );
      }
    }
  }

  int get _currentStarsEarned =>
      _level.starsForCompletion(_collectedStars.length);

  MoveDirection _directionFromOffset(Offset delta) {
    if (delta.dx >= 0 && delta.dy < 0) {
      return MoveDirection.upRight;
    } else if (delta.dx >= 0 && delta.dy >= 0) {
      return MoveDirection.downRight;
    } else if (delta.dx < 0 && delta.dy >= 0) {
      return MoveDirection.downLeft;
    } else {
      return MoveDirection.upLeft;
    }
  }

  void _onKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.keyW) {
      _handleMove(MoveDirection.upRight);
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      _handleMove(MoveDirection.downRight);
    } else if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.keyS) {
      _handleMove(MoveDirection.downLeft);
    } else if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.keyA) {
      _handleMove(MoveDirection.upLeft);
    } else if (key == LogicalKeyboardKey.space && _phase == GamePhase.memorize) {
      _skipMemorize();
    }
  }

  String _formatTimer(int ms) {
    final totalSeconds = ms ~/ 1000;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    final tenths = ((ms % 1000) ~/ 100).toString();
    return '$minutes:$seconds.$tenths';
  }

  String get _headerTitle {
    if (widget.isDaily) {
      return 'DAILY CHALLENGE';
    }
    final diff = widget.randomDifficulty;
    if (diff == null) {
      return 'LEVEL ${_level.levelNumber}';
    }
    return 'RANDOM • ${diff.name.toUpperCase()}';
  }

  double get _targetFogOpacity {
    switch (_phase) {
      case GamePhase.memorize:
        return 0.0;
      case GamePhase.playing:
        return _isFlashing ? 0.0 : 1.0;
      case GamePhase.won:
      case GamePhase.failed:
        return 0.0;
    }
  }

  List<String> get _winBadges {
    final badges = <String>[];
    if (widget.isDaily) badges.add('DAILY CLEAR');
    if (_isPerfectRun) badges.add('PERFECT');
    if (_skippedEarly) badges.add('SPEED BONUS');
    if (_isNewBest) badges.add('NEW BEST');
    return badges;
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final skin = progress.selectedSkin;
    final flashPeekEnabled = progress.flashPeekEnabled;
    final memorizeSecondsLeft = (_memorizeRemainingMs / 1000).ceil();
    final memorizeUrgent =
        _phase == GamePhase.memorize &&
        _memorizeRemainingMs <= 1000 &&
        _memorizeRemainingMs > 0;
    final memorizeProgress = _memorizeTotalMs > 0
        ? (_memorizeRemainingMs / _memorizeTotalMs).clamp(0.0, 1.0)
        : 0.0;

    return KeyboardListener(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _onKeyEvent,
        child: Scaffold(
          body: StarryBackground(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (details) {
                _dragStart = details.localPosition;
                _swipeConsumed = false;
              },
              onPanUpdate: (details) {
                if (_swipeConsumed || _dragStart == null) return;
                final delta = details.localPosition - _dragStart!;
                if (delta.distance >= 22) {
                  _swipeConsumed = true;
                  _handleMove(_directionFromOffset(delta));
                }
              },
              onPanEnd: (_) {
                _dragStart = null;
                _swipeConsumed = false;
              },
              child: SafeArea(
                child: Stack(
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: _targetFogOpacity),
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeInOut,
                      builder: (context, fogOpacity, _) {
                        return IsometricBoard(
                          level: _level,
                          playerPos: _playerPos,
                          fogOpacity: fogOpacity,
                          collectedStars: _collectedStars,
                          visitedTiles: _visitedTiles,
                          pulseTile: _pulseTile,
                          pulseTick: _pulseTick,
                          burstPos: _burstPos,
                          burstTick: _burstTick,
                          isGoalBurst: _isGoalBurst,
                          missedPos: _missedPos,
                          shake: _shakeBoard,
                          skin: skin,
                          stepCombo: _stepCombo,
                        );
                      },
                    ),
                    IgnorePointer(
                      child: AnimatedOpacity(
                        opacity: memorizeUrgent ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 280),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              radius: 0.95,
                              colors: [
                                Colors.transparent,
                                const Color(0xFF243B6B).withValues(alpha: 0.55),
                              ],
                            ),
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                    IgnorePointer(
                      child: AnimatedOpacity(
                        opacity: _screenFlashAlpha,
                        duration: const Duration(milliseconds: 180),
                        child: Container(
                          color: const Color(0xFFFFD86B),
                        ),
                      ),
                    ),
                    Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: IconButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  icon: const Icon(
                                    Icons.chevron_left,
                                    color: Colors.white,
                                    size: 30,
                                  ),
                                ),
                              ),
                              Text(
                                _headerTitle,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 3,
                                ),
                              ),
                              if (_winStreak >= 2)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFF8C5A)
                                          .withValues(alpha: 0.25),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: const Color(0xFFFF8C5A)
                                            .withValues(alpha: 0.7),
                                      ),
                                    ),
                                    child: Text(
                                      '🔥 $_winStreak',
                                      style: const TextStyle(
                                        color: Color(0xFFFFD88D),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (_phase == GamePhase.memorize) ...[
                          Text(
                            'MEMORIZE',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 3.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          AnimatedScale(
                            scale: memorizeUrgent ? 1.15 : 1.0,
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutBack,
                            child: Text(
                              '$memorizeSecondsLeft',
                              style: TextStyle(
                                color: memorizeUrgent
                                    ? const Color(0xFFFFD86B)
                                    : Colors.white,
                                fontSize: 54,
                                fontWeight: FontWeight.w800,
                                height: 1.05,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: 180,
                            height: 4,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                value: memorizeProgress,
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.22),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ] else ...[
                          Text(
                            'TIMER',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 3.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatTimer(_playElapsedMs),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 48,
                              fontWeight: FontWeight.w800,
                              height: 1.05,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 16),
                          AnimatedOpacity(
                            opacity:
                                _phase == GamePhase.playing && !_hasMoved
                                    ? 1.0
                                    : 0.0,
                            duration: const Duration(milliseconds: 250),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: const Text(
                                'Swipe to move',
                                style: TextStyle(
                                  color: Color(0xFF341846),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (_phase == GamePhase.memorize)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 44),
                            child: OutlinedButton(
                              onPressed: _skipMemorize,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.45),
                                  width: 1.5,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 32,
                                  vertical: 14,
                                ),
                                shape: const StadiumBorder(),
                              ),
                              child: const Text(
                                "LET'S GO",
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 2.5,
                                ),
                              ),
                            ),
                          )
                        else if (_phase == GamePhase.playing && flashPeekEnabled)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 36),
                            child: OutlinedButton.icon(
                              onPressed: _flashUsed ? null : _triggerFlash,
                              icon: Icon(
                                Icons.bolt_rounded,
                                size: 18,
                                color: _flashUsed
                                    ? Colors.white.withValues(alpha: 0.3)
                                    : const Color(0xFFFFD86B),
                              ),
                              label: Text(
                                _flashUsed ? 'FLASH USED' : 'FLASH PEEK',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 2,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _flashUsed
                                    ? Colors.white.withValues(alpha: 0.35)
                                    : const Color(0xFFFFD86B),
                                side: BorderSide(
                                  color: _flashUsed
                                      ? Colors.white.withValues(alpha: 0.14)
                                      : const Color(0xFFFFD86B)
                                          .withValues(alpha: 0.5),
                                  width: 1.5,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                  vertical: 12,
                                ),
                                shape: const StadiumBorder(),
                              ),
                            ),
                          )
                        else
                          const SizedBox(height: 92),
                      ],
                    ),
                    if ((_phase == GamePhase.won || _phase == GamePhase.failed) &&
                        _showResultOverlay)
                      _ResultOverlay(
                        won: _phase == GamePhase.won,
                        starsEarned: _currentStarsEarned,
                        elapsedFormatted: _formatTimer(_playElapsedMs),
                        badges: _winBadges,
                        nextLabel: widget.isDaily
                            ? 'DONE'
                            : widget.randomDifficulty != null
                                ? 'PLAY AGAIN'
                                : 'NEXT LEVEL',
                        onAction: () {
                          if (_phase == GamePhase.won) {
                            if (widget.isDaily) {
                              Navigator.of(context).pop();
                            } else if (widget.randomDifficulty != null) {
                              _loadRandomLevel();
                            } else {
                              _loadLevel(_level.levelNumber + 1);
                            }
                          } else {
                            _retryCurrentLevel();
                          }
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
    );
  }
}

class _ResultOverlay extends StatelessWidget {
  final bool won;
  final int starsEarned;
  final String elapsedFormatted;
  final List<String> badges;
  final String nextLabel;
  final VoidCallback onAction;

  const _ResultOverlay({
    required this.won,
    required this.starsEarned,
    required this.elapsedFormatted,
    required this.badges,
    required this.nextLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1A0B24).withValues(alpha: 0.55),
      alignment: Alignment.bottomCenter,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        decoration: BoxDecoration(
          color: const Color(0xFF3B1A4E).withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.16),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (won) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  final filled = i < starsEarned;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      filled
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 36,
                      color: filled
                          ? const Color(0xFFFFD86B)
                          : Colors.white.withValues(alpha: 0.25),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              won ? 'LEVEL CLEAR' : 'OFF THE PATH',
              style: TextStyle(
                color: won ? const Color(0xFFFFD88D) : const Color(0xFFFF8C8C),
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: 3,
              ),
            ),
            if (won && badges.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: badges
                    .map(
                      (b) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD86B).withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFFFD86B)
                                .withValues(alpha: 0.55),
                          ),
                        ),
                        child: Text(
                          b,
                          style: const TextStyle(
                            color: Color(0xFFFFD86B),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              won
                  ? 'Completed in $elapsedFormatted'
                  : 'You stepped into the fog',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: won
                      ? const Color(0xFFFF8C5A)
                      : Colors.white.withValues(alpha: 0.16),
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  elevation: 0,
                ),
                child: Text(
                  won ? nextLabel : 'RETRY',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.5,
                  ),
                ),
              ),
            ),
            if (won) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: () {
                    launchUrl(
                      Uri.parse('https://ko-fi.com/sidhant947'),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  icon: const Icon(
                    Icons.coffee_rounded,
                    size: 18,
                    color: Color(0xFFFFD86B),
                  ),
                  label: const Text(
                    'BUY ME A COFFEE',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFFD86B),
                    side: BorderSide(
                      color: const Color(0xFFFFD86B).withValues(alpha: 0.45),
                      width: 1.5,
                    ),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

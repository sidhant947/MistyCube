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

  const GameScreen({
    super.key,
    this.initialLevel = 1,
    this.randomDifficulty,
  });

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  late LevelData _level;
  late GridPos _playerPos;
  Set<GridPos> _collectedStars = {};
  GridPos? _missedPos;
  GamePhase _phase = GamePhase.memorize;
  int _memorizeTotalMs = 7000;
  int _memorizeRemainingMs = 7000;
  int _playElapsedMs = 0;
  bool _hasMoved = false;
  bool _shakeBoard = false;

  Timer? _tickTimer;
  Offset? _dragStart;
  bool _swipeConsumed = false;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.randomDifficulty != null) {
      _loadRandomLevel();
    } else {
      _loadLevel(widget.initialLevel);
    }
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  void _loadLevel(int levelNumber) {
    _applyLevel(LevelGenerator.generate(levelNumber));
  }

  void _loadRandomLevel() {
    _applyLevel(LevelGenerator.generateRandom(widget.randomDifficulty!));
  }

  void _retryCurrentLevel() {
    _applyLevel(_level);
  }

  void _applyLevel(LevelData level) {
    _tickTimer?.cancel();
    setState(() {
      _level = level;
      _playerPos = level.start;
      _collectedStars = {};
      _missedPos = null;
      _phase = GamePhase.memorize;
      _memorizeTotalMs = level.memorizeSeconds * 1000;
      _memorizeRemainingMs = _memorizeTotalMs;
      _playElapsedMs = 0;
      _hasMoved = false;
      _shakeBoard = false;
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
      } else if (_phase == GamePhase.playing) {
        setState(() {
          _playElapsedMs += 50;
        });
      }
    });
  }

  void _skipMemorize() {
    if (_phase != GamePhase.memorize) return;
    setState(() {
      _memorizeRemainingMs = 0;
      _phase = GamePhase.playing;
    });
  }

  void _handleMove(MoveDirection direction) {
    if (_phase != GamePhase.playing) return;

    final nextPos = _playerPos.move(direction);
    if (!_level.contains(nextPos)) {
      setState(() {
        _missedPos = nextPos;
        _phase = GamePhase.failed;
        _shakeBoard = true;
      });
      return;
    }

    final collectedStar = _level.starPositions.contains(nextPos);
    final wonLevel = nextPos == _level.goal;

    setState(() {
      _hasMoved = true;
      _playerPos = nextPos;
      if (collectedStar) {
        _collectedStars = {..._collectedStars, nextPos};
      }
      if (wonLevel) {
        _phase = GamePhase.won;
      }
    });
    if (wonLevel && widget.randomDifficulty == null) {
      ref
          .read(progressProvider.notifier)
          .completeLevel(_level.levelNumber, _currentStarsEarned);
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
        return 1.0;
      case GamePhase.won:
      case GamePhase.failed:
        return 0.22;
    }
  }

  @override
  Widget build(BuildContext context) {
    final memorizeSecondsLeft = (_memorizeRemainingMs / 1000).ceil();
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
                          missedPos: _missedPos,
                          shake: _shakeBoard,
                        );
                      },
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
                          Text(
                            '$memorizeSecondsLeft',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 54,
                              fontWeight: FontWeight.w800,
                              height: 1.05,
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
                        else
                          const SizedBox(height: 92),
                      ],
                    ),
                    if (_phase == GamePhase.won || _phase == GamePhase.failed)
                      _ResultOverlay(
                        won: _phase == GamePhase.won,
                        starsEarned: _currentStarsEarned,
                        elapsedFormatted: _formatTimer(_playElapsedMs),
                        nextLabel: widget.randomDifficulty != null
                            ? 'PLAY AGAIN'
                            : 'NEXT LEVEL',
                        onAction: () {
                          if (_phase == GamePhase.won) {
                            if (widget.randomDifficulty != null) {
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
  final String nextLabel;
  final VoidCallback onAction;

  const _ResultOverlay({
    required this.won,
    required this.starsEarned,
    required this.elapsedFormatted,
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

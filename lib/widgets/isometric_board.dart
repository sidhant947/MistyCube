import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/level_data.dart';

class IsometricBoard extends StatefulWidget {
  final LevelData level;
  final GridPos playerPos;
  final double fogOpacity;
  final Set<GridPos> collectedStars;
  final Set<GridPos> visitedTiles;
  final GridPos? pulseTile;
  final int pulseTick;
  final GridPos? burstPos;
  final int burstTick;
  final bool isGoalBurst;
  final GridPos? missedPos;
  final bool shake;
  final CubeSkin skin;
  final int stepCombo;

  const IsometricBoard({
    super.key,
    required this.level,
    required this.playerPos,
    required this.fogOpacity,
    this.collectedStars = const {},
    this.visitedTiles = const {},
    this.pulseTile,
    this.pulseTick = 0,
    this.burstPos,
    this.burstTick = 0,
    this.isGoalBurst = false,
    this.missedPos,
    this.shake = false,
    this.skin = CubeSkin.defaultSkin,
    this.stepCombo = 0,
  });

  @override
  State<IsometricBoard> createState() => _IsometricBoardState();
}

class _IsometricBoardState extends State<IsometricBoard>
    with TickerProviderStateMixin {
  late final AnimationController _ambientController;
  late final AnimationController _moveController;
  late final AnimationController _shakeController;
  late final AnimationController _pulseController;
  late final AnimationController _burstController;
  late Offset _fromPos;
  late Offset _toPos;

  @override
  void initState() {
    super.initState();
    _fromPos = Offset(widget.playerPos.x.toDouble(), widget.playerPos.y.toDouble());
    _toPos = _fromPos;

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _moveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: 1.0,
    );

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );

    _burstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
  }

  @override
  void didUpdateWidget(covariant IsometricBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playerPos != widget.playerPos ||
        oldWidget.level.levelNumber != widget.level.levelNumber) {
      if (oldWidget.level.levelNumber != widget.level.levelNumber) {
        _fromPos = Offset(
          widget.playerPos.x.toDouble(),
          widget.playerPos.y.toDouble(),
        );
        _toPos = _fromPos;
        _moveController.value = 1.0;
      } else {
        _fromPos = _currentAnimatedPos();
        _toPos = Offset(
          widget.playerPos.x.toDouble(),
          widget.playerPos.y.toDouble(),
        );
        _moveController.forward(from: 0.0);
      }
    }
    if (widget.shake && !oldWidget.shake) {
      _shakeController.forward(from: 0.0);
    }
    if (widget.pulseTick != oldWidget.pulseTick && widget.pulseTick > 0) {
      _pulseController.forward(from: 0.0);
    }
    if (widget.burstTick != oldWidget.burstTick && widget.burstTick > 0) {
      _burstController.forward(from: 0.0);
    }
  }

  Offset _currentAnimatedPos() {
    final t = Curves.easeOutCubic.transform(_moveController.value);
    return Offset(
      _fromPos.dx + (_toPos.dx - _fromPos.dx) * t,
      _fromPos.dy + (_toPos.dy - _fromPos.dy) * t,
    );
  }

  @override
  void dispose() {
    _ambientController.dispose();
    _moveController.dispose();
    _shakeController.dispose();
    _pulseController.dispose();
    _burstController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _ambientController,
        _moveController,
        _shakeController,
        _pulseController,
        _burstController,
      ]),
      builder: (context, _) {
        final shakeDx = _shakeController.isAnimating
            ? sin(_shakeController.value * pi * 6) *
                10 *
                (1 - _shakeController.value)
            : 0.0;
        final hopY = _moveController.isAnimating
            ? sin(_moveController.value * pi) * 15.0
            : 0.0;

        var scaleX = 1.0;
        var scaleY = 1.0;
        if (_moveController.isAnimating) {
          final mv = _moveController.value;
          if (mv < 0.68) {
            final stretch = sin((mv / 0.68) * pi) * 0.12;
            scaleX = 1.0 - stretch * 0.55;
            scaleY = 1.0 + stretch;
          } else {
            final squash = sin(((mv - 0.68) / 0.32) * pi) * 0.18;
            scaleX = 1.0 + squash;
            scaleY = 1.0 - squash;
          }
        }

        return Transform.translate(
          offset: Offset(shakeDx, 0),
          child: CustomPaint(
            size: Size.infinite,
            painter: _IsometricBoardPainter(
              level: widget.level,
              playerGridPos: _currentAnimatedPos(),
              playerHopY: hopY,
              playerScaleX: scaleX,
              playerScaleY: scaleY,
              fogOpacity: widget.fogOpacity,
              collectedStars: widget.collectedStars,
              visitedTiles: widget.visitedTiles,
              pulseTile: widget.pulseTile,
              pulseProgress:
                  _pulseController.isAnimating ? _pulseController.value : 0.0,
              burstPos: widget.burstPos,
              burstProgress:
                  _burstController.isAnimating ? _burstController.value : 0.0,
              isGoalBurst: widget.isGoalBurst,
              missedPos: widget.missedPos,
              ambientPhase: _ambientController.value,
              skin: widget.skin,
              stepCombo: widget.stepCombo,
            ),
          ),
        );
      },
    );
  }
}

class _IsometricBoardPainter extends CustomPainter {
  final LevelData level;
  final Offset playerGridPos;
  final double playerHopY;
  final double playerScaleX;
  final double playerScaleY;
  final double fogOpacity;
  final Set<GridPos> collectedStars;
  final Set<GridPos> visitedTiles;
  final GridPos? pulseTile;
  final double pulseProgress;
  final GridPos? burstPos;
  final double burstProgress;
  final bool isGoalBurst;
  final GridPos? missedPos;
  final double ambientPhase;
  final CubeSkin skin;
  final int stepCombo;

  const _IsometricBoardPainter({
    required this.level,
    required this.playerGridPos,
    required this.playerHopY,
    required this.playerScaleX,
    required this.playerScaleY,
    required this.fogOpacity,
    required this.collectedStars,
    required this.visitedTiles,
    required this.pulseTile,
    required this.pulseProgress,
    required this.burstPos,
    required this.burstProgress,
    required this.isGoalBurst,
    required this.missedPos,
    required this.ambientPhase,
    required this.skin,
    required this.stepCombo,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final allTiles = level.allTiles;
    if (allTiles.isEmpty) return;

    var minU = double.infinity;
    var maxU = -double.infinity;
    var minV = double.infinity;
    var maxV = -double.infinity;

    for (final pos in allTiles) {
      final u = (pos.x - pos.y).toDouble();
      final v = (pos.x + pos.y).toDouble();
      if (u < minU) minU = u;
      if (u > maxU) maxU = u;
      if (v < minV) minV = v;
      if (v > maxV) maxV = v;
    }

    final spanU = (maxU - minU) + 2.6;
    final spanV = (maxV - minV) + 3.2;

    final maxTileWByWidth = (size.width * 0.88) / (spanU * 0.5);
    final maxTileWByHeight = (size.height * 0.65) / (spanV * 0.28);
    final tileW = min(maxTileWByWidth, maxTileWByHeight).clamp(26.0, 92.0);
    final tileH = tileW * 0.56;
    final depth = tileW * 0.34;

    final centerU = (minU + maxU) / 2.0;
    final centerV = (minV + maxV) / 2.0;
    final boardCenter = Offset(size.width / 2, size.height * 0.53);

    Offset toScreen(double gx, double gy) {
      final u = gx - gy - centerU;
      final v = gx + gy - centerV;
      return Offset(
        boardCenter.dx + u * (tileW * 0.52),
        boardCenter.dy + v * (tileH * 0.52),
      );
    }

    final sortedTiles = List<GridPos>.from(allTiles)
      ..sort((a, b) => (a.x + a.y).compareTo(b.x + b.y));

    for (final pos in sortedTiles) {
      final center = toScreen(pos.x.toDouble(), pos.y.toDouble());
      final isGoal = pos == level.goal;
      final isStart = pos == level.start;
      final isSide = level.sideTiles.contains(pos);

      if (isGoal) {
        _drawIsoPrism(
          canvas: canvas,
          topCenter: center,
          tileW: tileW,
          tileH: tileH,
          depth: depth,
          topColor: const Color(0xFFF6C66D),
          leftColor: const Color(0xFFD69F42),
          rightColor: const Color(0xFFB8822D),
        );
      } else if (isSide) {
        _drawIsoPrism(
          canvas: canvas,
          topCenter: center,
          tileW: tileW,
          tileH: tileH,
          depth: depth,
          topColor: const Color(0xFF6B4CA0),
          leftColor: const Color(0xFF503582),
          rightColor: const Color(0xFF3E266B),
        );
      } else {
        _drawIsoPrism(
          canvas: canvas,
          topCenter: center,
          tileW: tileW,
          tileH: tileH,
          depth: depth,
          topColor: const Color(0xFF7B54AC),
          leftColor: const Color(0xFF5D3A8D),
          rightColor: const Color(0xFF492B74),
        );
        if (isStart) {
          _drawStartRecess(canvas, center, tileW, tileH);
        }
      }

      if (level.starPositions.contains(pos) && !collectedStars.contains(pos)) {
        final bob = sin(ambientPhase * 2 * pi) * (tileW * 0.04);
        _drawCollectibleStar(
          canvas,
          center.translate(0, -tileH * 0.25 + bob),
          tileW * 0.2,
        );
      }
    }

    if (missedPos != null) {
      for (final pos in level.path) {
        final pathCenter = toScreen(pos.x.toDouble(), pos.y.toDouble());
        _drawDiamondOutline(
          canvas,
          pathCenter,
          tileW * 0.78,
          tileH * 0.78,
          const Color(0xFF93C5FD).withValues(alpha: 0.55),
          strokeWidth: 1.8,
        );
      }
      final missCenter = toScreen(
        missedPos!.x.toDouble(),
        missedPos!.y.toDouble(),
      );
      final pulse = 0.65 + 0.30 * sin(ambientPhase * 4 * pi);
      _drawIsoPrism(
        canvas: canvas,
        topCenter: missCenter,
        tileW: tileW * 0.9,
        tileH: tileH * 0.9,
        depth: depth * 0.5,
        topColor: const Color(0xFFE05263).withValues(alpha: pulse),
        leftColor: const Color(0xFFB53647).withValues(alpha: pulse),
        rightColor: const Color(0xFF8C2332).withValues(alpha: pulse),
      );
    }

    if (fogOpacity > 0.01) {
      _drawFogOverlay(canvas, size, boardCenter, fogOpacity);
    }

    final trailAlpha = (0.20 + min(stepCombo, 10) * 0.025).clamp(0.20, 0.45);
    for (final pos in visitedTiles) {
      if (pos == level.goal) continue;
      final center = toScreen(pos.x.toDouble(), pos.y.toDouble());
      _drawDiamondHighlight(
        canvas,
        center,
        tileW * 0.65,
        tileH * 0.65,
        skin.topColor.withValues(alpha: trailAlpha),
      );
    }

    if (pulseTile != null && pulseProgress > 0.0) {
      final pulseCenter = toScreen(
        pulseTile!.x.toDouble(),
        pulseTile!.y.toDouble(),
      );
      final comboBoost = min(stepCombo, 8) * 0.03;
      final scale = 0.7 + pulseProgress * (0.55 + comboBoost);
      final alpha = (1.0 - pulseProgress) * (0.65 + min(stepCombo, 6) * 0.04);
      _drawDiamondOutline(
        canvas,
        pulseCenter,
        tileW * scale,
        tileH * scale,
        Colors.white.withValues(alpha: alpha.clamp(0.0, 0.9)),
        strokeWidth: 2.2,
      );
      if (stepCombo >= 3) {
        final innerScale = 0.55 + pulseProgress * 0.4;
        _drawDiamondOutline(
          canvas,
          pulseCenter,
          tileW * innerScale,
          tileH * innerScale,
          skin.topColor.withValues(alpha: (1.0 - pulseProgress) * 0.75),
          strokeWidth: 1.6,
        );
      }
    }

    final goalCenter = toScreen(level.goal.x.toDouble(), level.goal.y.toDouble());
    if (fogOpacity > 0.05) {
      _drawGoalTopDiamond(canvas, goalCenter, tileW, tileH, fogOpacity);
    }
    _drawGoalBeamAndSparkles(
      canvas,
      goalCenter,
      tileW,
      tileH,
      ambientPhase,
    );

    if (fogOpacity > 0.05) {
      _drawAmbientFogSparkles(canvas, boardCenter, tileW, fogOpacity, ambientPhase);
    }

    final playerScreen = toScreen(playerGridPos.dx, playerGridPos.dy);
    _drawPlayerCube(
      canvas: canvas,
      groundCenter: playerScreen,
      hopOffset: playerHopY,
      tileW: tileW,
      tileH: tileH,
      scaleX: playerScaleX,
      scaleY: playerScaleY,
    );

    if (burstPos != null && burstProgress > 0.0 && burstProgress < 1.0) {
      final burstCenter = toScreen(
        burstPos!.x.toDouble(),
        burstPos!.y.toDouble(),
      ).translate(0, -tileH * 0.35);
      _drawBurstParticles(
        canvas,
        burstCenter,
        tileW,
        burstProgress,
        isGoalBurst ? const Color(0xFFFFE09A) : const Color(0xFFFFDE7A),
        isGoalBurst ? 12 : 9,
      );
    }
  }

  void _drawIsoPrism({
    required Canvas canvas,
    required Offset topCenter,
    required double tileW,
    required double tileH,
    required double depth,
    required Color topColor,
    required Color leftColor,
    required Color rightColor,
  }) {
    final hw = tileW / 2;
    final hh = tileH / 2;

    final top = Offset(topCenter.dx, topCenter.dy - hh);
    final right = Offset(topCenter.dx + hw, topCenter.dy);
    final bottom = Offset(topCenter.dx, topCenter.dy + hh);
    final left = Offset(topCenter.dx - hw, topCenter.dy);

    final bottomD = Offset(bottom.dx, bottom.dy + depth);
    final leftD = Offset(left.dx, left.dy + depth);
    final rightD = Offset(right.dx, right.dy + depth);

    final topPath = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(left.dx, left.dy)
      ..close();

    final leftPath = Path()
      ..moveTo(left.dx, left.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(bottomD.dx, bottomD.dy)
      ..lineTo(leftD.dx, leftD.dy)
      ..close();

    final rightPath = Path()
      ..moveTo(bottom.dx, bottom.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(rightD.dx, rightD.dy)
      ..lineTo(bottomD.dx, bottomD.dy)
      ..close();

    canvas.drawPath(leftPath, Paint()..color = leftColor);
    canvas.drawPath(rightPath, Paint()..color = rightColor);
    canvas.drawPath(topPath, Paint()..color = topColor);
  }

  void _drawStartRecess(
    Canvas canvas,
    Offset topCenter,
    double tileW,
    double tileH,
  ) {
    final hw = tileW * 0.36;
    final hh = tileH * 0.36;
    final path = Path()
      ..moveTo(topCenter.dx, topCenter.dy - hh)
      ..lineTo(topCenter.dx + hw, topCenter.dy)
      ..lineTo(topCenter.dx, topCenter.dy + hh)
      ..lineTo(topCenter.dx - hw, topCenter.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF472870).withValues(alpha: 0.65)
        ..style = PaintingStyle.fill,
    );
  }

  void _drawGoalTopDiamond(
    Canvas canvas,
    Offset topCenter,
    double tileW,
    double tileH,
    double opacity,
  ) {
    final hw = tileW / 2;
    final hh = tileH / 2;
    final path = Path()
      ..moveTo(topCenter.dx, topCenter.dy - hh)
      ..lineTo(topCenter.dx + hw, topCenter.dy)
      ..lineTo(topCenter.dx, topCenter.dy + hh)
      ..lineTo(topCenter.dx - hw, topCenter.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFF6C66D).withValues(alpha: 0.92 * opacity),
    );
  }

  void _drawGoalBeamAndSparkles(
    Canvas canvas,
    Offset goalCenter,
    double tileW,
    double tileH,
    double phase,
  ) {
    final beamWidth = tileW * 0.62;
    final beamHeight = tileW * 1.65;
    final beamRect = Rect.fromLTWH(
      goalCenter.dx - beamWidth / 2,
      goalCenter.dy - beamHeight,
      beamWidth,
      beamHeight,
    );

    final beamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          const Color(0xFFFFE09A).withValues(alpha: 0.65),
          const Color(0xFFFFE09A).withValues(alpha: 0.18),
          const Color(0xFFFFE09A).withValues(alpha: 0.0),
        ],
      ).createShader(beamRect);

    canvas.drawRect(beamRect, beamPaint);

    for (var i = 0; i < 6; i++) {
      final t = (phase + i * 0.17) % 1.0;
      final sx = goalCenter.dx + sin(i * 2.1 + phase * 2 * pi) * (tileW * 0.18);
      final sy = goalCenter.dy - tileH * 0.15 - t * (beamHeight * 0.72);
      final scale = (1.0 - t) * (tileW * 0.075);
      _drawFourPointStar(
        canvas,
        Offset(sx, sy),
        scale,
        const Color(0xFFFFF1C1).withValues(alpha: (1.0 - t) * 0.9),
      );
    }
  }

  void _drawFogOverlay(
    Canvas canvas,
    Size size,
    Offset boardCenter,
    double opacity,
  ) {
    final fogRect = Rect.fromCenter(
      center: boardCenter.translate(0, 12),
      width: size.width * 1.15,
      height: size.height * 0.56,
    );

    final fogPaint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 42)
      ..color = const Color(0xFF243B6B).withValues(alpha: 0.92 * opacity);

    canvas.drawOval(fogRect, fogPaint);

    final innerMist = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 32)
      ..color = const Color(0xFF314D86).withValues(alpha: 0.72 * opacity);

    canvas.drawOval(
      fogRect.deflate(24).translate(-18, -14),
      innerMist,
    );
    canvas.drawOval(
      fogRect.deflate(28).translate(22, 16),
      innerMist,
    );
  }

  void _drawAmbientFogSparkles(
    Canvas canvas,
    Offset boardCenter,
    double tileW,
    double opacity,
    double phase,
  ) {
    final offsets = [
      Offset(-tileW * 1.6, -tileW * 0.55),
      Offset(-tileW * 0.4, tileW * 0.35),
      Offset(tileW * 0.55, tileW * 0.25),
      Offset(-tileW * 1.2, tileW * 0.1),
    ];

    for (var i = 0; i < offsets.length; i++) {
      final pulse = 0.45 + 0.55 * sin(phase * 2 * pi + i * 1.4);
      _drawFourPointStar(
        canvas,
        boardCenter + offsets[i],
        tileW * 0.08 * pulse,
        const Color(0xFFFDE39C).withValues(alpha: 0.75 * opacity * pulse),
      );
    }
  }

  void _drawPlayerCube({
    required Canvas canvas,
    required Offset groundCenter,
    required double hopOffset,
    required double tileW,
    required double tileH,
    required double scaleX,
    required double scaleY,
  }) {
    final cubeW = tileW * 0.90 * scaleX;
    final cubeH = tileH * 0.90 * scaleX;
    final cubeDepth = tileW * 0.55 * scaleY;
    final elevatedCenter = groundCenter.translate(0, -hopOffset - cubeDepth);
    final shadowScale = (1.0 - (hopOffset / 45.0)).clamp(0.65, 1.0);
    final shadowAlpha = (0.38 - (hopOffset / 60.0)).clamp(0.16, 0.38);

    canvas.drawOval(
      Rect.fromCenter(
        center: groundCenter.translate(0, tileH * 0.05),
        width: cubeW * 0.78 * shadowScale,
        height: cubeH * 0.78 * shadowScale,
      ),
      Paint()
        ..color = const Color(0xFF0A0F1F).withValues(alpha: shadowAlpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    _drawIsoPrism(
      canvas: canvas,
      topCenter: elevatedCenter,
      tileW: cubeW,
      tileH: cubeH,
      depth: cubeDepth,
      topColor: skin.topColor,
      leftColor: skin.leftColor,
      rightColor: skin.rightColor,
    );
  }

  void _drawDiamondHighlight(
    Canvas canvas,
    Offset center,
    double w,
    double h,
    Color color,
  ) {
    final hw = w / 2;
    final hh = h / 2;
    final path = Path()
      ..moveTo(center.dx, center.dy - hh)
      ..lineTo(center.dx + hw, center.dy)
      ..lineTo(center.dx, center.dy + hh)
      ..lineTo(center.dx - hw, center.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawDiamondOutline(
    Canvas canvas,
    Offset center,
    double w,
    double h,
    Color color, {
    double strokeWidth = 2.0,
  }) {
    final hw = w / 2;
    final hh = h / 2;
    final path = Path()
      ..moveTo(center.dx, center.dy - hh)
      ..lineTo(center.dx + hw, center.dy)
      ..lineTo(center.dx, center.dy + hh)
      ..lineTo(center.dx - hw, center.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
  }

  void _drawBurstParticles(
    Canvas canvas,
    Offset center,
    double tileW,
    double progress,
    Color color,
    int count,
  ) {
    final eased = Curves.easeOutCubic.transform(progress);
    final alpha = (1.0 - progress).clamp(0.0, 1.0);
    final radius = tileW * (0.25 + eased * 0.95);
    final starSize = tileW * 0.14 * (1.0 - eased * 0.65);

    for (var i = 0; i < count; i++) {
      final angle = (i * 2 * pi / count) + (progress * 0.6);
      final pt = Offset(
        center.dx + cos(angle) * radius,
        center.dy + sin(angle) * radius * 0.65 - eased * tileW * 0.25,
      );
      _drawFourPointStar(
        canvas,
        pt,
        starSize,
        color.withValues(alpha: alpha),
      );
    }
  }

  void _drawCollectibleStar(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(
      center,
      radius * 1.15,
      Paint()
        ..color = const Color(0xFFFFD86B).withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    final path = Path();
    const points = 5;
    final innerRadius = radius * 0.45;
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : innerRadius;
      final angle = -pi / 2 + (i * pi / points);
      final pt = Offset(center.dx + cos(angle) * r, center.dy + sin(angle) * r);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFDE7A));
  }

  void _drawFourPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
  ) {
    if (radius <= 0.4) return;
    final inner = radius * 0.28;
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + inner, center.dy - inner)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx + inner, center.dy + inner)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - inner, center.dy + inner)
      ..lineTo(center.dx - radius, center.dy)
      ..lineTo(center.dx - inner, center.dy - inner)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _IsometricBoardPainter oldDelegate) {
    return oldDelegate.level != level ||
        oldDelegate.playerGridPos != playerGridPos ||
        oldDelegate.playerHopY != playerHopY ||
        oldDelegate.playerScaleX != playerScaleX ||
        oldDelegate.playerScaleY != playerScaleY ||
        oldDelegate.fogOpacity != fogOpacity ||
        oldDelegate.collectedStars.length != collectedStars.length ||
        oldDelegate.visitedTiles.length != visitedTiles.length ||
        oldDelegate.pulseTile != pulseTile ||
        oldDelegate.pulseProgress != pulseProgress ||
        oldDelegate.burstPos != burstPos ||
        oldDelegate.burstProgress != burstProgress ||
        oldDelegate.missedPos != missedPos ||
        oldDelegate.ambientPhase != ambientPhase ||
        oldDelegate.skin.id != skin.id;
  }
}

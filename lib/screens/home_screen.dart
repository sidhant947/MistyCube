import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/level_data.dart';
import '../providers/progress_provider.dart';
import '../widgets/starry_background.dart';
import 'game_screen.dart';
import 'levels_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rotateController;

  @override
  void initState() {
    super.initState();
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _rotateController.dispose();
    super.dispose();
  }

  void _startGame(int level) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameScreen(initialLevel: level),
      ),
    );
  }

  void _openLevels() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const LevelsScreen(),
      ),
    );
  }

  void _startRandom(RandomDifficulty difficulty) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameScreen(randomDifficulty: difficulty),
      ),
    );
  }

  void _startDaily() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const GameScreen(isDaily: true),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const SettingsScreen(),
      ),
    );
  }

  Future<void> _showRandomDialog() async {
    final selected = await showDialog<RandomDifficulty>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: const Color(0xFF131F3D),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.14),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'RANDOM MODE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 20),
                _DifficultyOption(
                  label: 'EASY',
                  accentColor: const Color(0xFF6EE7B7),
                  onTap: () =>
                      Navigator.of(dialogContext).pop(RandomDifficulty.easy),
                ),
                const SizedBox(height: 10),
                _DifficultyOption(
                  label: 'MEDIUM',
                  accentColor: const Color(0xFFFFD86B),
                  onTap: () =>
                      Navigator.of(dialogContext).pop(RandomDifficulty.medium),
                ),
                const SizedBox(height: 10),
                _DifficultyOption(
                  label: 'HARD',
                  accentColor: const Color(0xFFFF758F),
                  onTap: () =>
                      Navigator.of(dialogContext).pop(RandomDifficulty.hard),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selected != null && mounted) {
      _startRandom(selected);
    }
  }

  Future<void> _openUrl(String url) async {
    await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final highestUnlocked = progress.highestUnlockedLevel;
    final dailyDone = progress.isDailyCompletedToday(DateTime.now());
    final dailyColor =
        dailyDone ? const Color(0xFF6EE7B7) : const Color(0xFFFFD86B);

    return Scaffold(
      body: StarryBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 8),
                Row(
                  children: [
                    _CircleIconButton(
                      icon: Icons.star_rounded,
                      color: const Color(0xFFFFD86B),
                      onTap: () =>
                          _openUrl('https://github.com/sidhant947/MistyCube'),
                    ),
                    const Spacer(),
                    _CircleIconButton(
                      icon: Icons.favorite_rounded,
                      color: const Color(0xFFFF758F),
                      onTap: () => _openUrl('https://ko-fi.com/sidhant947'),
                    ),
                  ],
                ),
                const Spacer(flex: 3),
                AnimatedBuilder(
                  animation: _rotateController,
                  builder: (context, _) {
                    return Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: progress.selectedSkin.topColor
                                .withValues(alpha: 0.22),
                            blurRadius: 46,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: CustomPaint(
                        painter: _RotatingCubePainter(
                          skin: progress.selectedSkin,
                          angle: _rotateController.value * 2 * 3.141592653589793,
                        ),
                      ),
                    );
                  },
                ),
                const Spacer(flex: 3),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF9666), Color(0xFFFF724C)],
                            ),
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF7E54)
                                    .withValues(alpha: 0.35),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: () => _startGame(highestUnlocked),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              shape: const StadiumBorder(),
                            ),
                            child: const Text(
                              'PLAY',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 4,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _GlassButton(
                        height: 48,
                        borderColor: dailyColor.withValues(alpha: 0.45),
                        backgroundColor: dailyColor.withValues(alpha: 0.08),
                        onTap: _startDaily,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              dailyDone
                                  ? Icons.check_circle_rounded
                                  : Icons.local_fire_department_rounded,
                              color: dailyColor,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'DAILY CHALLENGE',
                              style: TextStyle(
                                color: dailyColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2.2,
                              ),
                            ),
                            if (progress.dailyStreak > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: dailyColor.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${progress.dailyStreak}',
                                  style: TextStyle(
                                    color: dailyColor,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _GlassButton(
                              height: 48,
                              onTap: _openLevels,
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.grid_view_rounded,
                                    color: Colors.white,
                                    size: 17,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'LEVELS',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _GlassButton(
                              height: 48,
                              onTap: _showRandomDialog,
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.shuffle_rounded,
                                    color: Colors.white,
                                    size: 17,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'RANDOM',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _GlassButton(
                        height: 46,
                        borderColor:
                            const Color(0xFFFF8C5A).withValues(alpha: 0.4),
                        backgroundColor:
                            const Color(0xFFFF8C5A).withValues(alpha: 0.08),
                        onTap: () =>
                            _openUrl('https://www.reddit.com/r/MistyCube/'),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.sports_esports_rounded,
                              color: Color(0xFFFF8C5A),
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'PLAY ON REDDIT',
                              style: TextStyle(
                                color: Color(0xFFFF8C5A),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      _GlassButton(
                        height: 46,
                        onTap: _openSettings,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.tune_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'SETTINGS',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CircleIconButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.08),
      shape: CircleBorder(
        side: BorderSide(
          color: Colors.white.withValues(alpha: 0.14),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: color, size: 20),
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  final double height;
  final Color? backgroundColor;
  final Color? borderColor;
  final VoidCallback onTap;
  final Widget child;

  const _GlassButton({
    required this.height,
    required this.onTap,
    required this.child,
    this.backgroundColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Material(
        color: backgroundColor ?? Colors.white.withValues(alpha: 0.07),
        shape: StadiumBorder(
          side: BorderSide(
            color: borderColor ?? Colors.white.withValues(alpha: 0.14),
            width: 1.2,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _DifficultyOption extends StatelessWidget {
  final String label;
  final Color accentColor;
  final VoidCallback onTap;

  const _DifficultyOption({
    required this.label,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: accentColor,
          backgroundColor: accentColor.withValues(alpha: 0.08),
          side: BorderSide(
            color: accentColor.withValues(alpha: 0.5),
            width: 1.2,
          ),
          shape: const StadiumBorder(),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 3,
          ),
        ),
      ),
    );
  }
}

class _RotatingCubePainter extends CustomPainter {
  final CubeSkin skin;
  final double angle;

  const _RotatingCubePainter({
    required this.skin,
    required this.angle,
  });

  static const _vertices = [
    [-1.0, -1.0, -1.0],
    [1.0, -1.0, -1.0],
    [1.0, 1.0, -1.0],
    [-1.0, 1.0, -1.0],
    [-1.0, -1.0, 1.0],
    [1.0, -1.0, 1.0],
    [1.0, 1.0, 1.0],
    [-1.0, 1.0, 1.0],
  ];

  static const _faces = [
    [3, 2, 6, 7],
    [0, 4, 5, 1],
    [4, 7, 6, 5],
    [1, 5, 6, 2],
    [0, 1, 2, 3],
    [0, 3, 7, 4],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.48;
    final scale = size.width * 0.24;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height * 0.80),
        width: size.width * 0.48,
        height: size.width * 0.18,
      ),
      Paint()
        ..color = const Color(0xFF060B17).withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    final cosY = math.cos(angle);
    final sinY = math.sin(angle);
    const tiltX = 0.54;
    final cosX = math.cos(tiltX);
    final sinX = math.sin(tiltX);

    final transformed = _vertices.map((v) {
      final x1 = v[0] * cosY + v[2] * sinY;
      final z1 = -v[0] * sinY + v[2] * cosY;
      final y1 = v[1];
      final y2 = y1 * cosX - z1 * sinX;
      final z2 = y1 * sinX + z1 * cosX;
      return [x1, y2, z2];
    }).toList();

    final visibleFaces = <({List<Offset> points, double depth, Color color})>[];

    for (var i = 0; i < _faces.length; i++) {
      final f = _faces[i];
      final p0 = transformed[f[0]];
      final p1 = transformed[f[1]];
      final p2 = transformed[f[2]];

      final ux = p1[0] - p0[0];
      final uy = p1[1] - p0[1];
      final vx = p2[0] - p0[0];
      final vy = p2[1] - p0[1];
      final crossZ = ux * vy - uy * vx;

      if (crossZ <= 0) continue;

      final pts = f.map((idx) {
        final p = transformed[idx];
        return Offset(cx + p[0] * scale, cy - p[1] * scale);
      }).toList();

      final depth = f.fold<double>(0, (sum, idx) => sum + transformed[idx][2]) / 4;

      final Color color;
      if (i == 0) {
        color = skin.topColor;
      } else {
        final normalX =
            (transformed[f[0]][0] + transformed[f[2]][0]) * 0.5;
        final t = (0.5 - normalX * 0.5).clamp(0.0, 1.0);
        color = Color.lerp(skin.rightColor, skin.leftColor, t)!;
      }

      visibleFaces.add((points: pts, depth: depth, color: color));
    }

    visibleFaces.sort((a, b) => a.depth.compareTo(b.depth));

    for (final face in visibleFaces) {
      final path = Path()
        ..moveTo(face.points[0].dx, face.points[0].dy)
        ..lineTo(face.points[1].dx, face.points[1].dy)
        ..lineTo(face.points[2].dx, face.points[2].dy)
        ..lineTo(face.points[3].dx, face.points[3].dy)
        ..close();
      canvas.drawPath(path, Paint()..color = face.color);
    }
  }

  @override
  bool shouldRepaint(covariant _RotatingCubePainter oldDelegate) =>
      oldDelegate.angle != angle || oldDelegate.skin.id != skin.id;
}

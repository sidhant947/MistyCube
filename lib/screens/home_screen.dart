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
  late final AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatController.dispose();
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
          backgroundColor: const Color(0xFF3B1A4E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.16),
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
                    fontSize: 18,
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
                const SizedBox(height: 12),
                _DifficultyOption(
                  label: 'MEDIUM',
                  accentColor: const Color(0xFFFFD86B),
                  onTap: () =>
                      Navigator.of(dialogContext).pop(RandomDifficulty.medium),
                ),
                const SizedBox(height: 12),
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

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.18),
            ),
          ),
          child: Text(
            'LEVEL $highestUnlocked',
            style: const TextStyle(
              color: Color(0xFFFFD88D),
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 2.2,
            ),
          ),
        ),
        leading: IconButton(
          onPressed: () => _openUrl('https://github.com/sidhant947/MistyCube'),
          icon: const Icon(
            Icons.star_rounded,
            color: Color(0xFFFFD86B),
            size: 28,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => _openUrl('https://ko-fi.com/sidhant947'),
            icon: const Icon(
              Icons.favorite_rounded,
              color: Color(0xFFFF6B8B),
              size: 26,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: StarryBackground(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  AnimatedBuilder(
                    animation: _floatController,
                    builder: (context, _) {
                      final offset =
                          Curves.easeInOut.transform(_floatController.value) *
                              10 -
                          5;
                      return Transform.translate(
                        offset: Offset(0, offset),
                        child: SizedBox(
                          width: 110,
                          height: 110,
                          child: CustomPaint(
                            painter: _EmblemPainter(skin: progress.selectedSkin),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'MISTY CUBE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 6,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'MEMORIZE THE PATH. TRUST YOUR STEP.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2.2,
                    ),
                  ),
                  const Spacer(flex: 2),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: ElevatedButton(
                        onPressed: () => _startGame(highestUnlocked),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF8C5A),
                          foregroundColor: Colors.white,
                          elevation: 8,
                          shadowColor:
                              const Color(0xFFFF8C5A).withValues(alpha: 0.45),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'PLAY',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 4,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        onPressed: _startDaily,
                        style: OutlinedButton.styleFrom(
                          foregroundColor:
                              progress.isDailyCompletedToday(DateTime.now())
                                  ? const Color(0xFF6EE7B7)
                                  : const Color(0xFFFFD86B),
                          side: BorderSide(
                            color: (progress.isDailyCompletedToday(
                                      DateTime.now(),
                                    )
                                    ? const Color(0xFF6EE7B7)
                                    : const Color(0xFFFFD86B))
                                .withValues(alpha: 0.55),
                            width: 1.5,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          progress.isDailyCompletedToday(DateTime.now())
                              ? 'DAILY CHALLENGE ✓ ${progress.dailyStreak}'
                              : progress.dailyStreak > 0
                                  ? 'DAILY CHALLENGE 🔥 ${progress.dailyStreak}'
                                  : 'DAILY CHALLENGE',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        onPressed: _openLevels,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 1.5,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'LEVELS',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 3,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        onPressed: _showRandomDialog,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 1.5,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'RANDOM',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 3,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        onPressed: _openSettings,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 1.5,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'SETTINGS',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 3,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        onPressed: () =>
                            _openUrl('https://www.reddit.com/r/MistyCube/'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFF8C5A),
                          side: BorderSide(
                            color:
                                const Color(0xFFFF8C5A).withValues(alpha: 0.55),
                            width: 1.5,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'PLAY ON REDDIT',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(flex: 2),
                ],
              ),
            ),
          ),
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
      height: 50,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: accentColor,
          side: BorderSide(
            color: accentColor.withValues(alpha: 0.6),
            width: 1.5,
          ),
          shape: const StadiumBorder(),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 3,
          ),
        ),
      ),
    );
  }
}

class _EmblemPainter extends CustomPainter {
  final CubeSkin skin;

  const _EmblemPainter({this.skin = CubeSkin.defaultSkin});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.62;
    const tileW = 84.0;
    const tileH = 47.0;
    const tileDepth = 24.0;

    _drawPrism(
      canvas: canvas,
      center: Offset(cx, cy),
      w: tileW,
      h: tileH,
      d: tileDepth,
      top: const Color(0xFF7B54AC),
      left: const Color(0xFF5D3A8D),
      right: const Color(0xFF492B74),
    );

    _drawPrism(
      canvas: canvas,
      center: Offset(cx, cy - 22),
      w: 50,
      h: 28,
      d: 32,
      top: skin.topColor,
      left: skin.leftColor,
      right: skin.rightColor,
    );
  }

  void _drawPrism({
    required Canvas canvas,
    required Offset center,
    required double w,
    required double h,
    required double d,
    required Color top,
    required Color left,
    required Color right,
  }) {
    final hw = w / 2;
    final hh = h / 2;
    final pTop = Offset(center.dx, center.dy - hh);
    final pRight = Offset(center.dx + hw, center.dy);
    final pBottom = Offset(center.dx, center.dy + hh);
    final pLeft = Offset(center.dx - hw, center.dy);

    final topPath = Path()
      ..moveTo(pTop.dx, pTop.dy)
      ..lineTo(pRight.dx, pRight.dy)
      ..lineTo(pBottom.dx, pBottom.dy)
      ..lineTo(pLeft.dx, pLeft.dy)
      ..close();

    final leftPath = Path()
      ..moveTo(pLeft.dx, pLeft.dy)
      ..lineTo(pBottom.dx, pBottom.dy)
      ..lineTo(pBottom.dx, pBottom.dy + d)
      ..lineTo(pLeft.dx, pLeft.dy + d)
      ..close();

    final rightPath = Path()
      ..moveTo(pBottom.dx, pBottom.dy)
      ..lineTo(pRight.dx, pRight.dy)
      ..lineTo(pRight.dx, pRight.dy + d)
      ..lineTo(pBottom.dx, pBottom.dy + d)
      ..close();

    canvas.drawPath(leftPath, Paint()..color = left);
    canvas.drawPath(rightPath, Paint()..color = right);
    canvas.drawPath(topPath, Paint()..color = top);
  }

  @override
  bool shouldRepaint(covariant _EmblemPainter oldDelegate) =>
      oldDelegate.skin.id != skin.id;
}

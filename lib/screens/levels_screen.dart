import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../providers/progress_provider.dart';
import '../widgets/starry_background.dart';
import 'game_screen.dart';

class LevelsScreen extends ConsumerWidget {
  const LevelsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final highestUnlocked = progress.highestUnlockedLevel;
    final totalDisplayed = highestUnlocked + 10;

    return Scaffold(
      body: StarryBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.chevron_left,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'LEVELS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 3,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFFFD86B),
                            size: 15,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${progress.totalStars}',
                            style: const TextStyle(
                              color: Color(0xFFFFD88D),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                  ),
                  itemCount: totalDisplayed,
                  itemBuilder: (context, index) {
                    final level = index + 1;
                    final isUnlocked = level <= highestUnlocked;
                    final isCurrent = level == highestUnlocked;
                    final isChallenge = level % 5 == 0;
                    final stars = progress.starsForLevel(level);
                    final isPerfect = progress.isPerfectLevel(level);

                    return _LevelTile(
                      level: level,
                      isUnlocked: isUnlocked,
                      isCurrent: isCurrent,
                      isChallenge: isChallenge,
                      isPerfect: isPerfect,
                      stars: stars,
                      onTap: isUnlocked
                          ? () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      GameScreen(initialLevel: level),
                                ),
                              );
                            }
                          : null,
                    );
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

class _LevelTile extends StatelessWidget {
  final int level;
  final bool isUnlocked;
  final bool isCurrent;
  final bool isChallenge;
  final bool isPerfect;
  final int stars;
  final VoidCallback? onTap;

  const _LevelTile({
    required this.level,
    required this.isUnlocked,
    required this.isCurrent,
    required this.isChallenge,
    this.isPerfect = false,
    required this.stars,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final backgroundColor = isCurrent
        ? const Color(0xFFFF8C5A).withValues(alpha: 0.24)
        : isUnlocked
            ? const Color(0xFF6A3D9A).withValues(alpha: 0.55)
            : Colors.white.withValues(alpha: 0.06);

    final borderColor = isCurrent
        ? const Color(0xFFFF8C5A)
        : isChallenge && isUnlocked
            ? const Color(0xFFFFD86B).withValues(alpha: 0.65)
            : isUnlocked
                ? Colors.white.withValues(alpha: 0.24)
                : Colors.white.withValues(alpha: 0.1);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: borderColor,
              width: isCurrent ? 2 : 1,
            ),
          ),
          child: Stack(
            children: [
              if (isPerfect)
                const Positioned(
                  top: 6,
                  left: 6,
                  child: Icon(
                    Icons.auto_awesome,
                    size: 13,
                    color: Color(0xFFFFD86B),
                  ),
                ),
              if (isChallenge)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Icon(
                    Icons.bolt_rounded,
                    size: 13,
                    color: isUnlocked
                        ? const Color(0xFFFFD86B)
                        : Colors.white.withValues(alpha: 0.28),
                  ),
                ),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!isUnlocked) ...[
                      Icon(
                        Icons.lock_outline,
                        color: Colors.white.withValues(alpha: 0.35),
                        size: 17,
                      ),
                      const SizedBox(height: 3),
                    ],
                    Text(
                      '$level',
                      style: TextStyle(
                        color: isUnlocked
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.35),
                        fontSize: isUnlocked ? 19 : 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (isUnlocked && stars > 0) ...[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(3, (i) {
                          final filled = i < stars;
                          return Icon(
                            filled
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 12,
                            color: filled
                                ? const Color(0xFFFFD86B)
                                : Colors.white.withValues(alpha: 0.3),
                          );
                        }),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../models/level_data.dart';
import '../providers/progress_provider.dart';
import '../widgets/starry_background.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final notifier = ref.read(progressProvider.notifier);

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
                      'SETTINGS',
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
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                  children: [
                    _SectionLabel('CUBE SKINS'),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 168,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: CubeSkin.all.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final skin = CubeSkin.all[index];
                          final unlocked =
                              progress.totalStars >= skin.requiredStars;
                          final isSelected =
                              progress.selectedSkinId == skin.id;

                          return GestureDetector(
                            onTap: unlocked
                                ? () => notifier.selectSkin(skin.id)
                                : null,
                            child: Container(
                              width: 124,
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? skin.leftColor.withValues(alpha: 0.22)
                                    : Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? skin.topColor
                                      : Colors.white.withValues(alpha: 0.14),
                                  width: isSelected ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Opacity(
                                        opacity: unlocked ? 1.0 : 0.45,
                                        child: SizedBox(
                                          width: 72,
                                          height: 72,
                                          child: CustomPaint(
                                            painter: _CubePreviewPainter(
                                              skin: skin,
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (!unlocked)
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF1A0B24)
                                                .withValues(alpha: 0.72),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.lock_rounded,
                                            size: 16,
                                            color: Colors.white,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    skin.name,
                                    style: TextStyle(
                                      color: unlocked
                                          ? Colors.white
                                          : Colors.white70,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.8,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    isSelected
                                        ? 'EQUIPPED'
                                        : unlocked
                                            ? 'TAP TO EQUIP'
                                            : '${skin.requiredStars} ★',
                                    style: TextStyle(
                                      color: isSelected
                                          ? skin.topColor
                                          : unlocked
                                              ? const Color(0xFF6EE7B7)
                                              : const Color(0xFFFFD86B),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    _SectionLabel('GAMEPLAY'),
                    const SizedBox(height: 12),
                    _SettingsToggleCard(
                      title: 'HAPTIC FEEDBACK',
                      subtitle: 'Vibrate on steps, stars, and misses',
                      value: progress.hapticsEnabled,
                      onChanged: (v) => notifier.setHapticsEnabled(v),
                    ),
                    const SizedBox(height: 12),
                    _SettingsToggleCard(
                      title: 'FLASH PEEK',
                      subtitle: 'Allow one brief fog reveal per level',
                      value: progress.flashPeekEnabled,
                      onChanged: (v) => notifier.setFlashPeekEnabled(v),
                    ),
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

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.7),
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.5,
      ),
    );
  }
}

class _SettingsToggleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsToggleCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
        ),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        activeThumbColor: const Color(0xFFFF8C5A),
        activeTrackColor: const Color(0xFFFF8C5A).withValues(alpha: 0.4),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.8,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.65),
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _CubePreviewPainter extends CustomPainter {
  final CubeSkin skin;

  const _CubePreviewPainter({required this.skin});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cubeW = size.width * 0.66;
    final cubeH = cubeW * 0.56;
    final cubeDepth = cubeW * 0.60;
    final baseCenter = Offset(cx, size.height * 0.68);

    canvas.drawOval(
      Rect.fromCenter(
        center: baseCenter.translate(0, cubeH * 0.06),
        width: cubeW * 0.78,
        height: cubeH * 0.78,
      ),
      Paint()
        ..color = const Color(0xFF28103D).withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    _drawPrism(
      canvas: canvas,
      center: baseCenter.translate(0, -cubeDepth),
      w: cubeW,
      h: cubeH,
      d: cubeDepth,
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
  bool shouldRepaint(covariant _CubePreviewPainter oldDelegate) =>
      oldDelegate.skin.id != skin.id;
}

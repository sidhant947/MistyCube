import 'dart:convert';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _highestUnlockedLevelKey = 'highest_unlocked_level';
const String _levelStarsKey = 'level_stars';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError();
});

class ProgressState {
  final int highestUnlockedLevel;
  final Map<int, int> levelStars;

  const ProgressState({
    required this.highestUnlockedLevel,
    required this.levelStars,
  });

  int get totalStars => levelStars.values.fold(0, (sum, s) => sum + s);

  int starsForLevel(int level) => levelStars[level] ?? 0;

  ProgressState copyWith({
    int? highestUnlockedLevel,
    Map<int, int>? levelStars,
  }) {
    return ProgressState(
      highestUnlockedLevel: highestUnlockedLevel ?? this.highestUnlockedLevel,
      levelStars: levelStars ?? this.levelStars,
    );
  }
}

class ProgressNotifier extends Notifier<ProgressState> {
  @override
  ProgressState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final savedLevel = prefs.getInt(_highestUnlockedLevelKey) ?? 1;
    final rawStars = prefs.getString(_levelStarsKey);
    final starsMap = <int, int>{};

    if (rawStars != null && rawStars.isNotEmpty) {
      final decoded = jsonDecode(rawStars);
      if (decoded is Map<String, dynamic>) {
        for (final entry in decoded.entries) {
          final lvl = int.tryParse(entry.key);
          final stars = entry.value;
          if (lvl != null && stars is int) {
            starsMap[lvl] = stars.clamp(0, 3);
          }
        }
      }
    }

    return ProgressState(
      highestUnlockedLevel: savedLevel < 1 ? 1 : savedLevel,
      levelStars: starsMap,
    );
  }

  Future<void> completeLevel(int levelNumber, int starsEarned) async {
    final clampedStars = starsEarned.clamp(1, 3);
    final nextUnlocked = max(state.highestUnlockedLevel, levelNumber + 1);
    final currentBest = state.levelStars[levelNumber] ?? 0;
    final nextBest = max(currentBest, clampedStars);

    final updatedStars = Map<int, int>.from(state.levelStars);
    updatedStars[levelNumber] = nextBest;

    state = state.copyWith(
      highestUnlockedLevel: nextUnlocked,
      levelStars: updatedStars,
    );

    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setInt(_highestUnlockedLevelKey, nextUnlocked);
    await prefs.setString(
      _levelStarsKey,
      jsonEncode(
        updatedStars.map((k, v) => MapEntry(k.toString(), v)),
      ),
    );
  }
}

final progressProvider = NotifierProvider<ProgressNotifier, ProgressState>(
  ProgressNotifier.new,
);

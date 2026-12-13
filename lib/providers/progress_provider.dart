import 'dart:convert';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/level_data.dart';

const String _highestUnlockedLevelKey = 'highest_unlocked_level';
const String _levelStarsKey = 'level_stars';
const String _bestTimesKey = 'best_times_ms';
const String _perfectLevelsKey = 'perfect_levels';
const String _dailyStreakKey = 'daily_streak';
const String _lastDailyDateKey = 'last_daily_date';
const String _selectedSkinKey = 'selected_skin_id';
const String _hapticsEnabledKey = 'haptics_enabled';
const String _flashPeekEnabledKey = 'flash_peek_enabled';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError();
});

class ProgressState {
  final int highestUnlockedLevel;
  final Map<int, int> levelStars;
  final Map<int, int> bestTimesMs;
  final Set<int> perfectLevels;
  final int dailyStreak;
  final String? lastDailyDate;
  final String selectedSkinId;
  final bool hapticsEnabled;
  final bool flashPeekEnabled;

  const ProgressState({
    required this.highestUnlockedLevel,
    required this.levelStars,
    this.bestTimesMs = const {},
    this.perfectLevels = const {},
    this.dailyStreak = 0,
    this.lastDailyDate,
    this.selectedSkinId = 'amber',
    this.hapticsEnabled = true,
    this.flashPeekEnabled = false,
  });

  int get totalStars => levelStars.values.fold(0, (sum, s) => sum + s);

  int starsForLevel(int level) => levelStars[level] ?? 0;

  int? bestTimeForLevel(int level) => bestTimesMs[level];

  bool isPerfectLevel(int level) => perfectLevels.contains(level);

  CubeSkin get selectedSkin => CubeSkin.byId(selectedSkinId);

  bool isDailyCompletedToday(DateTime now) =>
      lastDailyDate == _formatDateKey(now);

  ProgressState copyWith({
    int? highestUnlockedLevel,
    Map<int, int>? levelStars,
    Map<int, int>? bestTimesMs,
    Set<int>? perfectLevels,
    int? dailyStreak,
    String? lastDailyDate,
    String? selectedSkinId,
    bool? hapticsEnabled,
    bool? flashPeekEnabled,
  }) {
    return ProgressState(
      highestUnlockedLevel: highestUnlockedLevel ?? this.highestUnlockedLevel,
      levelStars: levelStars ?? this.levelStars,
      bestTimesMs: bestTimesMs ?? this.bestTimesMs,
      perfectLevels: perfectLevels ?? this.perfectLevels,
      dailyStreak: dailyStreak ?? this.dailyStreak,
      lastDailyDate: lastDailyDate ?? this.lastDailyDate,
      selectedSkinId: selectedSkinId ?? this.selectedSkinId,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      flashPeekEnabled: flashPeekEnabled ?? this.flashPeekEnabled,
    );
  }
}

String _formatDateKey(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

Map<int, int> _decodeIntMap(String? raw, {int? minVal, int? maxVal}) {
  final result = <int, int>{};
  if (raw == null || raw.isEmpty) return result;
  final decoded = jsonDecode(raw);
  if (decoded is Map<String, dynamic>) {
    for (final entry in decoded.entries) {
      final k = int.tryParse(entry.key);
      final v = entry.value;
      if (k != null && v is int) {
        var val = v;
        if (minVal != null && val < minVal) val = minVal;
        if (maxVal != null && val > maxVal) val = maxVal;
        result[k] = val;
      }
    }
  }
  return result;
}

class ProgressNotifier extends Notifier<ProgressState> {
  @override
  ProgressState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final savedLevel = prefs.getInt(_highestUnlockedLevelKey) ?? 1;
    final starsMap = _decodeIntMap(
      prefs.getString(_levelStarsKey),
      minVal: 0,
      maxVal: 3,
    );
    final bestTimesMap = _decodeIntMap(
      prefs.getString(_bestTimesKey),
      minVal: 0,
    );
    final perfectRaw = prefs.getStringList(_perfectLevelsKey) ?? const [];
    final perfectSet = perfectRaw.map(int.tryParse).whereType<int>().toSet();
    final dailyStreak = prefs.getInt(_dailyStreakKey) ?? 0;
    final lastDailyDate = prefs.getString(_lastDailyDateKey);
    final selectedSkinId = prefs.getString(_selectedSkinKey) ?? 'amber';
    final hapticsEnabled = prefs.getBool(_hapticsEnabledKey) ?? true;
    final flashPeekEnabled = prefs.getBool(_flashPeekEnabledKey) ?? false;

    return ProgressState(
      highestUnlockedLevel: savedLevel < 1 ? 1 : savedLevel,
      levelStars: starsMap,
      bestTimesMs: bestTimesMap,
      perfectLevels: perfectSet,
      dailyStreak: dailyStreak < 0 ? 0 : dailyStreak,
      lastDailyDate: lastDailyDate,
      selectedSkinId: selectedSkinId,
      hapticsEnabled: hapticsEnabled,
      flashPeekEnabled: flashPeekEnabled,
    );
  }

  Future<void> completeLevel(
    int levelNumber,
    int starsEarned, {
    int? elapsedMs,
    bool isPerfect = false,
  }) async {
    final clampedStars = starsEarned.clamp(1, 3);
    final nextUnlocked = max(state.highestUnlockedLevel, levelNumber + 1);
    final currentBest = state.levelStars[levelNumber] ?? 0;
    final nextBest = max(currentBest, clampedStars);

    final updatedStars = Map<int, int>.from(state.levelStars);
    updatedStars[levelNumber] = nextBest;

    final updatedTimes = Map<int, int>.from(state.bestTimesMs);
    if (elapsedMs != null) {
      final prevTime = updatedTimes[levelNumber];
      if (prevTime == null || elapsedMs < prevTime) {
        updatedTimes[levelNumber] = elapsedMs;
      }
    }

    final updatedPerfect = Set<int>.from(state.perfectLevels);
    if (isPerfect) {
      updatedPerfect.add(levelNumber);
    }

    state = state.copyWith(
      highestUnlockedLevel: nextUnlocked,
      levelStars: updatedStars,
      bestTimesMs: updatedTimes,
      perfectLevels: updatedPerfect,
    );

    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setInt(_highestUnlockedLevelKey, nextUnlocked);
    await prefs.setString(
      _levelStarsKey,
      jsonEncode(updatedStars.map((k, v) => MapEntry(k.toString(), v))),
    );
    await prefs.setString(
      _bestTimesKey,
      jsonEncode(updatedTimes.map((k, v) => MapEntry(k.toString(), v))),
    );
    await prefs.setStringList(
      _perfectLevelsKey,
      updatedPerfect.map((e) => e.toString()).toList(),
    );
  }

  Future<void> completeDaily(DateTime now) async {
    final todayKey = _formatDateKey(now);
    if (state.lastDailyDate == todayKey) return;

    final yesterdayKey = _formatDateKey(now.subtract(const Duration(days: 1)));
    final nextStreak =
        state.lastDailyDate == yesterdayKey ? state.dailyStreak + 1 : 1;

    state = state.copyWith(
      dailyStreak: nextStreak,
      lastDailyDate: todayKey,
    );

    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setInt(_dailyStreakKey, nextStreak);
    await prefs.setString(_lastDailyDateKey, todayKey);
  }

  Future<void> selectSkin(String skinId) async {
    final skin = CubeSkin.byId(skinId);
    if (state.totalStars < skin.requiredStars) return;
    state = state.copyWith(selectedSkinId: skin.id);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_selectedSkinKey, skin.id);
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    state = state.copyWith(hapticsEnabled: enabled);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_hapticsEnabledKey, enabled);
  }

  Future<void> setFlashPeekEnabled(bool enabled) async {
    state = state.copyWith(flashPeekEnabled: enabled);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_flashPeekEnabledKey, enabled);
  }
}

final progressProvider = NotifierProvider<ProgressNotifier, ProgressState>(
  ProgressNotifier.new,
);

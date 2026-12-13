import 'dart:math';
import 'dart:ui';

enum MoveDirection { upRight, downRight, downLeft, upLeft }

enum GamePhase { memorize, playing, won, failed }

enum RandomDifficulty { easy, medium, hard }

class GridPos {
  final int x;
  final int y;

  const GridPos(this.x, this.y);

  GridPos move(MoveDirection direction) {
    switch (direction) {
      case MoveDirection.upRight:
        return GridPos(x, y - 1);
      case MoveDirection.downRight:
        return GridPos(x + 1, y);
      case MoveDirection.downLeft:
        return GridPos(x, y + 1);
      case MoveDirection.upLeft:
        return GridPos(x - 1, y);
    }
  }

  int manhattanDistance(GridPos other) {
    return (x - other.x).abs() + (y - other.y).abs();
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is GridPos && other.x == x && other.y == y;
  }

  @override
  int get hashCode => Object.hash(x, y);
}

class LevelData {
  final int levelNumber;
  final int gridWidth;
  final int gridHeight;
  final List<GridPos> path;
  final Set<GridPos> sideTiles;
  final List<GridPos> starPositions;
  final int memorizeSeconds;
  final bool isChallenge;

  const LevelData({
    required this.levelNumber,
    required this.gridWidth,
    required this.gridHeight,
    required this.path,
    this.sideTiles = const {},
    this.starPositions = const [],
    required this.memorizeSeconds,
    this.isChallenge = false,
  });

  GridPos get start => path.first;
  GridPos get goal => path.last;

  bool contains(GridPos pos) {
    return path.contains(pos) || sideTiles.contains(pos);
  }

  List<GridPos> get allTiles => [...path, ...sideTiles];

  int starsForCompletion(int collectedCount) {
    final baseStars = 3 - starPositions.length;
    return (baseStars + collectedCount).clamp(1, 3);
  }

  int get parTimeMs => (path.length * 650 + starPositions.length * 400).clamp(3500, 30000);
}

class CubeSkin {
  final String id;
  final String name;
  final int requiredStars;
  final Color topColor;
  final Color leftColor;
  final Color rightColor;

  const CubeSkin({
    required this.id,
    required this.name,
    required this.requiredStars,
    required this.topColor,
    required this.leftColor,
    required this.rightColor,
  });

  static const CubeSkin defaultSkin = CubeSkin(
    id: 'amber',
    name: 'SOLAR',
    requiredStars: 0,
    topColor: Color(0xFFFFAC7A),
    leftColor: Color(0xFFF37D4D),
    rightColor: Color(0xFFD65E30),
  );

  static const List<CubeSkin> all = [
    defaultSkin,
    CubeSkin(
      id: 'mint',
      name: 'MINT',
      requiredStars: 25,
      topColor: Color(0xFF7BF1C8),
      leftColor: Color(0xFF34D399),
      rightColor: Color(0xFF059669),
    ),
    CubeSkin(
      id: 'frost',
      name: 'FROST',
      requiredStars: 100,
      topColor: Color(0xFF93C5FD),
      leftColor: Color(0xFF3B82F6),
      rightColor: Color(0xFF1D4ED8),
    ),
    CubeSkin(
      id: 'rose',
      name: 'ROSE',
      requiredStars: 250,
      topColor: Color(0xFFFDA4AF),
      leftColor: Color(0xFFF43F5E),
      rightColor: Color(0xFFBE123C),
    ),
    CubeSkin(
      id: 'prism',
      name: 'PRISM',
      requiredStars: 500,
      topColor: Color(0xFFFDE68A),
      leftColor: Color(0xFFF59E0B),
      rightColor: Color(0xFFB45309),
    ),
  ];

  static CubeSkin byId(String id) {
    for (final skin in all) {
      if (skin.id == id) return skin;
    }
    return defaultSkin;
  }
}

class LevelGenerator {
  static const int peakCycleLength = 500;
  static const int sidePathStartLevel = 11;

  static LevelData generate(int levelNumber) {
    final safeLevel = levelNumber < 1 ? 1 : levelNumber;
    final effectiveLevel = ((safeLevel - 1) % peakCycleLength) + 1;
    final batchIndex = (effectiveLevel - 1) ~/ 5;
    final posInBatch = (effectiveLevel - 1) % 5;
    final isChallenge = posInBatch == 4;

    final batchProgress = batchIndex / 99.0;
    final intraBoost = isChallenge ? 0.14 : posInBatch * 0.025;
    final difficultyScore = (batchProgress * 0.86 + intraBoost).clamp(0.0, 1.0);

    return _buildLevel(
      levelNumber: safeLevel,
      difficultyScore: difficultyScore,
      isChallenge: isChallenge,
      includeSidePaths: effectiveLevel >= sidePathStartLevel,
      rng: Random(safeLevel * 7919 + 1337),
    );
  }

  static LevelData generateDaily(DateTime date) {
    final seed = date.year * 10000 + date.month * 100 + date.day;
    return _buildLevel(
      levelNumber: 0,
      difficultyScore: 0.55,
      isChallenge: true,
      includeSidePaths: true,
      rng: Random(seed),
    );
  }

  static LevelData generateRandom(
    RandomDifficulty difficulty, {
    Random? rng,
  }) {
    final double difficultyScore;
    final bool isChallenge;
    final bool includeSidePaths;

    switch (difficulty) {
      case RandomDifficulty.easy:
        difficultyScore = 0.0;
        isChallenge = false;
        includeSidePaths = false;
      case RandomDifficulty.medium:
        difficultyScore = 0.45;
        isChallenge = false;
        includeSidePaths = true;
      case RandomDifficulty.hard:
        difficultyScore = 1.0;
        isChallenge = true;
        includeSidePaths = true;
    }

    return _buildLevel(
      levelNumber: 0,
      difficultyScore: difficultyScore,
      isChallenge: isChallenge,
      includeSidePaths: includeSidePaths,
      rng: rng ?? Random(),
    );
  }

  static LevelData _buildLevel({
    required int levelNumber,
    required double difficultyScore,
    required bool isChallenge,
    required bool includeSidePaths,
    required Random rng,
  }) {
    final sizeCurve = pow(difficultyScore, 0.55);
    final gridWidth = (4 + (sizeCurve * 7).round()).clamp(4, 11);
    final gridHeight = (4 + (sizeCurve * 6).round()).clamp(4, 10);
    final maxCells = gridWidth * gridHeight;

    final baseLength = 5 + (difficultyScore * 35).round();
    final challengeBonus = isChallenge ? 2 : 0;
    final maxLength = min(42, (maxCells * 0.56).floor());
    final targetLength = (baseLength + challengeBonus).clamp(6, maxLength);

    final turnBias =
        (0.35 + difficultyScore * 0.50 + (isChallenge ? 0.1 : 0.0))
            .clamp(0.35, 0.95);

    List<GridPos>? bestPath;

    for (var attempt = 0; attempt < 32; attempt++) {
      final start = GridPos(rng.nextInt(gridWidth), rng.nextInt(gridHeight));
      final candidate = _randomWalkPath(
        start: start,
        width: gridWidth,
        height: gridHeight,
        targetLength: targetLength,
        turnBias: turnBias,
        rng: rng,
      );
      if (candidate != null) {
        if (bestPath == null || candidate.length > bestPath.length) {
          bestPath = candidate;
        }
        if (bestPath.length >= targetLength) {
          break;
        }
      }
    }

    bestPath ??= _fallbackSerpentinePath(
      gridWidth,
      gridHeight,
      targetLength,
      rng,
    );

    final sideTiles = <GridPos>{};
    final starPositions = <GridPos>[];

    if (includeSidePaths) {
      _generateSideBranches(
        mainPath: bestPath,
        width: gridWidth,
        height: gridHeight,
        sideTiles: sideTiles,
        starPositions: starPositions,
        rng: rng,
      );
    }

    final totalTiles = bestPath.length + sideTiles.length;
    final secondsPerTile = 0.72 - difficultyScore * 0.42;
    final rawSeconds =
        (totalTiles * secondsPerTile).round() - (isChallenge ? 1 : 0);
    final memorizeSeconds = rawSeconds.clamp(4, 12);

    return LevelData(
      levelNumber: levelNumber,
      gridWidth: gridWidth,
      gridHeight: gridHeight,
      path: bestPath,
      sideTiles: sideTiles,
      starPositions: starPositions,
      memorizeSeconds: memorizeSeconds,
      isChallenge: isChallenge,
    );
  }

  static List<GridPos>? _randomWalkPath({
    required GridPos start,
    required int width,
    required int height,
    required int targetLength,
    required double turnBias,
    required Random rng,
  }) {
    final path = <GridPos>[start];
    final visited = <GridPos>{start};
    var bestSoFar = <GridPos>[];
    var steps = 0;

    bool dfs(MoveDirection? lastDir) {
      if (path.length > bestSoFar.length &&
          path.first.manhattanDistance(path.last) >= 2) {
        bestSoFar = List<GridPos>.from(path);
      }
      if (path.length >= targetLength) {
        return true;
      }
      if (steps > 1400) {
        return false;
      }
      steps++;

      final current = path.last;
      final dirs = List<MoveDirection>.from(MoveDirection.values)..shuffle(rng);

      if (lastDir != null && rng.nextDouble() < turnBias) {
        dirs.remove(lastDir);
        dirs.add(lastDir);
      }

      for (final dir in dirs) {
        final next = current.move(dir);
        if (next.x < 0 ||
            next.x >= width ||
            next.y < 0 ||
            next.y >= height ||
            visited.contains(next)) {
          continue;
        }
        if (_adjacentVisitedCount(next, visited) > 1) {
          continue;
        }
        path.add(next);
        visited.add(next);
        if (dfs(dir)) {
          return true;
        }
        path.removeLast();
        visited.remove(next);
      }
      return false;
    }

    if (dfs(null) && path.first.manhattanDistance(path.last) >= 2) {
      return path;
    }
    return bestSoFar.length >= 5 ? bestSoFar : null;
  }

  static void _generateSideBranches({
    required List<GridPos> mainPath,
    required int width,
    required int height,
    required Set<GridPos> sideTiles,
    required List<GridPos> starPositions,
    required Random rng,
  }) {
    if (mainPath.length < 5) return;

    final occupied = <GridPos>{...mainPath};
    final candidateAnchors = List<int>.generate(
      mainPath.length - 2,
      (i) => i + 1,
    )..shuffle(rng);

    for (final anchorIdx in candidateAnchors) {
      if (starPositions.length >= 2) break;
      final anchor = mainPath[anchorIdx];
      final dirs = List<MoveDirection>.from(MoveDirection.values)..shuffle(rng);

      for (final dir in dirs) {
        final first = anchor.move(dir);
        if (!_isValidBranchTile(first, width, height, occupied)) {
          continue;
        }

        final branch = <GridPos>[first];
        occupied.add(first);

        final secondDirs = List<MoveDirection>.from(MoveDirection.values)
          ..shuffle(rng);
        for (final dir2 in secondDirs) {
          final second = first.move(dir2);
          if (_isValidBranchTile(second, width, height, occupied)) {
            branch.add(second);
            occupied.add(second);
            break;
          }
        }

        sideTiles.addAll(branch);
        starPositions.add(branch.last);
        break;
      }
    }
  }

  static bool _isValidBranchTile(
    GridPos pos,
    int width,
    int height,
    Set<GridPos> occupied,
  ) {
    if (pos.x < 0 || pos.x >= width || pos.y < 0 || pos.y >= height) {
      return false;
    }
    if (occupied.contains(pos)) {
      return false;
    }
    return _adjacentVisitedCount(pos, occupied) == 1;
  }

  static int _adjacentVisitedCount(GridPos pos, Set<GridPos> visited) {
    var count = 0;
    for (final dir in MoveDirection.values) {
      if (visited.contains(pos.move(dir))) {
        count++;
      }
    }
    return count;
  }

  static List<GridPos> _fallbackSerpentinePath(
    int width,
    int height,
    int targetLength,
    Random rng,
  ) {
    final flipX = rng.nextBool();
    final flipY = rng.nextBool();
    final path = <GridPos>[];
    for (var y = 0; y < height; y++) {
      final actualY = flipY ? (height - 1 - y) : y;
      if (y.isEven) {
        for (var x = 0; x < width; x++) {
          final actualX = flipX ? (width - 1 - x) : x;
          path.add(GridPos(actualX, actualY));
          if (path.length >= targetLength) return path;
        }
      } else {
        for (var x = width - 1; x >= 0; x--) {
          final actualX = flipX ? (width - 1 - x) : x;
          path.add(GridPos(actualX, actualY));
          if (path.length >= targetLength) return path;
        }
      }
    }
    return path;
  }
}

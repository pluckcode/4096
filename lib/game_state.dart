import 'dart:math';

import 'package:game_4096/tile.dart';

class GameState {
  static const int size = 4;

  List<List<Tile?>> board;
  int score;
  int bestScore;
  bool gameOver;
  bool gameWon;

  GameState({
    required this.board,
    this.score = 0,
    this.bestScore = 0,
    this.gameOver = false,
    this.gameWon = false,
  });

  factory GameState.newGame({int bestScore = 0}) {
    final board = List.generate(size, (_) => List<Tile?>.filled(size, null));
    final state = GameState(board: board, bestScore: bestScore);
    state._addRandomTile();
    state._addRandomTile();
    return state;
  }

  List<(int, int)> get _emptyCells {
    final cells = <(int, int)>[];
    for (int r = 0; r < size; r++) {
      for (int c = 0; c < size; c++) {
        if (board[r][c] == null) cells.add((r, c));
      }
    }
    return cells;
  }

  void _addRandomTile() {
    final empty = _emptyCells;
    if (empty.isEmpty) return;
    final pos = empty[Random().nextInt(empty.length)];
    final value = Random().nextDouble() < 0.9 ? 2 : 4;
    board[pos.$1][pos.$2] = Tile(value, isNew: true);
  }

  // Slide a single row/column left, return (newLine, pointsEarned)
  (List<Tile?>, int) _slideLine(List<Tile?> line) {
    final nonNull = line.whereType<Tile>().toList();
    final result = List<Tile?>.filled(size, null);
    int points = 0;
    int idx = 0;
    int i = 0;
    while (i < nonNull.length) {
      if (i + 1 < nonNull.length && nonNull[i].value == nonNull[i + 1].value) {
        final merged = Tile(nonNull[i].value * 2, isMerged: true);
        result[idx++] = merged;
        points += merged.value;
        i += 2;
      } else {
        result[idx++] = nonNull[i];
        i++;
      }
    }
    return (result, points);
  }

  bool move(String direction) {
    bool changed = false;
    int earned = 0;

    // Clear flags
    for (int r = 0; r < size; r++) {
      for (int c = 0; c < size; c++) {
        board[r][c]?.isNew = false;
        board[r][c]?.isMerged = false;
      }
    }

    for (int i = 0; i < size; i++) {
      List<Tile?> line;
      switch (direction) {
        case 'left':
          line = [board[i][0], board[i][1], board[i][2], board[i][3]];
        case 'right':
          line = [board[i][3], board[i][2], board[i][1], board[i][0]];
        case 'up':
          line = [board[0][i], board[1][i], board[2][i], board[3][i]];
        case 'down':
          line = [board[3][i], board[2][i], board[1][i], board[0][i]];
        default:
          continue;
      }

      final (newLine, pts) = _slideLine(line);
      earned += pts;

      final original = List<Tile?>.from(line);
      if (_lineChanged(original, newLine)) changed = true;

      for (int j = 0; j < size; j++) {
        switch (direction) {
          case 'left':
            board[i][j] = newLine[j];
          case 'right':
            board[i][3 - j] = newLine[j];
          case 'up':
            board[j][i] = newLine[j];
          case 'down':
            board[3 - j][i] = newLine[j];
        }
      }
    }

    if (changed) {
      score += earned;
      if (score > bestScore) bestScore = score;
      _addRandomTile();
      _checkEndConditions();
    }

    return changed;
  }

  bool _lineChanged(List<Tile?> a, List<Tile?> b) {
    for (int i = 0; i < size; i++) {
      if (a[i]?.value != b[i]?.value) return true;
    }
    return false;
  }

  void _checkEndConditions() {
    // Check win
    for (int r = 0; r < size; r++) {
      for (int c = 0; c < size; c++) {
        if (board[r][c]?.value == 2048) {
          gameWon = true;
          return;
        }
      }
    }
    // Check game over
    if (_emptyCells.isNotEmpty) return;
    for (int r = 0; r < size; r++) {
      for (int c = 0; c < size; c++) {
        final v = board[r][c]?.value;
        if (v == null) return;
        if (r + 1 < size && board[r + 1][c]?.value == v) return;
        if (c + 1 < size && board[r][c + 1]?.value == v) return;
      }
    }
    gameOver = true;
  }

  Map<String, dynamic> toJson() {
    return {
      'board': board
          .map((row) => row
              .map((tile) => tile == null
                  ? null
                  : {
                      'value': tile.value,
                      'isNew': tile.isNew,
                      'isMerged': tile.isMerged,
                    })
              .toList())
          .toList(),
      'score': score,
      'bestScore': bestScore,
      'gameOver': gameOver,
      'won': gameWon,
    };
  }

  factory GameState.fromJson(Map<String, dynamic> json) {
    final rawBoard = json['board'] as List;
    final board = rawBoard.map<List<Tile?>>((row) {
      final rawRow = row as List;
      return rawRow.map<Tile?>((cell) {
        if (cell == null) return null;
        final map = cell as Map<String, dynamic>;
        return Tile(
          map['value'] as int,
          isNew: map['isNew'] as bool? ?? false,
          isMerged: map['isMerged'] as bool? ?? false,
        );
      }).toList();
    }).toList();

    return GameState(
      board: board,
      score: json['score'] as int? ?? 0,
      bestScore: json['bestScore'] as int? ?? 0,
      gameOver: json['gameOver'] as bool? ?? false,
      gameWon: json['won'] as bool? ?? false,
    );
  }
}

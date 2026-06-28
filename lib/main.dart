import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const App2048());
}

class App2048 extends StatelessWidget {
  const App2048({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '4096',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFF5A623)),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const GameScreen(),
    );
  }
}

// ─── Tile model ───────────────────────────────────────────────────────────────

class Tile {
  final int value;
  final String id;
  bool isNew;
  bool isMerged;

  Tile(this.value, {this.isNew = false, this.isMerged = false})
      : id = '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(99999)}';
}

// ─── Game logic ───────────────────────────────────────────────────────────────

class GameState {
  static const int size = 4;

  List<List<Tile?>> board;
  int score;
  int bestScore;
  bool gameOver;
  bool won;

  GameState({
    required this.board,
    this.score = 0,
    this.bestScore = 0,
    this.gameOver = false,
    this.won = false,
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
          won = true;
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
}

// ─── Colours ──────────────────────────────────────────────────────────────────

const _bgColor = Color(0xFFFAF8F0);
const _boardBg = Color(0xFFBBADA0);
const _cellEmpty = Color(0xFFCDC1B4);

Color tileColor(int value) {
  return switch (value) {
    2 => const Color(0xFFEEE4DA),
    4 => const Color(0xFFEDE0C8),
    8 => const Color(0xFFF2B179),
    16 => const Color(0xFFF59563),
    32 => const Color(0xFFF67C5F),
    64 => const Color(0xFFF65E3B),
    128 => const Color(0xFFEDCF72),
    256 => const Color(0xFFEDCC61),
    512 => const Color(0xFFEDC850),
    1024 => const Color(0xFFEDC53F),
    2048 => const Color(0xFFEDC22E),
    _ => const Color(0xFF3C3A32),
  };
}

Color tileFontColor(int value) =>
    value <= 4 ? const Color(0xFF776E65) : Colors.white;

double tileFontSize(int value) {
  if (value < 100) return 40;
  if (value < 1000) return 32;
  return 24;
}

// ─── Game Screen ──────────────────────────────────────────────────────────────

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with TickerProviderStateMixin {
  late GameState _game;
  late AnimationController _shakeCtrl;
  late Animation<double> _shakeAnim;
  int _bestScore = 0;

  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _game = GameState.newGame();

    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _shakeAnim = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -8.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 8.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: -4.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -4.0, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _shakeCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _newGame() {
    setState(() {
      _game = GameState.newGame(bestScore: _bestScore);
    });
  }

  void _handleMove(String dir) {
    setState(() {
      final moved = _game.move(dir);
      if (!moved) _shakeCtrl.forward(from: 0);
      if (_game.bestScore > _bestScore) _bestScore = _game.bestScore;
    });
  }

  void _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        _handleMove('left');
      case LogicalKeyboardKey.arrowRight:
        _handleMove('right');
      case LogicalKeyboardKey.arrowUp:
        _handleMove('up');
      case LogicalKeyboardKey.arrowDown:
        _handleMove('down');
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKey,
      child: Scaffold(
        backgroundColor: _bgColor,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              const Spacer(),
              _buildBoardArea(),
              const Spacer(),
              _buildHint(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '4096',
                style: TextStyle(
                  fontSize: 56,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF776E65),
                  height: 1,
                  letterSpacing: -2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'join the tiles!',
                style: TextStyle(
                  fontSize: 13,
                  color: const Color(0xFF776E65).withOpacity(0.7),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  _ScoreBox(label: 'SCORE', value: _game.score),
                  const SizedBox(width: 8),
                  _ScoreBox(label: 'BEST', value: _bestScore),
                ],
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: _newGame,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8F7A66),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'New Game',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBoardArea() {
    return GestureDetector(
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -50) _handleMove('up');
        if ((d.primaryVelocity ?? 0) > 50) _handleMove('down');
      },
      onHorizontalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -50) _handleMove('left');
        if ((d.primaryVelocity ?? 0) > 50) _handleMove('right');
      },
      child: AnimatedBuilder(
        animation: _shakeAnim,
        builder: (context, child) => Transform.translate(
          offset: Offset(_shakeAnim.value, 0),
          child: child,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            _Board(game: _game),
            if (_game.gameOver) _Overlay(message: 'Game Over!', onRetry: _newGame),
            if (_game.won) _Overlay(message: 'You Win! 🎉', onRetry: _newGame),
          ],
        ),
      ),
    );
  }

  Widget _buildHint() {
    return Text(
      'Swipe or use arrow keys to move tiles',
      style: TextStyle(
        fontSize: 13,
        color: const Color(0xFF776E65).withOpacity(0.6),
      ),
    );
  }
}

// ─── Score Box ────────────────────────────────────────────────────────────────

class _ScoreBox extends StatefulWidget {
  final String label;
  final int value;
  const _ScoreBox({required this.label, required this.value});

  @override
  State<_ScoreBox> createState() => _ScoreBoxState();
}

class _ScoreBoxState extends State<_ScoreBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scaleAnim;
  int _lastValue = 0;

  @override
  void initState() {
    super.initState();
    _lastValue = widget.value;
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 200));
    _scaleAnim = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.15), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.15, end: 1.0), weight: 1),
    ]).animate(_ctrl);
  }

  @override
  void didUpdateWidget(_ScoreBox old) {
    super.didUpdateWidget(old);
    if (widget.value != _lastValue) {
      _lastValue = widget.value;
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnim,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: _boardBg,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          children: [
            Text(widget.label,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFEEE4DA))),
            Text(
              '${widget.value}',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Board ────────────────────────────────────────────────────────────────────

class _Board extends StatelessWidget {
  final GameState game;
  const _Board({required this.game});

  @override
  Widget build(BuildContext context) {
    const gap = 10.0;
    const padding = 12.0;
    final maxW = MediaQuery.of(context).size.width - 32;
    final boardSize = maxW.clamp(0.0, 420.0);
    final cellSize = (boardSize - padding * 2 - gap * 3) / 4;

    return Container(
      width: boardSize,
      height: boardSize,
      padding: const EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: _boardBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Stack(
        children: [
          // Empty cells
          for (int r = 0; r < 4; r++)
            for (int c = 0; c < 4; c++)
              Positioned(
                left: c * (cellSize + gap),
                top: r * (cellSize + gap),
                child: Container(
                  width: cellSize,
                  height: cellSize,
                  decoration: BoxDecoration(
                    color: _cellEmpty,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
          // Tiles
          for (int r = 0; r < 4; r++)
            for (int c = 0; c < 4; c++)
              if (game.board[r][c] != null)
                Positioned(
                  left: c * (cellSize + gap),
                  top: r * (cellSize + gap),
                  child: _AnimatedTile(
                    key: ValueKey(game.board[r][c]!.id),
                    tile: game.board[r][c]!,
                    size: cellSize,
                  ),
                ),
        ],
      ),
    );
  }
}

// ─── Animated Tile ────────────────────────────────────────────────────────────

class _AnimatedTile extends StatefulWidget {
  final Tile tile;
  final double size;
  const _AnimatedTile({super.key, required this.tile, required this.size});

  @override
  State<_AnimatedTile> createState() => _AnimatedTileState();
}

class _AnimatedTileState extends State<_AnimatedTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 180));
    if (widget.tile.isNew) {
      _scaleAnim = Tween(begin: 0.0, end: 1.0)
          .animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    } else if (widget.tile.isMerged) {
      _scaleAnim = TweenSequence([
        TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.2), weight: 1),
        TweenSequenceItem(tween: Tween(begin: 1.2, end: 1.0), weight: 1),
      ]).animate(_ctrl);
    } else {
      _scaleAnim = ConstantTween(1.0).animate(_ctrl);
    }
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.tile.value;
    return ScaleTransition(
      scale: _scaleAnim,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: tileColor(v),
          borderRadius: BorderRadius.circular(6),
          boxShadow: v >= 128
              ? [
                  BoxShadow(
                    color: tileColor(v).withOpacity(0.4),
                    blurRadius: 8,
                    spreadRadius: 1,
                  )
                ]
              : null,
        ),
        child: Center(
          child: Text(
            '$v',
            style: TextStyle(
              fontSize: tileFontSize(v),
              fontWeight: FontWeight.w900,
              color: tileFontColor(v),
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Overlay ──────────────────────────────────────────────────────────────────

class _Overlay extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _Overlay({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8F0).withOpacity(0.88),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            message,
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w900,
              color: Color(0xFF776E65),
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: onRetry,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF8F7A66),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Try Again',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

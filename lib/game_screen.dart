import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_window_close/flutter_window_close.dart';
import 'package:game_4096/game_state.dart';
import 'package:game_4096/tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    2048 => const Color(0xFF60c22e),
    4096 => const Color(0xFF00FF2e),
    _ => const Color(0xFF3C3A32),
  };
}

Color tileFontColor(int value) => value <= 4 ? const Color(0xFF776E65) : Colors.white;

double tileFontSize(int value) {
  if (value < 100) return 40;
  if (value < 1000) return 32;
  return 24;
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late GameState _game;
  late AnimationController _shakeCtrl;
  late Animation<double> _shakeAnim;
  late final AppLifecycleListener _lifecycleListener;
  int _bestScore = 0;
  bool _loaded = false;
  Offset _swipeDelta = Offset.zero;
  final SharedPreferencesAsync _asyncPrefs = SharedPreferencesAsync();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _loadPreviousGame();
    _lifecycleListener = AppLifecycleListener(
      onRestart: () {
        _loadPreviousGame();
      },
      onResume: () {
        _loadPreviousGame();
      },
      onDetach: () {
        _saveGame();
      },
      onHide: () {
        _saveGame();
      },
      onPause: () {
        _saveGame();
      },
    );
    FlutterWindowClose.setWindowShouldCloseHandler(() async {
      // required for linux
      _saveGame();
      return true;
    });
    _shakeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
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
    _lifecycleListener.dispose();
    super.dispose();
  }

  void _newGame() {
    setState(() {
      _game = GameState.newGame(bestScore: _bestScore);
    });
  }

  void _saveGame() {
    if (!_loaded) return; // nothing loaded yet; don't overwrite the saved game
    _asyncPrefs.setString('game', jsonEncode(_game.toJson()));
  }

  void _handleMove(String dir) {
    if (!_loaded) return;
    setState(() {
      final moved = _game.move(dir);
      if (!moved) _shakeCtrl.forward(from: 0);
      if (_game.bestScore > _bestScore) {
        _bestScore = _game.bestScore;
        _asyncPrefs.setInt('best_score', _bestScore);
      }
    });
  }

  void _loadPreviousGame() async {
    int bestScore = await _asyncPrefs.getInt('best_score') ?? 0;
    if (!mounted) return;
    setState(() {
      _bestScore = bestScore;
    });
    String? gameJson = await _asyncPrefs.getString('game');
    if (!mounted) return;
    setState(() {
      _game = gameJson != null ? GameState.fromJson(jsonDecode(gameJson)) : GameState.newGame();
      _loaded = true;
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
    if (!_loaded) {
      return const Scaffold(
        backgroundColor: _bgColor,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: _boardBg),
              SizedBox(height: 16),
              Text('Loading…', style: TextStyle(fontSize: 16, color: Color(0xFF776E65))),
            ],
          ),
        ),
      );
    }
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
                  color: const Color(0xFF776E65).withValues(alpha: 0.7),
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
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(color: const Color(0xFF8F7A66), borderRadius: BorderRadius.circular(6)),
                  child: const Text(
                    'New Game',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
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
    // Decide direction from the total displacement of the swipe, not the
    // release velocity: fingers often drift back slightly as they lift,
    // which can flip the velocity's sign and move the wrong way.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (_) => _swipeDelta = Offset.zero,
      onPanUpdate: (d) => _swipeDelta += d.delta,
      onPanEnd: (_) {
        final delta = _swipeDelta;
        _swipeDelta = Offset.zero;
        const minDistance = 20.0;
        if (delta.distance < minDistance) return;
        if (delta.dx.abs() > delta.dy.abs()) {
          _handleMove(delta.dx > 0 ? 'right' : 'left');
        } else {
          _handleMove(delta.dy > 0 ? 'down' : 'up');
        }
      },
      onPanCancel: () => _swipeDelta = Offset.zero,
      child: AnimatedBuilder(
        animation: _shakeAnim,
        builder: (context, child) => Transform.translate(offset: Offset(_shakeAnim.value, 0), child: child),
        child: Stack(
          alignment: Alignment.center,
          children: [
            _Board(game: _game),
            if (_game.gameOver) _Overlay(message: 'Game Over!', onRetry: _newGame),
            if (_game.gameWon) _Overlay(message: 'You Win! 🎉', onRetry: _newGame),
          ],
        ),
      ),
    );
  }

  Widget _buildHint() {
    return Text(
      (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android)
          ? 'Swipe to move tiles'
          : 'Use arrow keys to move tiles',
      style: TextStyle(fontSize: 13, color: const Color(0xFF776E65).withValues(alpha: 0.6)),
    );
  }
}

class _ScoreBox extends StatefulWidget {
  final String label;
  final int value;

  const _ScoreBox({required this.label, required this.value});

  @override
  State<_ScoreBox> createState() => _ScoreBoxState();
}

class _ScoreBoxState extends State<_ScoreBox> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scaleAnim;
  int _lastValue = 0;

  @override
  void initState() {
    super.initState();
    _lastValue = widget.value;
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 200));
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
        decoration: BoxDecoration(color: _boardBg, borderRadius: BorderRadius.circular(6)),
        child: Column(
          children: [
            Text(
              widget.label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFEEE4DA)),
            ),
            Text(
              '${widget.value}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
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
      decoration: BoxDecoration(color: _boardBg, borderRadius: BorderRadius.circular(8)),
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
                  decoration: BoxDecoration(color: _cellEmpty, borderRadius: BorderRadius.circular(6)),
                ),
              ),
          // Tiles
          for (int r = 0; r < 4; r++)
            for (int c = 0; c < 4; c++)
              if (game.board[r][c] != null)
                Positioned(
                  left: c * (cellSize + gap),
                  top: r * (cellSize + gap),
                  child: _AnimatedTile(key: ValueKey(game.board[r][c]!.id), tile: game.board[r][c]!, size: cellSize),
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

class _AnimatedTileState extends State<_AnimatedTile> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 180));
    if (widget.tile.isNew) {
      _scaleAnim = Tween(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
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
              ? [BoxShadow(color: tileColor(v).withValues(alpha: 0.4), blurRadius: 8, spreadRadius: 1)]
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
      padding: new EdgeInsets.all(10.0),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8F0).withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            message,
            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: Color(0xFF776E65)),
          ),
          const SizedBox(height: 20),
          FocusScope(
            autofocus: true,
            child: FocusableActionDetector(
              autofocus: true,
              mouseCursor: SystemMouseCursors.click,
              shortcuts: {
                SingleActivator(LogicalKeyboardKey.enter): const ActivateIntent(),
                SingleActivator(LogicalKeyboardKey.space): const ActivateIntent(),
              },
              actions: {
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (intent) => onRetry(),
                ),
              },
              child: GestureDetector(
                onTap: onRetry,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  decoration: BoxDecoration(color: const Color(0xFF8F7A66), borderRadius: BorderRadius.circular(8)),
                  child: const Text(
                    'Try Again',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

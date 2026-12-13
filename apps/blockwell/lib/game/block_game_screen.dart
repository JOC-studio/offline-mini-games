import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/prefs.dart';
import '../theme.dart';
import 'board_model.dart';
import 'pieces.dart';

class BlockGameScreen extends StatefulWidget {
  const BlockGameScreen({super.key, this.demo = false});

  final bool demo;

  @override
  State<BlockGameScreen> createState() => _BlockGameScreenState();
}

class _BlockGameScreenState extends State<BlockGameScreen> {
  final _board = BlockBoard();
  final _stackKey = GlobalKey();
  final _boardKey = GlobalKey();

  List<Piece?> _tray = [];
  int _score = 0;
  int _best = 0;
  bool _gameOver = false;
  bool _haptics = true;

  // Layout, set every build from LayoutBuilder.
  double _cell = 0;
  double _boardSize = 0;

  // Drag state.
  int? _dragIndex;
  Offset? _dragGlobal;
  int _previewRow = 0;
  int _previewCol = 0;
  bool _previewShow = false;
  bool _previewValid = false;

  @override
  void initState() {
    super.initState();
    _refillTray();
    if (widget.demo) _seedDemo();
    _load();
  }

  void _seedDemo() {
    const b = AppColors.blocks;
    final cells = <List<int>>[
      [9, 0], [9, 1], [9, 2], [8, 0], [8, 1],
      [9, 4], [9, 5], [8, 5],
      [7, 7], [7, 8], [7, 9], [8, 9],
      [5, 2], [5, 3], [6, 2], [6, 3],
      [3, 6], [4, 6], [4, 7],
      [0, 9], [1, 9],
    ];
    for (var i = 0; i < cells.length; i++) {
      _board.grid[cells[i][0]][cells[i][1]] = b[i % b.length];
    }
    _score = 1280;
  }

  Future<void> _load() async {
    final best = await Prefs.getBest();
    final haptics = await Prefs.getHaptics();
    if (!mounted) return;
    setState(() {
      _best = best;
      _haptics = haptics;
    });
  }

  void _buzz([bool strong = false]) {
    if (!_haptics) return;
    strong ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
  }

  void _refillTray() {
    _tray = [randomPiece(), randomPiece(), randomPiece()];
  }

  bool _anyMovePossible() {
    for (final p in _tray) {
      if (p != null && _board.canPlaceAnywhere(p)) return true;
    }
    return false;
  }

  void _newGame() {
    setState(() {
      _board.clear();
      _score = 0;
      _gameOver = false;
      _refillTray();
      _dragIndex = null;
      _previewShow = false;
    });
  }

  // ---- Drag handling ----

  Offset _pieceTopLeftGlobal(Piece p, Offset finger) {
    final w = p.cols * _cell;
    final h = p.rows * _cell;
    // Center horizontally on the finger, lift the piece above it for visibility.
    return finger + Offset(-w / 2, -h - _cell * 1.0);
  }

  void _computePreview(Piece p) {
    final boardCtx = _boardKey.currentContext;
    if (_dragGlobal == null || boardCtx == null || _cell <= 0) {
      _previewShow = false;
      return;
    }
    final boardBox = boardCtx.findRenderObject() as RenderBox;
    final local = boardBox.globalToLocal(_pieceTopLeftGlobal(p, _dragGlobal!));
    final col = (local.dx / _cell).round();
    final row = (local.dy / _cell).round();
    final over = local.dx > -_cell &&
        local.dx < _boardSize &&
        local.dy > -_cell * 1.5 &&
        local.dy < _boardSize;
    _previewRow = row;
    _previewCol = col;
    _previewShow = over;
    _previewValid = over && _board.canPlace(p, row, col);
  }

  void _onDragStart(int index, DragStartDetails d) {
    final p = _tray[index];
    if (p == null || _gameOver) return;
    setState(() {
      _dragIndex = index;
      _dragGlobal = d.globalPosition;
      _computePreview(p);
    });
  }

  void _onDragUpdate(int index, DragUpdateDetails d) {
    if (_dragIndex != index) return;
    final p = _tray[index];
    if (p == null) return;
    setState(() {
      _dragGlobal = d.globalPosition;
      _computePreview(p);
    });
  }

  void _onDragEnd(int index) {
    if (_dragIndex != index) return;
    final p = _tray[index];
    if (p != null && _previewShow && _previewValid) {
      _placePiece(p, _previewRow, _previewCol, index);
    }
    setState(() {
      _dragIndex = null;
      _dragGlobal = null;
      _previewShow = false;
    });
  }

  Future<void> _placePiece(Piece p, int row, int col, int index) async {
    _board.place(p, row, col);
    var gained = p.cells.length;
    final lines = _board.clearLines();
    if (lines > 0) {
      // Line points + escalating combo bonus.
      gained += lines * 10 + (lines - 1) * 10;
      _buzz(true);
    } else {
      _buzz(false);
    }
    _score += gained;
    _tray[index] = null;

    if (_tray.every((e) => e == null)) {
      _refillTray();
    }

    final best = await Prefs.submitScore(_score);
    final over = !_anyMovePossible();
    if (!mounted) return;
    setState(() {
      _best = best;
      _gameOver = over;
    });
  }

  // ---- UI ----

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          key: _stackKey,
          children: [
            Column(
              children: [
                _header(),
                const SizedBox(height: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: LayoutBuilder(
                      builder: (ctx, cons) {
                        final s = min(cons.maxWidth, cons.maxHeight);
                        _boardSize = s;
                        final cell = s / BlockBoard.size;
                        if ((_cell - cell).abs() > 0.01) {
                          // First layout pass: the tray below sizes itself from
                          // _cell, so schedule one rebuild once it is known.
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) setState(() {});
                          });
                        }
                        _cell = cell;
                        return Center(
                          child: SizedBox(
                            width: s,
                            height: s,
                            child: CustomPaint(
                              key: _boardKey,
                              painter: _BoardPainter(
                                grid: _board.grid,
                                cell: _cell,
                                previewCells: _previewShow
                                    ? _tray[_dragIndex!]!
                                        .cells
                                        .map((c) => [
                                              _previewRow + c[0],
                                              _previewCol + c[1]
                                            ])
                                        .toList()
                                    : null,
                                previewValid: _previewValid,
                                previewColor: _dragIndex != null
                                    ? _tray[_dragIndex!]!.color
                                    : AppColors.accent,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _tray_(),
                const SizedBox(height: 18),
              ],
            ),
            if (_dragIndex != null && _dragGlobal != null) _floatingPiece(),
            if (_gameOver) _gameOverOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded,
                color: AppColors.textSecondary),
            onPressed: () => Navigator.pop(context),
          ),
          const Spacer(),
          _stat('SCORE', _score),
          const SizedBox(width: 12),
          _stat('BEST', _best),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.refresh_rounded,
                color: AppColors.textSecondary),
            onPressed: _newGame,
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, int value) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: AppColors.textSecondary)),
        Text('$value',
            style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary)),
      ],
    );
  }

  Widget _tray_() {
    final trayCell = _cell * 0.52;
    return SizedBox(
      height: trayCell * 3.4,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(3, (i) {
          final p = _tray[i];
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (d) => _onDragStart(i, d),
              onPanUpdate: (d) => _onDragUpdate(i, d),
              onPanEnd: (_) => _onDragEnd(i),
              onPanCancel: () => _onDragEnd(i),
              child: Center(
                child: (p == null || _dragIndex == i)
                    ? const SizedBox.shrink()
                    : CustomPaint(
                        size: Size(p.cols * trayCell, p.rows * trayCell),
                        painter: _PiecePainter(p, trayCell, 1),
                      ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _floatingPiece() {
    final p = _tray[_dragIndex!];
    if (p == null) return const SizedBox.shrink();
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null) return const SizedBox.shrink();
    final topLeft = stackBox.globalToLocal(_pieceTopLeftGlobal(p, _dragGlobal!));
    return Positioned(
      left: topLeft.dx,
      top: topLeft.dy,
      child: IgnorePointer(
        child: CustomPaint(
          size: Size(p.cols * _cell, p.rows * _cell),
          painter: _PiecePainter(p, _cell, 0.92),
        ),
      ),
    );
  }

  Widget _gameOverOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.45),
        alignment: Alignment.center,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 40),
          padding: const EdgeInsets.fromLTRB(28, 30, 28, 24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('No moves left',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _stat('SCORE', _score),
                  const SizedBox(width: 28),
                  _stat('BEST', _best),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _newGame,
                  child: const Text('Play again',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Home',
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---- Painters ----

void _drawBlock(Canvas canvas, Rect cell, Color color, double size,
    {double opacity = 1}) {
  final r = cell.deflate(size * 0.06);
  final radius = Radius.circular(size * 0.18);
  final base = Paint()..color = color.withValues(alpha: opacity);
  canvas.drawRRect(RRect.fromRectAndRadius(r, radius), base);
  // top glossy highlight
  final hl = Paint()..color = Colors.white.withValues(alpha: 0.22 * opacity);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
        Rect.fromLTWH(r.left, r.top, r.width, r.height * 0.34), radius),
    hl,
  );
  // bottom shade
  final sh = Paint()..color = Colors.black.withValues(alpha: 0.10 * opacity);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
        Rect.fromLTWH(r.left, r.bottom - r.height * 0.24, r.width,
            r.height * 0.24),
        radius),
    sh,
  );
}

class _BoardPainter extends CustomPainter {
  final List<List<Color?>> grid;
  final double cell;
  final List<List<int>>? previewCells;
  final bool previewValid;
  final Color previewColor;

  _BoardPainter({
    required this.grid,
    required this.cell,
    required this.previewCells,
    required this.previewValid,
    required this.previewColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = AppColors.boardBg;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Offset.zero & size, Radius.circular(cell * 0.28)),
      bg,
    );

    for (var r = 0; r < BlockBoard.size; r++) {
      for (var c = 0; c < BlockBoard.size; c++) {
        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
        final color = grid[r][c];
        if (color == null) {
          final slot = Paint()..color = AppColors.slotEmpty;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
                rect.deflate(cell * 0.06), Radius.circular(cell * 0.18)),
            slot,
          );
        } else {
          _drawBlock(canvas, rect, color, cell);
        }
      }
    }

    final preview = previewCells;
    if (preview != null) {
      for (final pc in preview) {
        final r = pc[0], c = pc[1];
        if (r < 0 || r >= BlockBoard.size || c < 0 || c >= BlockBoard.size) {
          continue;
        }
        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
        final color = previewValid ? previewColor : const Color(0xFFD9534F);
        _drawBlock(canvas, rect, color, cell, opacity: 0.45);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BoardPainter old) => true;
}

class _PiecePainter extends CustomPainter {
  final Piece piece;
  final double cell;
  final double opacity;

  _PiecePainter(this.piece, this.cell, this.opacity);

  @override
  void paint(Canvas canvas, Size size) {
    for (final c in piece.cells) {
      final rect = Rect.fromLTWH(c[1] * cell, c[0] * cell, cell, cell);
      _drawBlock(canvas, rect, piece.color, cell, opacity: opacity);
    }
  }

  @override
  bool shouldRepaint(covariant _PiecePainter old) =>
      old.piece != piece || old.opacity != opacity || old.cell != cell;
}

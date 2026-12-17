import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/bubble_double_tap_action.dart';
import '../core/debug_bubble_controller.dart';
import 'terminal_bug_icon.dart';

/// Floating draggable debug bubble widget per UI_UX_SPEC.md §1.
class FloatingBubble extends StatefulWidget {
  const FloatingBubble({super.key, required this.controller});

  /// The active controller providing state, configuration, and actions.
  final DebugBubbleController controller;

  @override
  State<FloatingBubble> createState() => _FloatingBubbleState();
}

class _FloatingBubbleState extends State<FloatingBubble> {
  static const double _bubbleSize = 56.0;
  static const double _margin = 8.0;

  bool _isInitialized = false;
  bool _isDockedOnRight = true;
  bool _showClearMenu = false;
  double _fractionalY = 0.5;
  Offset? _dragPosition;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      final alignment = widget.controller.config.initialBubbleAlignment;
      _isDockedOnRight = alignment.x >= 0;
      // Map alignment y (-1.0 to 1.0) to fractional 0.0 to 1.0
      _fractionalY = ((alignment.y + 1.0) / 2.0).clamp(0.0, 1.0);
      _isInitialized = true;
    }
  }

  @override
  void didUpdateWidget(FloatingBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller && _showClearMenu) {
      _showClearMenu = false;
    }
  }

  void _onPanStart(DragStartDetails details) {
    if (_showClearMenu) {
      setState(() => _showClearMenu = false);
    }
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      _dragPosition = renderBox.localToGlobal(Offset.zero);
    }
  }

  void _handleDoubleTap() {
    final config = widget.controller.config;
    switch (config.doubleTapAction) {
      case BubbleDoubleTapAction.none:
        return;
      case BubbleDoubleTapAction.showClearMenu:
        setState(() => _showClearMenu = !_showClearMenu);
      case BubbleDoubleTapAction.clearAll:
        widget.controller.clear();
      case BubbleDoubleTapAction.clearErrors:
        widget.controller.clearErrors();
      case BubbleDoubleTapAction.clearLogsOnly:
        widget.controller.clearLogsOnly();
      case BubbleDoubleTapAction.markAllErrorsRead:
        widget.controller.markAllErrorsAsRead();
      case BubbleDoubleTapAction.custom:
        config.onBubbleDoubleTap?.call();
    }
  }

  void _onPanUpdate(
    DragUpdateDetails details,
    EdgeInsets padding,
    EdgeInsets insets,
    Size screenSize,
  ) {
    final current =
        _dragPosition ?? _calculateRestingPosition(padding, insets, screenSize);
    final minY = padding.top + _margin;
    final maxY =
        screenSize.height -
        padding.bottom -
        insets.bottom -
        _bubbleSize -
        _margin;
    final minX = padding.left + _margin;
    final maxX = screenSize.width - padding.right - _bubbleSize - _margin;

    final newX = (current.dx + details.delta.dx).clamp(
      minX,
      maxX > minX ? maxX : minX,
    );
    final newY = (current.dy + details.delta.dy).clamp(
      minY,
      maxY > minY ? maxY : minY,
    );

    setState(() {
      _dragPosition = Offset(newX, newY);
    });
  }

  void _onPanEnd(
    DragEndDetails details,
    EdgeInsets padding,
    EdgeInsets insets,
    Size screenSize,
  ) {
    if (_dragPosition != null) {
      final centerX = _dragPosition!.dx + (_bubbleSize / 2);
      final isRight = centerX >= (screenSize.width / 2);

      final minY = padding.top + _margin;
      final maxY =
          screenSize.height -
          padding.bottom -
          insets.bottom -
          _bubbleSize -
          _margin;
      final availableHeight = (maxY - minY) > 0 ? (maxY - minY) : 1.0;
      final relativeY = (_dragPosition!.dy - minY) / availableHeight;

      setState(() {
        _isDockedOnRight = isRight;
        _fractionalY = relativeY.clamp(0.0, 1.0);
        _dragPosition = null;
      });
    }
  }

  Offset _calculateRestingPosition(
    EdgeInsets padding,
    EdgeInsets insets,
    Size screenSize,
  ) {
    final minY = padding.top + _margin;
    final maxY =
        screenSize.height -
        padding.bottom -
        insets.bottom -
        _bubbleSize -
        _margin;
    final effectiveMaxY = maxY > minY ? maxY : minY;
    final y = minY + (_fractionalY * (effectiveMaxY - minY));

    final x = _isDockedOnRight
        ? (screenSize.width - padding.right - _bubbleSize - _margin)
        : (padding.left + _margin);

    return Offset(x, y);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final screenSize = MediaQuery.sizeOf(context);
        final padding = MediaQuery.paddingOf(context);
        final insets = MediaQuery.viewInsetsOf(context);

        final position =
            _dragPosition ??
            _calculateRestingPosition(padding, insets, screenSize);
        final theme = widget.controller.config.theme;
        final bubbleColor = theme.bubbleColor ?? const Color(0xFF212121);
        final iconColor = theme.bubbleIconColor ?? Colors.white;
        final unreadErrorCount = widget.controller.unreadErrorCount;
        final doubleTapAction = widget.controller.config.doubleTapAction;

        final semanticLabel = unreadErrorCount > 0
            ? 'Open debug dashboard, $unreadErrorCount unread errors'
            : 'Open debug dashboard';

        final bubbleChild = Semantics(
          button: true,
          label: semanticLabel,
          child: GestureDetector(
            onTap: () {
              if (_showClearMenu) {
                setState(() => _showClearMenu = false);
                return;
              }
              widget.controller.openDashboard();
            },
            onDoubleTap: doubleTapAction == BubbleDoubleTapAction.none
                ? null
                : _handleDoubleTap,
            onPanStart: _onPanStart,
            onPanUpdate: (d) => _onPanUpdate(d, padding, insets, screenSize),
            onPanEnd: (d) => _onPanEnd(d, padding, insets, screenSize),
            behavior: HitTestBehavior.opaque,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: _bubbleSize,
                  height: _bubbleSize,
                  decoration: BoxDecoration(
                    color: bubbleColor,
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: TerminalBugIcon(color: iconColor, size: 38),
                  ),
                ),
                if (unreadErrorCount > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 20,
                        minHeight: 20,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Center(
                        child: Text(
                          unreadErrorCount > 99 ? '99+' : '$unreadErrorCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );

        final positionedBubble = Positioned(
          left: position.dx,
          top: position.dy,
          child: bubbleChild,
        );

        if (!_showClearMenu) {
          return positionedBubble;
        }

        return Positioned.fill(
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => setState(() => _showClearMenu = false),
                  behavior: HitTestBehavior.opaque,
                  child: const ColoredBox(color: Color(0x26000000)),
                ),
              ),
              positionedBubble,
              _buildClearMenu(
                context: context,
                bubblePosition: position,
                padding: padding,
                insets: insets,
                screenSize: screenSize,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildClearMenu({
    required BuildContext context,
    required Offset bubblePosition,
    required EdgeInsets padding,
    required EdgeInsets insets,
    required Size screenSize,
  }) {
    final availableWidth = math.max(
      0.0,
      screenSize.width - padding.horizontal - (_margin * 2),
    );
    final menuWidth = math.min(210.0, availableWidth);
    final minX = padding.left + _margin;
    final maxX = math.max(
      minX,
      screenSize.width - padding.right - _margin - menuWidth,
    );
    final preferredLeft = _isDockedOnRight
        ? (bubblePosition.dx + _bubbleSize - menuWidth)
        : bubblePosition.dx;
    final left = preferredLeft.clamp(minX, maxX);

    final minY = padding.top + _margin;
    final bottomLimit =
        screenSize.height - padding.bottom - insets.bottom - _margin;
    final availableHeight = math.max(80.0, bottomLimit - minY);
    const estimatedMenuHeight = 192.0;
    final showAbove =
        (bubblePosition.dy + _bubbleSize + 8 + estimatedMenuHeight) >
            bottomLimit &&
        (bubblePosition.dy - minY) >= (bottomLimit - bubblePosition.dy);

    final double top;
    if (showAbove) {
      top = math.max(minY, bubblePosition.dy - estimatedMenuHeight - 8);
    } else {
      final maxTop = math.max(minY, bottomLimit - estimatedMenuHeight);
      top = (bubblePosition.dy + _bubbleSize + 8).clamp(minY, maxTop);
    }

    final colorScheme = Theme.of(context).colorScheme;

    return Positioned(
      left: left,
      top: top,
      width: menuWidth,
      child: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(12),
        color: colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: availableHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ClearMenuItem(
                  icon: Icons.mark_email_read_outlined,
                  label: 'Mark Errors Read',
                  onTap: () {
                    widget.controller.markAllErrorsAsRead();
                    setState(() => _showClearMenu = false);
                  },
                ),
                _ClearMenuItem(
                  icon: Icons.error_outline,
                  label: 'Clear Errors Only',
                  onTap: () {
                    widget.controller.clearErrors();
                    setState(() => _showClearMenu = false);
                  },
                ),
                _ClearMenuItem(
                  icon: Icons.notes_outlined,
                  label: 'Clear Logs Only',
                  onTap: () {
                    widget.controller.clearLogsOnly();
                    setState(() => _showClearMenu = false);
                  },
                ),
                _ClearMenuItem(
                  icon: Icons.delete_sweep_outlined,
                  label: 'Clear All Logs',
                  isDestructive: true,
                  onTap: () {
                    widget.controller.clear();
                    setState(() => _showClearMenu = false);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ClearMenuItem extends StatelessWidget {
  const _ClearMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.onSurface;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 13, color: color),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

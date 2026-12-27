import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../options/auto_scroll_options.dart';

/// Manages auto-scrolling during drag selection
class AutoScrollManager {
  AutoScrollManager({
    required this.scrollController,
    required this.config,
  });

  final ScrollController scrollController;
  final SelectionAutoScrollOptions config;

  VoidCallback? onScrollUpdate;

  Ticker? _ticker;
  Duration? _lastTick;
  AxisDirection? _direction;
  double _speed = 0.0;
  Offset? _dragStart;

  bool get isScrolling =>
      _ticker?.isActive == true && _direction != null && _speed > 0;

  Size? getViewportSize() => _viewportBox()?.size;

  RenderBox? _viewportBox() {
    if (!scrollController.hasClients) return null;
    final context = scrollController.position.context.storageContext;
    return context.findRenderObject() as RenderBox?;
  }

  /// Start auto-scroll session for drag operation
  void startDragAutoScroll() {
    _ticker?.dispose();
    _lastTick = null;
    _dragStart = null;
    _ticker = Ticker(_performScroll)..start();
  }

  /// Update scroll parameters during drag
  void updateScrollParams(AxisDirection? direction, double speed) {
    _direction = direction;
    _speed = speed;
  }

  /// Handle drag update and determine scroll parameters
  void handleDragUpdate(Offset globalPosition, Size viewportSize) {
    if (!scrollController.hasClients) return;
    final box = _viewportBox();
    final local = box?.globalToLocal(globalPosition) ?? globalPosition;
    // Where the finger first moved is where the hold began.
    _dragStart ??= local;

    final axis = scrollController.position.axis;
    final direction = _calculateScrollDirection(local, viewportSize, axis);
    final speed = _calculateScrollSpeed(local, viewportSize, direction, axis);

    updateScrollParams(direction, speed);
  }

  /// Stop auto-scroll session
  void stopDragAutoScroll() {
    _ticker?.dispose();
    _ticker = null;
    _lastTick = null;
    _dragStart = null;
    _direction = null;
    _speed = 0.0;
  }

  void _performScroll(Duration elapsed) {
    // Move by the time since the last frame, so 60 Hz and 120 Hz screens
    // scroll at the same speed.
    final seconds = switch (_lastTick) {
      final last? => (elapsed - last).inMicroseconds / 1e6,
      null => 1 / 60,
    };
    _lastTick = elapsed;
    if (_direction == null || _speed <= 0) return;

    if (!scrollController.hasClients) {
      stopDragAutoScroll();
      return;
    }

    final increment = _speed * seconds.clamp(0.0, 0.05);
    final currentOffset = scrollController.offset;
    final maxOffset = scrollController.position.maxScrollExtent;
    final minOffset = scrollController.position.minScrollExtent;

    final newOffset = switch (_direction!) {
      AxisDirection.up || AxisDirection.left =>
        (currentOffset - increment).clamp(minOffset, maxOffset),
      AxisDirection.down || AxisDirection.right =>
        (currentOffset + increment).clamp(minOffset, maxOffset),
    };

    if (newOffset != currentOffset) {
      scrollController.jumpTo(newOffset);
      onScrollUpdate?.call();
    } else {
      updateScrollParams(null, 0.0);
    }
  }

  double _edgeOf(double size) =>
      config.edgeThreshold.clamp(0.0, size * config.maxEdgeFraction);

  AxisDirection? _calculateScrollDirection(
    Offset position,
    Size viewportSize,
    Axis axis,
  ) {
    final (along, size) = _along(position, viewportSize, axis);
    final edge = _edgeOf(size);

    return switch (along) {
      _ when along <= edge =>
        axis == Axis.vertical ? AxisDirection.up : AxisDirection.left,
      _ when along >= size - edge =>
        axis == Axis.vertical ? AxisDirection.down : AxisDirection.right,
      _ => null,
    };
  }

  (double, double) _along(Offset position, Size viewportSize, Axis axis) =>
      switch (axis) {
        Axis.vertical => (position.dy, viewportSize.height),
        Axis.horizontal => (position.dx, viewportSize.width),
      };

  /// Inside the edge band the speed rises towards the edge, and it also grows
  /// with how far the finger has travelled from where the hold began, so a
  /// long drag scrolls faster than a short one.
  double _calculateScrollSpeed(
    Offset position,
    Size viewportSize,
    AxisDirection? direction,
    Axis axis,
  ) {
    if (direction == null) return 0.0;

    final (along, size) = _along(position, viewportSize, axis);
    final edge = _edgeOf(size);
    final start = switch (_dragStart) {
      final s? => _along(s, viewportSize, axis).$1,
      null => along,
    };

    final (distanceFromEdge, travelled) = switch (direction) {
      AxisDirection.up || AxisDirection.left => (along, start - along),
      AxisDirection.down || AxisDirection.right => (
        size - along,
        along - start,
      ),
    };

    final proximity = edge <= 0
        ? 1.0
        : ((edge - distanceFromEdge) / edge).clamp(0.0, 1.0);
    final edgeFactor = 0.4 + 0.6 * config.speedCurve.transform(proximity);
    final travelFactor =
        1.0 + travelled.clamp(0.0, double.infinity) / config.travelPerStep;

    return (config.scrollSpeed * edgeFactor * travelFactor).clamp(
      0.0,
      config.maxScrollSpeed,
    );
  }

  void dispose() {
    stopDragAutoScroll();
  }
}

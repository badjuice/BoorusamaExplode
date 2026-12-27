import 'package:flutter/animation.dart';

/// Configuration for auto-scroll behavior during drag selection
class SelectionAutoScrollOptions {
  const SelectionAutoScrollOptions({
    this.edgeThreshold = 120,
    this.maxEdgeFraction = 0.2,
    this.scrollSpeed = 400,
    this.maxScrollSpeed = 5000,
    this.travelPerStep = 120,
    this.speedCurve = Curves.easeIn,
  });

  /// Distance from viewport edge to trigger auto-scroll
  final double edgeThreshold;

  /// Largest share of the viewport the edge band may take
  final double maxEdgeFraction;

  /// Base scroll speed in pixels per second
  final double scrollSpeed;

  /// Upper limit for the scroll speed in pixels per second
  final double maxScrollSpeed;

  /// Each this many pixels the finger travels from where the hold began add
  /// one more base speed
  final double travelPerStep;

  /// Curve applied to proximity-based speed calculation
  final Curve speedCurve;

  SelectionAutoScrollOptions copyWith({
    double? edgeThreshold,
    double? maxEdgeFraction,
    double? scrollSpeed,
    double? maxScrollSpeed,
    double? travelPerStep,
    Curve? speedCurve,
  }) {
    return SelectionAutoScrollOptions(
      edgeThreshold: edgeThreshold ?? this.edgeThreshold,
      maxEdgeFraction: maxEdgeFraction ?? this.maxEdgeFraction,
      scrollSpeed: scrollSpeed ?? this.scrollSpeed,
      maxScrollSpeed: maxScrollSpeed ?? this.maxScrollSpeed,
      travelPerStep: travelPerStep ?? this.travelPerStep,
      speedCurve: speedCurve ?? this.speedCurve,
    );
  }
}

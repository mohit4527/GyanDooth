import 'package:flutter/material.dart';

/// Represents a single point in a whiteboard stroke
class WhiteboardPoint {
  final double x;
  final double y;
  final double? pressure;
  final DateTime timestamp;

  const WhiteboardPoint({
    required this.x,
    required this.y,
    this.pressure,
    required this.timestamp,
  });

  /// Convert to Flutter Offset
  Offset toOffset() => Offset(x, y);

  /// Convert to JSON for transmission
  Map<String, dynamic> toJson() => {
    'x': x,
    'y': y,
    'pressure': pressure,
    'timestamp': timestamp.millisecondsSinceEpoch,
  };

  /// Create from JSON
  factory WhiteboardPoint.fromJson(Map<String, dynamic> json) =>
      WhiteboardPoint(
        x: json['x']?.toDouble() ?? 0.0,
        y: json['y']?.toDouble() ?? 0.0,
        pressure: json['pressure']?.toDouble(),
        timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp'] ?? 0),
      );

  /// Create from Flutter Offset
  factory WhiteboardPoint.fromOffset(Offset offset, {double? pressure}) =>
      WhiteboardPoint(
        x: offset.dx,
        y: offset.dy,
        pressure: pressure,
        timestamp: DateTime.now(),
      );

  @override
  String toString() => 'WhiteboardPoint(x: $x, y: $y, pressure: $pressure)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WhiteboardPoint &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y &&
          pressure == other.pressure;

  @override
  int get hashCode => x.hashCode ^ y.hashCode ^ pressure.hashCode;
}

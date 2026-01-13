import 'package:flutter/material.dart';
import 'whiteboard_point.dart';

/// Drawing tool types for whiteboard
enum WhiteboardTool { pen, eraser, highlighter, line, rectangle, circle, arrow }

/// Represents a complete drawing stroke on the whiteboard
class WhiteboardStroke {
  final String strokeId;
  final String userId;
  final List<WhiteboardPoint> points;
  final Color color;
  final double strokeWidth;
  final WhiteboardTool tool;
  final DateTime startTime;
  final DateTime? endTime;
  final bool isComplete;

  const WhiteboardStroke({
    required this.strokeId,
    required this.userId,
    required this.points,
    required this.color,
    required this.strokeWidth,
    required this.tool,
    required this.startTime,
    this.endTime,
    this.isComplete = false,
  });

  /// Create a new stroke with updated points
  WhiteboardStroke copyWith({
    String? strokeId,
    String? userId,
    List<WhiteboardPoint>? points,
    Color? color,
    double? strokeWidth,
    WhiteboardTool? tool,
    DateTime? startTime,
    DateTime? endTime,
    bool? isComplete,
  }) {
    return WhiteboardStroke(
      strokeId: strokeId ?? this.strokeId,
      userId: userId ?? this.userId,
      points: points ?? this.points,
      color: color ?? this.color,
      strokeWidth: strokeWidth ?? this.strokeWidth,
      tool: tool ?? this.tool,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isComplete: isComplete ?? this.isComplete,
    );
  }

  /// Add point to stroke
  WhiteboardStroke addPoint(WhiteboardPoint point) {
    return copyWith(points: [...points, point]);
  }

  /// Mark stroke as complete
  WhiteboardStroke complete() {
    return copyWith(isComplete: true, endTime: DateTime.now());
  }

  /// Convert to JSON for transmission
  Map<String, dynamic> toJson() => {
    'strokeId': strokeId,
    'userId': userId,
    'points': points.map((p) => p.toJson()).toList(),
    'color': color.value,
    'strokeWidth': strokeWidth,
    'tool': tool.name,
    'startTime': startTime.millisecondsSinceEpoch,
    'endTime': endTime?.millisecondsSinceEpoch,
    'isComplete': isComplete,
  };

  /// Create from JSON
  factory WhiteboardStroke.fromJson(Map<String, dynamic> json) =>
      WhiteboardStroke(
        strokeId: json['strokeId'] ?? '',
        userId: json['userId'] ?? '',
        points: (json['points'] as List? ?? [])
            .map((p) => WhiteboardPoint.fromJson(p))
            .toList(),
        color: Color(json['color'] ?? 0xFF000000),
        strokeWidth: json['strokeWidth']?.toDouble() ?? 2.0,
        tool: WhiteboardTool.values.firstWhere(
          (t) => t.name == json['tool'],
          orElse: () => WhiteboardTool.pen,
        ),
        startTime: DateTime.fromMillisecondsSinceEpoch(json['startTime'] ?? 0),
        endTime: json['endTime'] != null
            ? DateTime.fromMillisecondsSinceEpoch(json['endTime'])
            : null,
        isComplete: json['isComplete'] ?? false,
      );

  /// Generate unique stroke ID
  static String generateStrokeId(String userId) {
    return '${userId}_${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecond}';
  }

  /// Convert to Flutter Path for drawing
  Path toPath() {
    if (points.isEmpty) return Path();

    final path = Path();
    path.moveTo(points.first.x, points.first.y);

    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].x, points[i].y);
    }

    return path;
  }

  /// Get Paint object for this stroke
  Paint toPaint() {
    return Paint()
      ..color = tool == WhiteboardTool.eraser
          ? Colors.white
          : (tool == WhiteboardTool.highlighter
                ? color.withOpacity(0.5)
                : color)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..blendMode = tool == WhiteboardTool.eraser
          ? BlendMode.clear
          : BlendMode.srcOver;
  }

  @override
  String toString() =>
      'WhiteboardStroke(id: $strokeId, points: ${points.length}, tool: $tool)';
}

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/enums.dart';

/// Represents a single drawing stroke or shape on the whiteboard.
class DrawingStroke {
  final String id;
  final List<Offset> points;
  final Color color;
  final double strokeWidth;
  final DrawingTool tool;
  final String? text;
  final Offset? textPosition;
  final String userId;
  final DateTime timestamp;
  final int chunkIndex;
  final int totalChunks;
  final Offset? startPoint; // For shapes
  final Offset? endPoint; // For shapes

  DrawingStroke({
    required this.id,
    required this.points,
    required this.color,
    required this.strokeWidth,
    required this.tool,
    this.text,
    this.textPosition,
    required this.userId,
    required this.timestamp,
    this.chunkIndex = 0,
    this.totalChunks = 1,
    this.startPoint,
    this.endPoint,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'points': points.map((p) => {'x': p.dx, 'y': p.dy}).toList(),
    'color': color.value,
    'strokeWidth': strokeWidth,
    'tool': tool.name,
    'text': text,
    'textPosition': textPosition != null
        ? {'x': textPosition!.dx, 'y': textPosition!.dy}
        : null,
    'userId': userId,
    'timestamp': timestamp.millisecondsSinceEpoch,
    'chunkIndex': chunkIndex,
    'totalChunks': totalChunks,
    'startPoint': startPoint != null
        ? {'x': startPoint!.dx, 'y': startPoint!.dy}
        : null,
    'endPoint': endPoint != null
        ? {'x': endPoint!.dx, 'y': endPoint!.dy}
        : null,
  };

  factory DrawingStroke.fromJson(Map<String, dynamic> json) => DrawingStroke(
    id: json['id'],
    points: (json['points'] as List)
        .map((p) => Offset(p['x'].toDouble(), p['y'].toDouble()))
        .toList(),
    color: Color(json['color']),
    strokeWidth: json['strokeWidth'].toDouble(),
    tool: DrawingTool.values.firstWhere((e) => e.name == json['tool']),
    text: json['text'],
    textPosition: json['textPosition'] != null
        ? Offset(
            json['textPosition']['x'].toDouble(),
            json['textPosition']['y'].toDouble(),
          )
        : null,
    userId: json['userId'],
    timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp']),
    chunkIndex: json['chunkIndex'] ?? 0,
    totalChunks: json['totalChunks'] ?? 1,
    startPoint: json['startPoint'] != null
        ? Offset(
            json['startPoint']['x'].toDouble(),
            json['startPoint']['y'].toDouble(),
          )
        : null,
    endPoint: json['endPoint'] != null
        ? Offset(
            json['endPoint']['x'].toDouble(),
            json['endPoint']['y'].toDouble(),
          )
        : null,
  );

  /// Break long strokes into smaller chunks for network transfer
  List<DrawingStroke> createChunks({int maxPointsPerChunk = 15}) {
    if (points.length <= maxPointsPerChunk) return [this];

    final total = (points.length / maxPointsPerChunk).ceil();
    final List<DrawingStroke> chunks = [];

    for (int i = 0; i < total; i++) {
      final start = i * maxPointsPerChunk;
      final end = math.min(start + maxPointsPerChunk, points.length);
      if (end - start < 2 && i > 0) continue; // skip tiny trailing chunk

      chunks.add(
        DrawingStroke(
          id: id,
          points: points.sublist(start, end),
          color: color,
          strokeWidth: strokeWidth,
          tool: tool,
          text: text,
          textPosition: textPosition,
          userId: userId,
          timestamp: timestamp,
          chunkIndex: i,
          totalChunks: total,
          startPoint: startPoint,
          endPoint: endPoint,
        ),
      );
    }
    return chunks;
  }
}

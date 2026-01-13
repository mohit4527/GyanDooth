import 'package:flutter/material.dart';
import '../data/models/whiteboard_stroke.dart';

/// Custom painter for rendering whiteboard content
class WhiteboardPainter extends CustomPainter {
  final List<WhiteboardStroke> strokes;
  final WhiteboardStroke? currentStroke;
  final Color backgroundColor;
  final bool showGrid;

  WhiteboardPainter({
    required this.strokes,
    this.currentStroke,
    this.backgroundColor = Colors.white,
    this.showGrid = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = backgroundColor,
    );

    // Draw grid if enabled
    if (showGrid) {
      _drawGrid(canvas, size);
    }

    // Draw all completed strokes
    for (final stroke in strokes) {
      _drawStroke(canvas, stroke);
    }

    // Draw current stroke being drawn
    if (currentStroke != null && currentStroke!.points.isNotEmpty) {
      _drawStroke(canvas, currentStroke!);
    }
  }

  /// Draw individual stroke
  void _drawStroke(Canvas canvas, WhiteboardStroke stroke) {
    if (stroke.points.isEmpty) return;

    final paint = stroke.toPaint();
    
    switch (stroke.tool) {
      case WhiteboardTool.pen:
      case WhiteboardTool.highlighter:
        _drawPenStroke(canvas, stroke, paint);
        break;
      case WhiteboardTool.eraser:
        _drawEraserStroke(canvas, stroke, paint);
        break;
      case WhiteboardTool.line:
        _drawLineStroke(canvas, stroke, paint);
        break;
      case WhiteboardTool.rectangle:
        _drawRectangleStroke(canvas, stroke, paint);
        break;
      case WhiteboardTool.circle:
        _drawCircleStroke(canvas, stroke, paint);
        break;
      case WhiteboardTool.arrow:
        _drawArrowStroke(canvas, stroke, paint);
        break;
    }
  }

  /// Draw pen/highlighter stroke
  void _drawPenStroke(Canvas canvas, WhiteboardStroke stroke, Paint paint) {
    if (stroke.points.length < 2) {
      // Single point - draw as circle
      final point = stroke.points.first;
      canvas.drawCircle(
        Offset(point.x, point.y),
        stroke.strokeWidth / 2,
        paint..style = PaintingStyle.fill,
      );
      return;
    }

    // Draw smooth path
    final path = Path();
    path.moveTo(stroke.points.first.x, stroke.points.first.y);

    for (int i = 1; i < stroke.points.length - 1; i++) {
      final current = stroke.points[i];
      final next = stroke.points[i + 1];
      
      // Use quadratic bezier for smooth curves
      final controlPoint = Offset(current.x, current.y);
      final endPoint = Offset(
        (current.x + next.x) / 2,
        (current.y + next.y) / 2,
      );
      
      path.quadraticBezierTo(
        controlPoint.dx,
        controlPoint.dy,
        endPoint.dx,
        endPoint.dy,
      );
    }

    // Complete the path to the last point
    if (stroke.points.length > 1) {
      final lastPoint = stroke.points.last;
      path.lineTo(lastPoint.x, lastPoint.y);
    }

    canvas.drawPath(path, paint);
  }

  /// Draw eraser stroke
  void _drawEraserStroke(Canvas canvas, WhiteboardStroke stroke, Paint paint) {
    // Eraser uses blend mode clear
    _drawPenStroke(canvas, stroke, paint);
  }

  /// Draw straight line
  void _drawLineStroke(Canvas canvas, WhiteboardStroke stroke, Paint paint) {
    if (stroke.points.length < 2) return;
    
    final start = stroke.points.first;
    final end = stroke.points.last;
    
    canvas.drawLine(
      Offset(start.x, start.y),
      Offset(end.x, end.y),
      paint,
    );
  }

  /// Draw rectangle
  void _drawRectangleStroke(Canvas canvas, WhiteboardStroke stroke, Paint paint) {
    if (stroke.points.length < 2) return;
    
    final start = stroke.points.first;
    final end = stroke.points.last;
    
    final rect = Rect.fromPoints(
      Offset(start.x, start.y),
      Offset(end.x, end.y),
    );
    
    paint.style = PaintingStyle.stroke;
    canvas.drawRect(rect, paint);
  }

  /// Draw circle
  void _drawCircleStroke(Canvas canvas, WhiteboardStroke stroke, Paint paint) {
    if (stroke.points.length < 2) return;
    
    final start = stroke.points.first;
    final end = stroke.points.last;
    
    final center = Offset(
      (start.x + end.x) / 2,
      (start.y + end.y) / 2,
    );
    
    final radius = (Offset(start.x, start.y) - Offset(end.x, end.y)).distance / 2;
    
    paint.style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, paint);
  }

  /// Draw arrow
  void _drawArrowStroke(Canvas canvas, WhiteboardStroke stroke, Paint paint) {
    if (stroke.points.length < 2) return;
    
    final start = stroke.points.first;
    final end = stroke.points.last;
    
    final startOffset = Offset(start.x, start.y);
    final endOffset = Offset(end.x, end.y);
    
    // Draw line
    canvas.drawLine(startOffset, endOffset, paint);
    
    // Draw arrowhead
    final arrowLength = stroke.strokeWidth * 3;
    final angle = (endOffset - startOffset).direction;
    
    final arrowPoint1 = endOffset + Offset.fromDirection(angle + 2.8, arrowLength);
    final arrowPoint2 = endOffset + Offset.fromDirection(angle - 2.8, arrowLength);
    
    final arrowPath = Path()
      ..moveTo(endOffset.dx, endOffset.dy)
      ..lineTo(arrowPoint1.dx, arrowPoint1.dy)
      ..moveTo(endOffset.dx, endOffset.dy)
      ..lineTo(arrowPoint2.dx, arrowPoint2.dy);
    
    canvas.drawPath(arrowPath, paint);
  }

  /// Draw grid pattern
  void _drawGrid(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.grey.withOpacity(0.2)
      ..strokeWidth = 0.5;

    const gridSize = 20.0;

    // Vertical lines
    for (double x = 0; x <= size.width; x += gridSize) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        gridPaint,
      );
    }

    // Horizontal lines
    for (double y = 0; y <= size.height; y += gridSize) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        gridPaint,
      );
    }
  }

  @override
  bool shouldRepaint(WhiteboardPainter oldDelegate) {
    return strokes != oldDelegate.strokes ||
           currentStroke != oldDelegate.currentStroke ||
           backgroundColor != oldDelegate.backgroundColor ||
           showGrid != oldDelegate.showGrid;
  }

  @override
  bool hitTest(Offset position) => true;
}
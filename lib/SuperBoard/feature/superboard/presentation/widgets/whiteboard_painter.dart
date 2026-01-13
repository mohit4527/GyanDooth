import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../superboard/data/models/drawing_stroke.dart';
import '../../../../core/enums.dart';

class WhiteboardPainter extends CustomPainter {
  final List<DrawingStroke> strokes;
  final List<Offset> currentPath;
  final Color currentColor;
  final double currentStrokeWidth;
  final DrawingTool currentTool;
  final bool isDrawing;
  final Offset? shapeStartPoint;

  WhiteboardPainter({
    required this.strokes,
    required this.currentPath,
    required this.currentColor,
    required this.currentStrokeWidth,
    required this.currentTool,
    required this.isDrawing,
    this.shapeStartPoint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      final paint = Paint()
        ..color = stroke.tool == DrawingTool.highlighter
            ? stroke.color.withOpacity(0.3)
            : stroke.color
        ..strokeWidth = stroke.strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      if (stroke.tool == DrawingTool.text &&
          stroke.text != null &&
          stroke.textPosition != null) {
        final textPainter = TextPainter(
          text: TextSpan(
            text: stroke.text!,
            style: TextStyle(
              color: stroke.color,
              fontSize: stroke.strokeWidth * 3,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        textPainter.layout();
        textPainter.paint(canvas, stroke.textPosition!);
      } else if (stroke.tool == DrawingTool.rect &&
          stroke.startPoint != null &&
          stroke.endPoint != null) {
        canvas.drawRect(
          Rect.fromPoints(stroke.startPoint!, stroke.endPoint!),
          paint,
        );
      } else if (stroke.tool == DrawingTool.circle &&
          stroke.startPoint != null &&
          stroke.endPoint != null) {
        canvas.drawOval(
          Rect.fromPoints(stroke.startPoint!, stroke.endPoint!),
          paint,
        );
      } else if (stroke.tool == DrawingTool.line &&
          stroke.startPoint != null &&
          stroke.endPoint != null) {
        canvas.drawLine(stroke.startPoint!, stroke.endPoint!, paint);
      } else if (stroke.tool == DrawingTool.arrow &&
          stroke.startPoint != null &&
          stroke.endPoint != null) {
        canvas.drawLine(stroke.startPoint!, stroke.endPoint!, paint);
        _drawArrowHead(canvas, paint, stroke.startPoint!, stroke.endPoint!);
      } else if (stroke.points.isNotEmpty) {
        if (stroke.points.length == 1) {
          canvas.drawCircle(
            stroke.points.first,
            stroke.strokeWidth / 2,
            paint..style = PaintingStyle.fill,
          );
        } else {
          final path = Path()
            ..moveTo(stroke.points.first.dx, stroke.points.first.dy);
          for (int i = 1; i < stroke.points.length; i++) {
            path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
          }
          canvas.drawPath(path, paint);
        }
      }
    }

    if (isDrawing && currentPath.isNotEmpty) {
      final currentPaint = Paint()
        ..color = currentTool == DrawingTool.highlighter
            ? currentColor.withOpacity(0.3)
            : currentColor
        ..strokeWidth = currentStrokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      if (currentTool == DrawingTool.rect && shapeStartPoint != null) {
        canvas.drawRect(
          Rect.fromPoints(shapeStartPoint!, currentPath.last),
          currentPaint,
        );
      } else if (currentTool == DrawingTool.circle && shapeStartPoint != null) {
        canvas.drawOval(
          Rect.fromPoints(shapeStartPoint!, currentPath.last),
          currentPaint,
        );
      } else if (currentTool == DrawingTool.line && shapeStartPoint != null) {
        canvas.drawLine(shapeStartPoint!, currentPath.last, currentPaint);
      } else if (currentTool == DrawingTool.arrow && shapeStartPoint != null) {
        canvas.drawLine(shapeStartPoint!, currentPath.last, currentPaint);
        _drawArrowHead(
          canvas,
          currentPaint,
          shapeStartPoint!,
          currentPath.last,
        );
      } else if (currentPath.length > 1) {
        final path = Path()..moveTo(currentPath.first.dx, currentPath.first.dy);
        for (int i = 1; i < currentPath.length; i++) {
          path.lineTo(currentPath[i].dx, currentPath[i].dy);
        }
        canvas.drawPath(path, currentPaint);
      }
    }
  }

  void _drawArrowHead(Canvas canvas, Paint paint, Offset start, Offset end) {
    final angle = math.atan2(end.dy - start.dy, end.dx - start.dx);
    const arrowLength = 15.0;
    const arrowAngle = 0.5;

    final path = Path()
      ..moveTo(end.dx, end.dy)
      ..lineTo(
        end.dx - arrowLength * math.cos(angle - arrowAngle),
        end.dy - arrowLength * math.sin(angle - arrowAngle),
      )
      ..moveTo(end.dx, end.dy)
      ..lineTo(
        end.dx - arrowLength * math.cos(angle + arrowAngle),
        end.dy - arrowLength * math.sin(angle + arrowAngle),
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

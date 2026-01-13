import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/whiteboard_controller.dart';
import '../widgets/whiteboard_painter.dart';
import '../widgets/file_share_widget.dart';
import '../data/models/whiteboard_stroke.dart';

/// Complete whiteboard widget with drawing and file sharing
class WhiteboardWidget extends StatefulWidget {
  final String userId;
  final String sessionId;
  final String agoraAppId;
  final String? rtmToken;
  final double width;
  final double height;

  const WhiteboardWidget({
    super.key,
    required this.userId,
    required this.sessionId,
    required this.agoraAppId,
    this.rtmToken,
    this.width = double.infinity,
    this.height = 600,
  });

  @override
  State<WhiteboardWidget> createState() => _WhiteboardWidgetState();
}

class _WhiteboardWidgetState extends State<WhiteboardWidget> {
  late WhiteboardController _controller;
  bool _showFilePanel = false;
  final bool _showToolbar = true;

  @override
  void initState() {
    super.initState();
    _controller = WhiteboardController();
    _initializeWhiteboard();
  }

  Future<void> _initializeWhiteboard() async {
    final success = await _controller.initialize(
      userId: widget.userId,
      sessionId: widget.sessionId,
      agoraAppId: widget.agoraAppId,
      rtmToken: widget.rtmToken,
    );

    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to initialize whiteboard'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(
          children: [
            // Main whiteboard area
            Positioned.fill(child: _buildWhiteboardArea()),

            // Toolbar
            if (_showToolbar)
              Positioned(top: 10, left: 10, child: _buildToolbar()),

            // File panel toggle
            Positioned(top: 10, right: 10, child: _buildFilePanelToggle()),

            // File sharing panel
            if (_showFilePanel)
              Positioned(
                top: 60,
                right: 10,
                child: Consumer<WhiteboardController>(
                  builder: (context, controller, child) {
                    return FileShareWidget(
                      userId: widget.userId,
                      sessionId: widget.sessionId,
                      sharedFiles: controller.sharedFiles,
                      onFileShared: controller.addSharedFile,
                      onFileRemoved: controller.removeSharedFile,
                    );
                  },
                ),
              ),

            // Status bar
            Positioned(bottom: 10, left: 10, child: _buildStatusBar()),
          ],
        ),
      ),
    );
  }

  /// Build whiteboard drawing area
  Widget _buildWhiteboardArea() {
    return Consumer<WhiteboardController>(
      builder: (context, controller, child) {
        return GestureDetector(
          onPanStart: (details) {
            if (!_showFilePanel) {
              controller.startDrawing(details.localPosition);
            }
          },
          onPanUpdate: (details) {
            if (!_showFilePanel) {
              controller.continueDrawing(details.localPosition);
            }
          },
          onPanEnd: (_) {
            if (!_showFilePanel) {
              controller.endDrawing();
            }
          },
          child: CustomPaint(
            painter: WhiteboardPainter(
              strokes: controller.strokes,
              currentStroke: controller.currentStroke,
              backgroundColor: Colors.white,
              showGrid: false,
            ),
            size: Size.infinite,
          ),
        );
      },
    );
  }

  /// Build drawing toolbar
  Widget _buildToolbar() {
    return Consumer<WhiteboardController>(
      builder: (context, controller, child) {
        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Tool selection
              _buildToolButton(WhiteboardTool.pen, Icons.edit, controller),
              _buildToolButton(
                WhiteboardTool.highlighter,
                Icons.highlight,
                controller,
              ),
              _buildToolButton(
                WhiteboardTool.eraser,
                Icons.cleaning_services,
                controller,
              ),
              _buildToolButton(
                WhiteboardTool.line,
                Icons.horizontal_rule,
                controller,
              ),
              _buildToolButton(
                WhiteboardTool.rectangle,
                Icons.crop_square,
                controller,
              ),
              _buildToolButton(
                WhiteboardTool.circle,
                Icons.circle_outlined,
                controller,
              ),
              _buildToolButton(
                WhiteboardTool.arrow,
                Icons.arrow_forward,
                controller,
              ),

              const VerticalDivider(width: 20),

              // Color picker
              _buildColorButton(Colors.black, controller),
              _buildColorButton(Colors.red, controller),
              _buildColorButton(Colors.blue, controller),
              _buildColorButton(Colors.green, controller),
              _buildColorButton(Colors.orange, controller),
              _buildColorButton(Colors.purple, controller),

              const VerticalDivider(width: 20),

              // Stroke width
              _buildStrokeWidthSlider(controller),

              const VerticalDivider(width: 20),

              // Actions
              IconButton(
                onPressed: controller.undo,
                icon: const Icon(Icons.undo),
                tooltip: 'Undo',
                iconSize: 20,
              ),
              IconButton(
                onPressed: controller.clearBoard,
                icon: const Icon(Icons.clear_all),
                tooltip: 'Clear Board',
                iconSize: 20,
              ),
            ],
          ),
        );
      },
    );
  }

  /// Build tool button
  Widget _buildToolButton(
    WhiteboardTool tool,
    IconData icon,
    WhiteboardController controller,
  ) {
    final isSelected = controller.currentTool == tool;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: IconButton(
        onPressed: () => controller.setTool(tool),
        icon: Icon(icon),
        iconSize: 20,
        style: IconButton.styleFrom(
          backgroundColor: isSelected ? Colors.blue.withOpacity(0.2) : null,
          foregroundColor: isSelected ? Colors.blue : Colors.grey[700],
        ),
        tooltip: tool.name.toUpperCase(),
      ),
    );
  }

  /// Build color button
  Widget _buildColorButton(Color color, WhiteboardController controller) {
    final isSelected = controller.currentColor == color;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: GestureDetector(
        onTap: () => controller.setColor(color),
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? Colors.black : Colors.grey,
              width: isSelected ? 2 : 1,
            ),
          ),
        ),
      ),
    );
  }

  /// Build stroke width slider
  Widget _buildStrokeWidthSlider(WhiteboardController controller) {
    return SizedBox(
      width: 80,
      child: Slider(
        value: controller.currentStrokeWidth,
        min: 1.0,
        max: 10.0,
        divisions: 9,
        onChanged: controller.setStrokeWidth,
      ),
    );
  }

  /// Build file panel toggle button
  Widget _buildFilePanelToggle() {
    return Consumer<WhiteboardController>(
      builder: (context, controller, child) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () {
                  setState(() {
                    _showFilePanel = !_showFilePanel;
                  });
                },
                icon: Icon(
                  _showFilePanel ? Icons.close : Icons.folder_shared,
                  color: _showFilePanel ? Colors.red : Colors.blue,
                ),
                tooltip: _showFilePanel ? 'Close Files' : 'Show Files',
              ),
              if (controller.sharedFiles.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${controller.sharedFiles.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// Build status bar
  Widget _buildStatusBar() {
    return Consumer<WhiteboardController>(
      builder: (context, controller, child) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.7),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Strokes: ${controller.strokes.length} | '
            'Tool: ${controller.currentTool.name.toUpperCase()} | '
            'Files: ${controller.sharedFiles.length}',
            style: const TextStyle(color: Colors.white, fontSize: 10),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

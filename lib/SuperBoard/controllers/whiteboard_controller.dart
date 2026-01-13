import 'package:flutter/material.dart';
import 'dart:developer' as developer;
import '../data/models/whiteboard_stroke.dart';
import '../data/models/whiteboard_point.dart';
import '../data/models/shared_file.dart';
import '../services/rtm_service.dart';
import '../services/file_upload_service.dart';

/// Controller for managing whiteboard state and operations
class WhiteboardController extends ChangeNotifier {
  // Current drawing state
  final List<WhiteboardStroke> _strokes = [];
  WhiteboardStroke? _currentStroke;
  WhiteboardTool _currentTool = WhiteboardTool.pen;
  Color _currentColor = Colors.black;
  double _currentStrokeWidth = 2.0;
  bool _isDrawing = false;

  // File sharing state
  final List<SharedFile> _sharedFiles = [];

  // User and session info
  String? _userId;
  String? _sessionId;
  bool _isInitialized = false;

  // Getters
  List<WhiteboardStroke> get strokes => List.unmodifiable(_strokes);
  WhiteboardStroke? get currentStroke => _currentStroke;
  WhiteboardTool get currentTool => _currentTool;
  Color get currentColor => _currentColor;
  double get currentStrokeWidth => _currentStrokeWidth;
  bool get isDrawing => _isDrawing;
  List<SharedFile> get sharedFiles => List.unmodifiable(_sharedFiles);
  String? get userId => _userId;
  String? get sessionId => _sessionId;
  bool get isInitialized => _isInitialized;

  /// Initialize the whiteboard controller
  Future<bool> initialize({
    required String userId,
    required String sessionId,
    required String agoraAppId,
    String? rtmToken,
  }) async {
    try {
      _userId = userId;
      _sessionId = sessionId;

      // Initialize RTM service
      final rtmInitialized = await RTMService.instance.initialize(agoraAppId);
      if (!rtmInitialized) {
        developer.log('Failed to initialize RTM service');
        return false;
      }

      // Login to RTM
      final loginSuccess = await RTMService.instance.login(
        userId,
        token: rtmToken,
      );
      if (!loginSuccess) {
        developer.log('Failed to login to RTM');
        return false;
      }

      // Join whiteboard channel
      final joinSuccess = await RTMService.instance.joinChannel(sessionId);
      if (!joinSuccess) {
        developer.log('Failed to join RTM channel');
        return false;
      }

      // Initialize file upload service
      FileUploadService.instance.initialize();

      // Set up RTM event listeners
      _setupRTMListeners();

      _isInitialized = true;
      notifyListeners();

      developer.log('Whiteboard controller initialized successfully');
      return true;
    } catch (e) {
      developer.log('Whiteboard controller initialization failed: $e');
      return false;
    }
  }

  /// Set up RTM event listeners
  void _setupRTMListeners() {
    // Listen for incoming strokes
    RTMService.instance.onStrokeReceived.listen((stroke) {
      _addRemoteStroke(stroke);
    });

    // Listen for incoming files
    RTMService.instance.onFileReceived.listen((file) {
      _addSharedFile(file);
    });

    // Listen for board clear events
    RTMService.instance.onBoardCleared.listen((clearedBy) {
      _clearBoard(notify: true);
    });
  }

  /// Start drawing
  void startDrawing(Offset position) {
    if (!_isInitialized || _userId == null) return;

    _isDrawing = true;

    final strokeId = WhiteboardStroke.generateStrokeId(_userId!);
    final point = WhiteboardPoint.fromOffset(position);

    _currentStroke = WhiteboardStroke(
      strokeId: strokeId,
      userId: _userId!,
      points: [point],
      color: _currentColor,
      strokeWidth: _currentStrokeWidth,
      tool: _currentTool,
      startTime: DateTime.now(),
    );

    notifyListeners();
  }

  /// Continue drawing
  void continueDrawing(Offset position) {
    if (!_isDrawing || _currentStroke == null) return;

    final point = WhiteboardPoint.fromOffset(position);
    _currentStroke = _currentStroke!.addPoint(point);

    // Send stroke update via RTM (throttled)
    _sendStrokeUpdate();

    notifyListeners();
  }

  /// End drawing
  void endDrawing() {
    if (!_isDrawing || _currentStroke == null) return;

    _isDrawing = false;

    // Complete the stroke
    _currentStroke = _currentStroke!.complete();

    // Add to strokes list
    _strokes.add(_currentStroke!);

    // Send final stroke via RTM
    RTMService.instance.sendStroke(_currentStroke!);

    // Clear current stroke
    _currentStroke = null;

    notifyListeners();
  }

  /// Cancel current drawing
  void cancelDrawing() {
    if (!_isDrawing) return;

    _isDrawing = false;
    _currentStroke = null;
    notifyListeners();
  }

  /// Send stroke update (throttled)
  DateTime? _lastStrokeUpdate;
  void _sendStrokeUpdate() {
    final now = DateTime.now();
    if (_lastStrokeUpdate != null &&
        now.difference(_lastStrokeUpdate!).inMilliseconds < 50) {
      return; // Throttle updates to avoid spam
    }

    _lastStrokeUpdate = now;
    if (_currentStroke != null) {
      RTMService.instance.sendStroke(_currentStroke!);
    }
  }

  /// Add remote stroke from RTM
  void _addRemoteStroke(WhiteboardStroke stroke) {
    // Check if this is an update to existing stroke or new stroke
    final existingIndex = _strokes.indexWhere(
      (s) => s.strokeId == stroke.strokeId,
    );

    if (existingIndex != -1) {
      // Update existing stroke
      _strokes[existingIndex] = stroke;
    } else {
      // Add new stroke
      _strokes.add(stroke);
    }

    notifyListeners();
  }

  /// Set drawing tool
  void setTool(WhiteboardTool tool) {
    _currentTool = tool;
    notifyListeners();
  }

  /// Set drawing color
  void setColor(Color color) {
    _currentColor = color;
    notifyListeners();
  }

  /// Set stroke width
  void setStrokeWidth(double width) {
    _currentStrokeWidth = width;
    notifyListeners();
  }

  /// Clear whiteboard
  Future<void> clearBoard() async {
    if (!_isInitialized) return;

    // Send clear command via RTM
    await RTMService.instance.clearBoard();

    // Clear local strokes
    _clearBoard(notify: true);
  }

  /// Clear board locally
  void _clearBoard({bool notify = false}) {
    _strokes.clear();
    _currentStroke = null;
    _isDrawing = false;

    if (notify) {
      notifyListeners();
    }
  }

  /// Add shared file
  void addSharedFile(SharedFile file) {
    _sharedFiles.add(file);
    notifyListeners();
  }

  /// Add shared file from RTM
  void _addSharedFile(SharedFile file) {
    // Check if file already exists
    if (!_sharedFiles.any((f) => f.fileId == file.fileId)) {
      _sharedFiles.add(file);
      notifyListeners();
    }
  }

  /// Remove shared file
  void removeSharedFile(SharedFile file) {
    _sharedFiles.removeWhere((f) => f.fileId == file.fileId);
    notifyListeners();
  }

  // Undo/Redo history management
  final List<List<WhiteboardStroke>> _undoHistory = [];
  final List<List<WhiteboardStroke>> _redoHistory = [];
  static const int _maxHistorySize = 20; // Prevent memory issues

  /// Save current state to history before making changes
  void _saveToHistory() {
    _undoHistory.add(List.from(_strokes));
    if (_undoHistory.length > _maxHistorySize) {
      _undoHistory.removeAt(0); // Remove oldest entry
    }
    _redoHistory.clear(); // Clear redo history when new action is performed
  }

  /// Undo last stroke with network broadcast
  void undo() {
    if (_undoHistory.isNotEmpty) {
      // Save current state to redo history
      _redoHistory.add(List.from(_strokes));

      // Restore previous state
      final previousState = _undoHistory.removeLast();
      _strokes.clear();
      _strokes.addAll(previousState);

      // Broadcast undo action to other users
      // TODO: Implement undo broadcast when RTM service is updated

      notifyListeners();
      developer.log('Undo performed, ${_strokes.length} strokes remaining');
    }
  }

  /// Redo stroke functionality
  void redo() {
    if (_redoHistory.isNotEmpty) {
      // Save current state to undo history
      _undoHistory.add(List.from(_strokes));

      // Restore next state
      final nextState = _redoHistory.removeLast();
      _strokes.clear();
      _strokes.addAll(nextState);

      // Broadcast redo action to other users
      // TODO: Implement redo broadcast when RTM service is updated

      notifyListeners();
      developer.log('Redo performed, ${_strokes.length} strokes now');
    }
  }

  /// Clear all strokes with history save
  void clearAll() {
    if (_strokes.isNotEmpty) {
      _saveToHistory();
      _strokes.clear();

      // Broadcast clear action to other users
      // TODO: Implement clear broadcast when RTM service is updated

      notifyListeners();
      developer.log('Whiteboard cleared');
    }
  }

  /// Check if undo is available
  bool get canUndo => _undoHistory.isNotEmpty;

  /// Check if redo is available
  bool get canRedo => _redoHistory.isNotEmpty;

  /// Get stroke at position (for selection/editing)
  WhiteboardStroke? getStrokeAt(Offset position) {
    for (int i = _strokes.length - 1; i >= 0; i--) {
      final stroke = _strokes[i];
      if (_isPointInStroke(position, stroke)) {
        return stroke;
      }
    }
    return null;
  }

  /// Check if point is within stroke bounds
  bool _isPointInStroke(Offset point, WhiteboardStroke stroke) {
    const tolerance = 10.0;

    for (final strokePoint in stroke.points) {
      final distance = (point - Offset(strokePoint.x, strokePoint.y)).distance;
      if (distance <= tolerance) {
        return true;
      }
    }

    return false;
  }

  /// Export whiteboard as image
  Future<void> exportAsImage() async {
    // TODO: Implement image export functionality
    // This would typically involve creating a custom painter
    // and rendering it to an image
  }

  /// Import image to whiteboard
  Future<void> importImage() async {
    // TODO: Implement image import functionality
    // This would allow adding images as background or objects
  }

  /// Get whiteboard statistics
  Map<String, dynamic> getStatistics() {
    return {
      'totalStrokes': _strokes.length,
      'currentStrokePoints': _currentStroke?.points.length ?? 0,
      'sharedFiles': _sharedFiles.length,
      'isDrawing': _isDrawing,
      'currentTool': _currentTool.name,
      'currentColor': _currentColor.value.toRadixString(16),
      'strokeWidth': _currentStrokeWidth,
    };
  }

  /// Dispose resources
  @override
  void dispose() {
    RTMService.instance.dispose();
    super.dispose();
  }
}

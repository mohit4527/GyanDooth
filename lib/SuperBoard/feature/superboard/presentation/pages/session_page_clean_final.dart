import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:file_picker/file_picker.dart';

import '../../../../config.dart';
import '../../../../token_helper.dart';
import '../../../../../SuperBoard/core/enums.dart';
import '../../data/models/connected_user.dart';
import '../../data/models/drawing_stroke.dart';
import '../../data/models/shared_file.dart';
import '../widgets/whiteboard_painter.dart';

/// Main session page combining video conference and whiteboard screens with Agora SDK.
class MainSessionPage extends StatefulWidget {
  final UserRole role;
  final String? joinRoomId;
  const MainSessionPage({super.key, required this.role, this.joinRoomId});

  @override
  State<MainSessionPage> createState() => _MainSessionPageState();
}

class _MainSessionPageState extends State<MainSessionPage> {
  // Agora RTC
  late RtcEngine _rtcEngine;
  bool isEngineCreated = false;
  bool isInChannel = false;

  // Session / user
  String userID = '';
  String channelName = '';
  int uid = 0;

  // Screen mode
  ScreenMode currentScreen = ScreenMode.videoConference;

  // Participants
  final List<ConnectedUser> connectedUsers = [];
  final Set<int> remoteUids = {};
  bool isLocalVideoEnabled = false;
  bool isLocalAudioEnabled = false;
  bool isVideoCallActive = false;

  // Whiteboard
  final List<Map<String, dynamic>> whiteboardList = [];
  String currentWhiteboardName = 'Default Whiteboard';
  int activeWhiteboardIndex = 0;
  List<DrawingStroke> drawingStrokes = [];
  final Map<String, List<DrawingStroke>> pendingStrokeChunks = {};
  List<Offset> currentPath = [];
  bool isDrawing = false;
  Offset? shapeStartPoint;

  // Drawing settings
  DrawingTool currentTool = DrawingTool.pen;
  DrawingMode operationMode = DrawingMode.draw;
  Color brushColor = Colors.black;
  double brushSize = 3.0;
  String? _currentStrokeId;

  // Whiteboard state
  bool isWhiteboardActive = false;

  // File sharing
  final List<SharedFile> sharedFiles = [];

  @override
  void initState() {
    super.initState();
    final rolePrefix = widget.role == UserRole.host ? 'host' : 'student';
    userID = '${rolePrefix}_${math.Random().nextInt(10000)}';
    channelName =
        widget.joinRoomId ??
        '${AgoraConfig.defaultChannelPrefix}${math.Random().nextInt(1000)}';
    uid = AgoraTokenHelper.generateUid();

    _requestPermissions();
    _createDefaultWhiteboard();
    _initializeAgoraEngine();
  }

  // ================== Initialization ==================
  Future<void> _requestPermissions() async {
    final permissions = await [
      Permission.camera,
      Permission.microphone,
      Permission.storage,
    ].request();
    final allGranted = permissions.values.every(
      (s) => s == PermissionStatus.granted,
    );
    _showToast(
      allGranted ? '✅ Permissions granted' : '⚠️ Some permissions denied',
    );
  }

  Future<void> _initializeAgoraEngine() async {
    if (isEngineCreated) return;
    try {
      // Initialize RTC Engine
      _rtcEngine = createAgoraRtcEngine();
      await _rtcEngine.initialize(
        RtcEngineContext(
          appId: AgoraConfig.appID,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );

      _setupEventHandlers();
      setState(() => isEngineCreated = true);
      _showToast('🚀 Agora Engine initialized');
      await _joinChannel();
    } catch (e) {
      _showToast('❌ Init failed: $e');
    }
  }

  void _setupEventHandlers() {
    // RTC Event Handlers
    _rtcEngine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          setState(() => isInChannel = true);
          _showToast('✅ Connected to channel: ${connection.channelId}');
          _sendUserInfo();
        },
        onLeaveChannel: (RtcConnection connection, RtcStats stats) {
          setState(() => isInChannel = false);
          _showToast('❌ Left channel');
        },
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          setState(() => remoteUids.add(remoteUid));
          _addConnectedUser(remoteUid);
          _showToast('👤 User $remoteUid joined');
        },
        onUserOffline:
            (
              RtcConnection connection,
              int remoteUid,
              UserOfflineReasonType reason,
            ) {
              setState(() => remoteUids.remove(remoteUid));
              _removeConnectedUser(remoteUid.toString());
            },
      ),
    );
  }

  // ================== User Management ==================
  void _addConnectedUser(int remoteUid) {
    final user = ConnectedUser(
      uid: remoteUid, // Add uid field
      userId: remoteUid.toString(),
      userName: 'User $remoteUid',
      role: remoteUid.toString().startsWith('host')
          ? UserRole.host
          : UserRole.student,
      joinTime: DateTime.now(),
      isVideoEnabled: true,
      isAudioEnabled: true,
    );
    setState(() => connectedUsers.add(user));
  }

  void _removeConnectedUser(String userId) {
    setState(() => connectedUsers.removeWhere((u) => u.userId == userId));
  }

  void _sendUserInfo() {
    // User info will be sent when message system is implemented
    // final userInfo = {
    //   'type': 'user_info',
    //   'userId': userID,
    //   'role': widget.role.name,
    //   'timestamp': DateTime.now().millisecondsSinceEpoch,
    // };
  }

  Future<void> _leaveChannel() async {
    await _rtcEngine.leaveChannel();
  }

  Future<void> _joinChannel() async {
    try {
      await _rtcEngine.joinChannel(
        token: '',
        channelId: channelName,
        uid: 0,
        options: const ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );
    } catch (e) {
      _showToast('Join channel error: $e');
    }
  }

  // ================== Video Controls ==================
  Future<void> _toggleVideo() async {
    setState(() => isLocalVideoEnabled = !isLocalVideoEnabled);
    await _rtcEngine.enableLocalVideo(isLocalVideoEnabled);
  }

  Future<void> _toggleAudio() async {
    setState(() => isLocalAudioEnabled = !isLocalAudioEnabled);
    await _rtcEngine.enableLocalAudio(isLocalAudioEnabled);
  }

  // ================== Whiteboard Controls ==================
  void _toggleWhiteboard() {
    if (widget.role != UserRole.host) return;

    setState(() {
      isWhiteboardActive = !isWhiteboardActive;
      currentScreen = isWhiteboardActive
          ? ScreenMode.whiteboard
          : ScreenMode.videoConference;
    });

    // Message sending will be implemented later
    // final message = {
    //   'type': 'whiteboard_active',
    //   'active': isWhiteboardActive,
    //   'userId': userID,
    //   'timestamp': DateTime.now().millisecondsSinceEpoch,
    // };
  }

  void _clearBoard() {
    setState(() => drawingStrokes.clear());
    // Message sending will be implemented later
    // final message = {
    //   'type': 'clear_board',
    //   'userId': userID,
    //   'timestamp': DateTime.now().millisecondsSinceEpoch,
    // };
  }

  // ================== File Sharing ==================
  Future<void> _showFilePicker() async {
    if (widget.role != UserRole.host) return;

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'doc',
          'docx',
          'ppt',
          'pptx',
          'jpg',
          'png',
          'jpeg',
        ],
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        final file = result.files.single;
        final filePath = file.path!;

        // Create SharedFile object
        final sharedFile = SharedFile(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          fileName: file.name,
          filePath: filePath,
          fileSize: file.size,
          fileType: _getFileType(file.extension ?? ''),
          uploadTime: DateTime.now(),
          uploadedBy: userID,
          status: FileShareStatus.uploaded,
        );

        setState(() => sharedFiles.add(sharedFile));

        _showToast('📎 File ${file.name} added successfully');
      }
    } catch (e) {
      _showToast('❌ Error picking file: $e');
    }
  }

  SuperBoardFileType _getFileType(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return SuperBoardFileType.pdf;
      case 'doc':
      case 'docx':
        return SuperBoardFileType.doc;
      case 'ppt':
      case 'pptx':
        return SuperBoardFileType.ppt;
      case 'jpg':
      case 'jpeg':
      case 'png':
        return SuperBoardFileType.image;
      default:
        return SuperBoardFileType.pdf;
    }
  }

  void _openFile(SharedFile file) {
    // Open file functionality
    _showToast('Opening ${file.fileName}');
  }

  void _showFileBrowser() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Shared Files',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: _showFilePicker,
                    icon: const Icon(Icons.add),
                    tooltip: 'Add File',
                  ),
                ],
              ),
            ),
            // File list
            Expanded(
              child: sharedFiles.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.folder_open, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No files shared yet',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: sharedFiles.length,
                      itemBuilder: (context, index) {
                        final file = sharedFiles[index];
                        return ListTile(
                          leading: Icon(_getFileIcon(file.fileType)),
                          title: Text(file.fileName),
                          subtitle: Text(
                            '${(file.fileSize / 1024 / 1024).toStringAsFixed(2)} MB',
                          ),
                          trailing: IconButton(
                            onPressed: () => _openFile(file),
                            icon: const Icon(Icons.open_in_new),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ================== Drawing Handling ==================
  void _createDefaultWhiteboard() {
    whiteboardList.add({
      'name': 'Default Whiteboard',
      'strokes': <DrawingStroke>[],
    });
  }

  void _onPanStart(DragStartDetails details) {
    if (!isWhiteboardActive || operationMode != DrawingMode.draw) return;

    setState(() {
      isDrawing = true;
      currentPath = [details.localPosition];
      _currentStrokeId = '${userID}_${DateTime.now().millisecondsSinceEpoch}';
    });

    if (currentTool == DrawingTool.rect ||
        currentTool == DrawingTool.circle ||
        currentTool == DrawingTool.line ||
        currentTool == DrawingTool.arrow) {
      shapeStartPoint = details.localPosition;
    }
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!isDrawing || !isWhiteboardActive || operationMode != DrawingMode.draw) {
      return;
    }

    setState(() => currentPath.add(details.localPosition));
  }

  void _onPanEnd(DragEndDetails details) {
    if (!isDrawing || !isWhiteboardActive) return;

    final stroke = DrawingStroke(
      id: _currentStrokeId!,
      points: List.from(currentPath),
      color: brushColor,
      strokeWidth: brushSize,
      tool: currentTool,
      userId: userID,
      timestamp: DateTime.now(),
      startPoint: shapeStartPoint,
      endPoint: currentPath.isNotEmpty ? currentPath.last : null,
    );

    setState(() {
      drawingStrokes.add(stroke);
      isDrawing = false;
      currentPath.clear();
      shapeStartPoint = null;
    });

    // Send stroke in chunks - will be implemented later
    // final chunks = stroke.createChunks();
    // for (final chunk in chunks) {
    //   final message = {
    //     'type': 'drawing_stroke_chunk',
    //     'chunk': chunk.toJson(),
    //     'userId': userID,
    //     'timestamp': DateTime.now().millisecondsSinceEpoch,
    //   };
    // }
  }

  // ================== UI Helpers ==================
  void _showToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
    );
  }

  @override
  void dispose() {
    _leaveChannel();
    _rtcEngine.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.role == UserRole.host ? 'Host Session' : 'Student Session',
        ),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
        actions: [
          if (widget.role == UserRole.host) ...[
            IconButton(
              onPressed: _showFileBrowser,
              icon: const Icon(Icons.folder_open),
              tooltip: 'Files',
            ),
            IconButton(
              onPressed: _showFilePicker,
              icon: const Icon(Icons.attach_file),
              tooltip: 'Add File',
            ),
            IconButton(
              onPressed: _toggleWhiteboard,
              icon: Icon(isWhiteboardActive ? Icons.videocam : Icons.draw),
              tooltip: isWhiteboardActive ? 'Show Video' : 'Show Whiteboard',
            ),
          ],
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.exit_to_app),
            tooltip: 'Leave Session',
          ),
        ],
      ),
      body: Column(
        children: [
          // Status bar
          Container(
            padding: const EdgeInsets.all(8),
            color: isInChannel ? Colors.green[100] : Colors.red[100],
            child: Row(
              children: [
                Icon(
                  isInChannel ? Icons.circle : Icons.circle_outlined,
                  color: isInChannel ? Colors.green : Colors.red,
                  size: 12,
                ),
                const SizedBox(width: 8),
                Text(
                  isInChannel ? 'Connected' : 'Connecting...',
                  style: const TextStyle(fontSize: 12),
                ),
                const Spacer(),
                Text(
                  'Channel: $channelName',
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(width: 16),
                Text(
                  'Files: ${sharedFiles.length}',
                  style: const TextStyle(fontSize: 12, color: Colors.blue),
                ),
              ],
            ),
          ),

          // Main content
          Expanded(
            child: currentScreen == ScreenMode.videoConference
                ? _buildVideoView()
                : _buildWhiteboardView(),
          ),

          // Controls
          _buildControlsBar(),
        ],
      ),
    );
  }

  Widget _buildVideoView() {
    return Container(
      color: Colors.black,
      child: Column(
        children: [
          // Remote videos
          Expanded(
            flex: 3,
            child: remoteUids.isEmpty
                ? const Center(
                    child: Text(
                      'Waiting for participants...',
                      style: TextStyle(color: Colors.white),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final totalRemote = remoteUids.length;

                      // Responsive grid configuration for remote participants
                      int crossAxisCount;
                      if (totalRemote <= 2) {
                        crossAxisCount = 1;
                      } else if (totalRemote <= 4) {
                        crossAxisCount = 2;
                      } else if (totalRemote <= 9) {
                        crossAxisCount = 3;
                      } else {
                        crossAxisCount = constraints.maxWidth > 600 ? 4 : 3;
                      }

                      // Calculate if scrolling is needed
                      final cardWidth =
                          (constraints.maxWidth -
                              16 -
                              (crossAxisCount - 1) * 8) /
                          crossAxisCount;
                      final cardHeight = cardWidth * 0.75; // 4:3 aspect ratio
                      final rows = (totalRemote / crossAxisCount).ceil();
                      final totalHeight = rows * cardHeight + (rows - 1) * 8;

                      final needsScrolling =
                          totalHeight > constraints.maxHeight;

                      return needsScrolling
                          ? SingleChildScrollView(
                              child: GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: crossAxisCount,
                                      childAspectRatio: 4 / 3,
                                      crossAxisSpacing: 8,
                                      mainAxisSpacing: 8,
                                    ),
                                itemCount: totalRemote,
                                itemBuilder: (context, index) {
                                  final uid = remoteUids.elementAt(index);
                                  return Container(
                                    margin: const EdgeInsets.all(4),
                                    child: AgoraVideoView(
                                      controller: VideoViewController.remote(
                                        rtcEngine: _rtcEngine,
                                        canvas: VideoCanvas(uid: uid),
                                        connection: RtcConnection(
                                          channelId: channelName,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            )
                          : GridView.builder(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: crossAxisCount,
                                    childAspectRatio: 4 / 3,
                                    crossAxisSpacing: 8,
                                    mainAxisSpacing: 8,
                                  ),
                              itemCount: totalRemote,
                              itemBuilder: (context, index) {
                                final uid = remoteUids.elementAt(index);
                                return Container(
                                  margin: const EdgeInsets.all(4),
                                  child: AgoraVideoView(
                                    controller: VideoViewController.remote(
                                      rtcEngine: _rtcEngine,
                                      canvas: VideoCanvas(uid: uid),
                                      connection: RtcConnection(
                                        channelId: channelName,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                    },
                  ),
          ),

          // Local video
          if (isLocalVideoEnabled)
            Container(
              height: 150,
              margin: const EdgeInsets.all(8),
              child: AgoraVideoView(
                controller: VideoViewController(
                  rtcEngine: _rtcEngine,
                  canvas: const VideoCanvas(uid: 0),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWhiteboardView() {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          // Whiteboard toolbar
          if (widget.role == UserRole.host) _buildWhiteboardToolbar(),

          // Whiteboard canvas
          Expanded(
            child: GestureDetector(
              onPanStart: _onPanStart,
              onPanUpdate: _onPanUpdate,
              onPanEnd: _onPanEnd,
              child: CustomPaint(
                painter: WhiteboardPainter(
                  strokes: drawingStrokes,
                  currentPath: currentPath,
                  currentColor: brushColor,
                  currentStrokeWidth: brushSize,
                  currentTool: currentTool,
                  isDrawing: isDrawing,
                  shapeStartPoint: shapeStartPoint,
                ),
                size: Size.infinite,
              ),
            ),
          ),

          // Shared files bar
          if (sharedFiles.isNotEmpty) _buildSharedFilesBar(),
        ],
      ),
    );
  }

  Widget _buildWhiteboardToolbar() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        border: const Border(bottom: BorderSide(color: Colors.grey)),
      ),
      child: Row(
        children: [
          // Drawing tools
          ...DrawingTool.values.where((t) => t != DrawingTool.none).map((tool) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                onPressed: () => setState(() => currentTool = tool),
                icon: Icon(_getToolIcon(tool)),
                color: currentTool == tool ? Colors.blue : Colors.grey,
                tooltip: tool.name,
              ),
            );
          }),

          const VerticalDivider(),

          // Color picker
          GestureDetector(
            onTap: _showColorPicker,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: brushColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey),
              ),
            ),
          ),

          const SizedBox(width: 16),

          // Brush size
          Text('Size: ${brushSize.toInt()}'),
          Slider(
            value: brushSize,
            min: AgoraConfig.minBrushSize,
            max: AgoraConfig.maxBrushSize,
            divisions: 19,
            onChanged: (value) => setState(() => brushSize = value),
          ),

          const Spacer(),

          // Clear button
          IconButton(
            onPressed: _clearBoard,
            icon: const Icon(Icons.clear_all),
            tooltip: 'Clear Board',
          ),
        ],
      ),
    );
  }

  Widget _buildSharedFilesBar() {
    return Container(
      height: 80,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        border: const Border(top: BorderSide(color: Colors.grey)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Shared Files (${sharedFiles.length}):',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: sharedFiles.length,
              itemBuilder: (context, index) {
                final file = sharedFiles[index];
                return Container(
                  width: 100,
                  margin: const EdgeInsets.only(right: 8),
                  child: Card(
                    child: InkWell(
                      onTap: () => _openFile(file),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_getFileIcon(file.fileType)),
                            const SizedBox(height: 4),
                            Text(
                              file.fileName,
                              style: const TextStyle(fontSize: 10),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsBar() {
    return Container(
      height: 70,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Video toggle
          IconButton(
            onPressed: _toggleVideo,
            icon: Icon(
              isLocalVideoEnabled ? Icons.videocam : Icons.videocam_off,
            ),
            color: isLocalVideoEnabled ? Colors.blue : Colors.grey,
            tooltip: 'Toggle Video',
          ),

          // Audio toggle
          IconButton(
            onPressed: _toggleAudio,
            icon: Icon(isLocalAudioEnabled ? Icons.mic : Icons.mic_off),
            color: isLocalAudioEnabled ? Colors.blue : Colors.grey,
            tooltip: 'Toggle Audio',
          ),

          // File access button for teachers
          if (widget.role == UserRole.host)
            IconButton(
              onPressed: _showFileBrowser,
              icon: const Icon(Icons.folder),
              color: Colors.orange,
              tooltip: 'File Access',
            ),

          // Participants count
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.people, size: 16),
                const SizedBox(width: 4),
                Text('${connectedUsers.length + 1}'),
              ],
            ),
          ),

          // Screen mode indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: currentScreen == ScreenMode.whiteboard
                  ? Colors.green[200]
                  : Colors.blue[200],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  currentScreen == ScreenMode.whiteboard
                      ? Icons.draw
                      : Icons.videocam,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  currentScreen == ScreenMode.whiteboard
                      ? 'Whiteboard'
                      : 'Video',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _getToolIcon(DrawingTool tool) {
    switch (tool) {
      case DrawingTool.pen:
        return Icons.edit;
      case DrawingTool.eraser:
        return Icons.cleaning_services;
      case DrawingTool.line:
        return Icons.horizontal_rule;
      case DrawingTool.rect:
        return Icons.crop_square;
      case DrawingTool.circle:
        return Icons.circle_outlined;
      case DrawingTool.arrow:
        return Icons.arrow_right_alt;
      case DrawingTool.text:
        return Icons.text_fields;
      case DrawingTool.highlighter:
        return Icons.highlight;
      default:
        return Icons.edit;
    }
  }

  IconData _getFileIcon(SuperBoardFileType fileType) {
    switch (fileType) {
      case SuperBoardFileType.pdf:
        return Icons.picture_as_pdf;
      case SuperBoardFileType.ppt:
      case SuperBoardFileType.pptx:
        return Icons.slideshow;
      case SuperBoardFileType.doc:
      case SuperBoardFileType.docx:
        return Icons.description;
      case SuperBoardFileType.image:
        return Icons.image;
      default:
        return Icons.insert_drive_file;
    }
  }

  void _showColorPicker() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pick Color'),
        content: SingleChildScrollView(
          child: BlockPicker(
            pickerColor: brushColor,
            onColorChanged: (Color color) => setState(() => brushColor = color),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

// Simple color picker widget
class BlockPicker extends StatelessWidget {
  final Color pickerColor;
  final Function(Color) onColorChanged;

  const BlockPicker({
    super.key,
    required this.pickerColor,
    required this.onColorChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = [
      Colors.black,
      Colors.white,
      Colors.red,
      Colors.green,
      Colors.blue,
      Colors.yellow,
      Colors.orange,
      Colors.purple,
      Colors.pink,
      Colors.brown,
      Colors.grey,
      Colors.cyan,
    ];

    return Wrap(
      children: colors
          .map(
            (color) => GestureDetector(
              onTap: () => onColorChanged(color),
              child: Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: pickerColor == color ? Colors.black : Colors.grey,
                    width: pickerColor == color ? 3 : 1,
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

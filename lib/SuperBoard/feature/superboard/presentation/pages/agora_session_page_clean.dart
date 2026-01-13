import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:file_picker/file_picker.dart';

import '../../config.dart';
import '../../../../token_helper.dart' as token_helper;
import '../../../../core/enums.dart';
import '../../data/models/connected_user.dart';
import '../../data/models/drawing_stroke.dart';
import '../../data/models/shared_file.dart';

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
  bool isLocalVideoEnabled = true; // Auto-enable video
  bool isLocalAudioEnabled = true; // Auto-enable audio
  bool isVideoCallActive = false;

  // Whiteboard
  final List<Map<String, dynamic>> whiteboardList = [];
  String currentWhiteboardName = 'Default Whiteboard';
  int activeWhiteboardIndex = 0;
  List<DrawingStroke> drawingStrokes = [];
  final Map<String, List<DrawingStroke>> pendingStrokeChunks = {};

  // Drawing state
  DrawingTool currentTool = DrawingTool.pen;
  Color brushColor = Colors.black;
  double brushSize = 4.0;
  List<Offset>? currentPath;
  Offset? shapeStartPoint;
  bool isWhiteboardActive = false;

  // File sharing
  List<SharedFile> sharedFiles = [];

  @override
  void initState() {
    super.initState();
    userID = _generateUserId();
    channelName = widget.joinRoomId ?? _generateChannelName();
    _initializeSession();
  }

  @override
  void dispose() {
    _cleanup();
    super.dispose();
  }

  String _generateUserId() {
    return 'user_${DateTime.now().millisecondsSinceEpoch}';
  }

  String _generateChannelName() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(
      8,
      (index) => chars[math.Random().nextInt(chars.length)],
    ).join();
  }

  Future<void> _initializeSession() async {
    print('🚀 Starting session initialization...');
    await _requestPermissions();
    await _initializeAgora();
    await _joinChannel();
  }

  Future<void> _requestPermissions() async {
    await [Permission.microphone, Permission.camera].request();
  }

  Future<void> _initializeAgora() async {
    try {
      print('🔧 Creating Agora RTC Engine...');
      _rtcEngine = createAgoraRtcEngine();

      await _rtcEngine.initialize(
        RtcEngineContext(
          appId: AgoraConfig.appID,
          channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        ),
      );

      _rtcEngine.registerEventHandler(
        RtcEngineEventHandler(
          onJoinChannelSuccess: (connection, elapsed) {
            print('✅ Successfully joined channel: ${connection.channelId}');
            setState(() => isInChannel = true);
          },
          onUserJoined: (connection, uid, elapsed) {
            print('👤 User joined: $uid');
            setState(() {
              remoteUids.add(uid);
              connectedUsers.add(
                ConnectedUser(
                  uid: uid,
                  userId: 'user_$uid',
                  userName: widget.role == UserRole.host
                      ? 'Student $uid'
                      : 'Teacher $uid',
                  role: widget.role == UserRole.host
                      ? UserRole.student
                      : UserRole.host,
                  joinTime: DateTime.now(),
                  isVideoEnabled: true,
                  isAudioEnabled: true,
                ),
              );
            });
          },
          onUserOffline: (connection, uid, reason) {
            print('👋 User left: $uid');
            setState(() {
              remoteUids.remove(uid);
              connectedUsers.removeWhere((user) => user.uid == uid);
            });
          },
          onLocalVideoStats: (source, stats) {
            // Handle video stats if needed
          },
          onRemoteVideoStats: (connection, stats) {
            // Handle remote video stats if needed
          },
        ),
      );

      await _rtcEngine.enableAudio();
      await _rtcEngine.enableVideo();
      await _rtcEngine.setClientRole(
        role: ClientRoleType.clientRoleBroadcaster,
      );
      isEngineCreated = true;
      print('✅ Agora RTC Engine initialized successfully');
    } catch (e) {
      print('❌ Error initializing Agora: $e');
      _showError('Failed to initialize video system: ${e.toString()}');
    }
  }

  Future<void> _joinChannel() async {
    try {
      print('🔗 Joining channel: $channelName');

      final stableUid = await token_helper.AgoraTokenHelper.getStableUid(
        userRole: widget.role == UserRole.host ? 'host' : 'student',
      );
      setState(() => uid = stableUid);
      print('🆔 Using UID: $stableUid');

      String? token;
      try {
        token = await token_helper.AgoraTokenHelper.fetchRtcToken(
          appId: AgoraConfig.appID,
          appCertificate: AgoraConfig.appCertificate,
          channelName: channelName,
          uid: uid,
        );
        print('🎫 Token acquired: ${token != null ? 'Yes' : 'None'}');
      } catch (e) {
        print('⚠️ Could not fetch token: $e. Joining without token.');
      }

      final options = ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
        publishCameraTrack: true,
        publishMicrophoneTrack: true,
        autoSubscribeAudio: true,
        autoSubscribeVideo: true,
      );

      await _rtcEngine.joinChannel(
        token: token ?? '',
        channelId: channelName,
        uid: stableUid,
        options: options,
      );
      print('📡 Join channel request sent');
    } catch (e) {
      print('❌ Error joining channel: $e');
      _showError('Failed to join session: ${e.toString()}');
    }
  }

  Future<void> _cleanup() async {
    print('🧹 Cleaning up session...');
    if (isEngineCreated) {
      await _rtcEngine.leaveChannel();
      await _rtcEngine.release();
    }
  }

  void _showError(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
    );
  }

  void _toggleVideo() {
    setState(() {
      isLocalVideoEnabled = !isLocalVideoEnabled;
      _rtcEngine.muteLocalVideoStream(!isLocalVideoEnabled);
    });
  }

  void _toggleAudio() {
    setState(() {
      isLocalAudioEnabled = !isLocalAudioEnabled;
      _rtcEngine.muteLocalAudioStream(!isLocalAudioEnabled);
    });
  }

  void _switchToWhiteboard() {
    setState(() {
      currentScreen = ScreenMode.whiteboard;
    });
  }

  void _switchToVideo() {
    setState(() {
      currentScreen = ScreenMode.videoConference;
    });
  }

  void _showParticipantsPanel() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[600],
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.people, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    'Participants (${connectedUsers.length + 1})',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            // Participants list
            Container(
              constraints: const BoxConstraints(maxHeight: 300),
              child: ListView(
                shrinkWrap: true,
                children: [
                  // Current user (self)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue[600],
                      child: Text(
                        (widget.role == UserRole.host ? 'T' : 'S'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      widget.role == UserRole.host
                          ? 'Teacher (You)'
                          : 'Student (You)',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isLocalAudioEnabled ? Icons.mic : Icons.mic_off,
                          color: isLocalAudioEnabled
                              ? Colors.green
                              : Colors.red,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          isLocalVideoEnabled
                              ? Icons.videocam
                              : Icons.videocam_off,
                          color: isLocalVideoEnabled
                              ? Colors.green
                              : Colors.red,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  // Remote users
                  ...connectedUsers.map(
                    (user) => ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.grey[600],
                        child: Text(
                          user.userName.substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(user.userName),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            user.isAudioEnabled ? Icons.mic : Icons.mic_off,
                            color: user.isAudioEnabled
                                ? Colors.green
                                : Colors.red,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            user.isVideoEnabled
                                ? Icons.videocam
                                : Icons.videocam_off,
                            color: user.isVideoEnabled
                                ? Colors.green
                                : Colors.red,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showFileBrowser() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles();
      if (result != null) {
        final file = SharedFile(
          id: 'file_${DateTime.now().millisecondsSinceEpoch}',
          fileName: result.files.single.name,
          filePath: result.files.single.path ?? '',
          fileType: _getFileType(result.files.single.name),
          fileSize: result.files.single.size,
          uploadedBy: widget.role == UserRole.host ? 'Teacher' : 'Student',
          uploadTime: DateTime.now(),
          status: FileShareStatus.shared,
        );
        setState(() {
          sharedFiles.add(file);
        });
        _showMessage('File shared: ${file.fileName}');
      }
    } catch (e) {
      _showError('Error sharing file: ${e.toString()}');
    }
  }

  void _showMessage(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
    );
  }

  SuperBoardFileType _getFileType(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    switch (extension) {
      case 'pdf':
        return SuperBoardFileType.pdf;
      case 'ppt':
      case 'pptx':
        return SuperBoardFileType.pptx;
      case 'doc':
      case 'docx':
        return SuperBoardFileType.docx;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'bmp':
      case 'webp':
        return SuperBoardFileType.image;
      default:
        return SuperBoardFileType.unknown;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[850], // Professional dark background
      appBar: AppBar(
        title: Text(
          widget.role == UserRole.host ? 'Host Session' : 'Student Session',
        ),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
        actions: [
          // Participants button for all users
          Stack(
            children: [
              IconButton(
                onPressed: _showParticipantsPanel,
                icon: const Icon(Icons.people),
                tooltip: 'Participants',
              ),
              if (connectedUsers.length > 1)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${connectedUsers.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (widget.role == UserRole.host) ...[
            IconButton(
              onPressed: _showFileBrowser,
              icon: const Icon(Icons.attach_file),
              tooltip: 'Share Files',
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
      child: remoteUids.isEmpty ? _buildWaitingView() : _buildVideoGrid(),
    );
  }

  Widget _buildWaitingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isLocalVideoEnabled) ...[
            Container(
              width: 250,
              height: 180,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AgoraVideoView(
                  controller: VideoViewController(
                    rtcEngine: _rtcEngine,
                    canvas: const VideoCanvas(uid: 0),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.role == UserRole.host ? 'Teacher (You)' : 'Student (You)',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
          ],
          const CircularProgressIndicator(color: Colors.white),
          const SizedBox(height: 16),
          Text(
            widget.role == UserRole.host
                ? 'Waiting for students to join...'
                : 'Connecting to teacher...',
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            'Room ID: $channelName',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoGrid() {
    final totalParticipants = connectedUsers.length + 1; // +1 for local user

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final screenHeight = constraints.maxHeight;

        // Responsive grid configuration based on participant count and screen size
        int crossAxisCount;
        double childAspectRatio;

        if (totalParticipants <= 2) {
          // 1-2 participants: Single column, larger cards
          crossAxisCount = 1;
          childAspectRatio = 16 / 9;
        } else if (totalParticipants <= 4) {
          // 3-4 participants: 2 columns
          crossAxisCount = 2;
          childAspectRatio = 16 / 9;
        } else if (totalParticipants <= 6) {
          // 5-6 participants: 2 columns, slightly more compact
          crossAxisCount = 2;
          childAspectRatio = 1.4; // More square-ish for better fit
        } else if (totalParticipants <= 9) {
          // 7-9 participants: 3 columns
          crossAxisCount = 3;
          childAspectRatio = 1.2;
        } else {
          // 10+ participants: 3-4 columns based on screen width
          crossAxisCount = screenWidth > 600 ? 4 : 3;
          childAspectRatio = 1.0; // Square cards for many participants
        }

        // Calculate if we need scrolling
        final cardWidth =
            (screenWidth - 24 - (crossAxisCount - 1) * 8) / crossAxisCount;
        final cardHeight = cardWidth / childAspectRatio;
        final rows = (totalParticipants / crossAxisCount).ceil();
        final totalGridHeight =
            rows * cardHeight + (rows - 1) * 8 + 16; // spacing + padding

        final needsScrolling = totalGridHeight > screenHeight;

        return Padding(
          padding: const EdgeInsets.all(8.0),
          child: needsScrolling
              ? _buildScrollableVideoGrid(
                  crossAxisCount,
                  childAspectRatio,
                  totalParticipants,
                )
              : _buildFixedVideoGrid(
                  crossAxisCount,
                  childAspectRatio,
                  totalParticipants,
                ),
        );
      },
    );
  }

  Widget _buildScrollableVideoGrid(
    int crossAxisCount,
    double childAspectRatio,
    int totalParticipants,
  ) {
    return SingleChildScrollView(
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          childAspectRatio: childAspectRatio,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemCount: totalParticipants,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _buildLocalVideoTile();
          } else {
            final user = connectedUsers[index - 1];
            return _buildRemoteVideoTile(user);
          }
        },
      ),
    );
  }

  Widget _buildFixedVideoGrid(
    int crossAxisCount,
    double childAspectRatio,
    int totalParticipants,
  ) {
    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: childAspectRatio,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: totalParticipants,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _buildLocalVideoTile();
        } else {
          final user = connectedUsers[index - 1];
          return _buildRemoteVideoTile(user);
        }
      },
    );
  }

  Widget _buildLocalVideoTile() {
    final userName = widget.role == UserRole.host
        ? 'Teacher (You)'
        : 'Student (You)';
    final userColor = widget.role == UserRole.host
        ? Colors.orange
        : Colors.blue;

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: userColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: double.infinity,
              height: double.infinity,
              child: AgoraVideoView(
                controller: VideoViewController(
                  rtcEngine: _rtcEngine,
                  canvas: const VideoCanvas(uid: 0),
                ),
              ),
            ),
          ),
          // Professional name overlay at bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    widget.role == UserRole.host ? Icons.school : Icons.person,
                    color: Colors.white,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      userName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isLocalAudioEnabled)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.mic_off,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                const SizedBox(width: 4),
                if (!isLocalVideoEnabled)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.videocam_off,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemoteVideoTile(ConnectedUser user) {
    final userColor = user.role == UserRole.host ? Colors.orange : Colors.green;
    final roleIcon = user.role == UserRole.host ? Icons.school : Icons.person;

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[850],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: userColor.withOpacity(0.6), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: double.infinity,
              height: double.infinity,
              child: AgoraVideoView(
                controller: VideoViewController.remote(
                  rtcEngine: _rtcEngine,
                  canvas: VideoCanvas(
                    uid: user.uid,
                    renderMode: RenderModeType.renderModeHidden,
                  ),
                  connection: RtcConnection(channelId: channelName),
                ),
                onAgoraVideoViewCreated: (viewId) {
                  print(
                    '📹 Remote video view created for ${user.userName} (UID: ${user.uid})',
                  );
                  // Ensure remote video subscription immediately
                  _rtcEngine.muteRemoteVideoStream(uid: user.uid, mute: false);
                  _rtcEngine.setRemoteVideoStreamType(
                    uid: user.uid,
                    streamType: VideoStreamType.videoStreamHigh,
                  );
                },
              ),
            ),
          ),
          // Professional name overlay at bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Icon(roleIcon, color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      user.userName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!user.isAudioEnabled)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.mic_off,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                const SizedBox(width: 4),
                if (!user.isVideoEnabled)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.videocam_off,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
              ],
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
                  startPoint: shapeStartPoint,
                ),
                size: Size.infinite,
              ),
            ),
          ),

          // Shared files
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
            min: 1,
            max: 20,
            divisions: 19,
            onChanged: (value) => setState(() => brushSize = value),
          ),

          const Spacer(),

          // Clear button
          IconButton(
            onPressed: _clearWhiteboard,
            icon: const Icon(Icons.clear_all),
            tooltip: 'Clear Whiteboard',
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
        color: Colors.grey[100],
        border: const Border(top: BorderSide(color: Colors.grey)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Shared Files:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: sharedFiles.length,
              itemBuilder: (context, index) {
                final file = sharedFiles[index];
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.attach_file, size: 20),
                      const SizedBox(height: 4),
                      Text(
                        file.fileName,
                        style: const TextStyle(fontSize: 10),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        border: const Border(top: BorderSide(color: Colors.grey)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Video toggle
          CircleAvatar(
            backgroundColor: isLocalVideoEnabled ? Colors.blue : Colors.red,
            child: IconButton(
              onPressed: _toggleVideo,
              icon: Icon(
                isLocalVideoEnabled ? Icons.videocam : Icons.videocam_off,
                color: Colors.white,
              ),
            ),
          ),

          // Audio toggle
          CircleAvatar(
            backgroundColor: isLocalAudioEnabled ? Colors.blue : Colors.red,
            child: IconButton(
              onPressed: _toggleAudio,
              icon: Icon(
                isLocalAudioEnabled ? Icons.mic : Icons.mic_off,
                color: Colors.white,
              ),
            ),
          ),

          // Screen mode toggle
          CircleAvatar(
            backgroundColor: Colors.green,
            child: IconButton(
              onPressed: currentScreen == ScreenMode.videoConference
                  ? _switchToWhiteboard
                  : _switchToVideo,
              icon: Icon(
                currentScreen == ScreenMode.videoConference
                    ? Icons.draw
                    : Icons.videocam,
                color: Colors.white,
              ),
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
      case DrawingTool.highlighter:
        return Icons.highlight;
      case DrawingTool.rect:
        return Icons.rectangle_outlined;
      case DrawingTool.circle:
        return Icons.circle_outlined;
      case DrawingTool.line:
        return Icons.remove;
      case DrawingTool.arrow:
        return Icons.arrow_forward;
      case DrawingTool.text:
        return Icons.text_fields;
      default:
        return Icons.edit;
    }
  }

  void _showColorPicker() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pick a color'),
        content: BlockPicker(
          pickerColor: brushColor,
          onColorChanged: (color) => setState(() => brushColor = color),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _clearWhiteboard() {
    setState(() {
      drawingStrokes.clear();
      currentPath = null;
      shapeStartPoint = null;
    });
  }

  void _onPanStart(DragStartDetails details) {
    if (widget.role != UserRole.host) return;

    final localPosition = details.localPosition;
    setState(() {
      if (currentTool == DrawingTool.pen ||
          currentTool == DrawingTool.highlighter) {
        currentPath = [localPosition];
      } else {
        shapeStartPoint = localPosition;
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (widget.role != UserRole.host) return;

    final localPosition = details.localPosition;
    setState(() {
      if (currentTool == DrawingTool.pen ||
          currentTool == DrawingTool.highlighter) {
        currentPath?.add(localPosition);
      }
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (widget.role != UserRole.host) return;

    setState(() {
      if (currentPath != null && currentPath!.isNotEmpty) {
        drawingStrokes.add(
          DrawingStroke(
            id: 'stroke_${DateTime.now().millisecondsSinceEpoch}',
            points: List.from(currentPath!),
            color: brushColor,
            strokeWidth: brushSize,
            tool: currentTool,
            userId: 'current_user',
            timestamp: DateTime.now(),
          ),
        );
        currentPath = null;
      } else if (shapeStartPoint != null) {
        // Handle shape drawing completion
        shapeStartPoint = null;
      }
    });
  }
}

/// Custom painter for whiteboard drawing
class WhiteboardPainter extends CustomPainter {
  final List<DrawingStroke> strokes;
  final List<Offset>? currentPath;
  final Color currentColor;
  final double currentStrokeWidth;
  final DrawingTool currentTool;
  final Offset? startPoint;

  WhiteboardPainter({
    required this.strokes,
    this.currentPath,
    required this.currentColor,
    required this.currentStrokeWidth,
    required this.currentTool,
    this.startPoint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw completed strokes
    for (final stroke in strokes) {
      _drawStroke(canvas, stroke);
    }

    // Draw current stroke
    if (currentPath != null && currentPath!.isNotEmpty) {
      final currentStroke = DrawingStroke(
        id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
        points: currentPath!,
        color: currentColor,
        strokeWidth: currentStrokeWidth,
        tool: currentTool,
        userId: 'current_user',
        timestamp: DateTime.now(),
      );
      _drawStroke(canvas, currentStroke);
    }
  }

  void _drawStroke(Canvas canvas, DrawingStroke stroke) {
    if (stroke.points.isEmpty) return;

    final paint = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (stroke.tool) {
      case DrawingTool.pen:
        paint.style = PaintingStyle.stroke;
        break;
      case DrawingTool.highlighter:
        paint.style = PaintingStyle.stroke;
        paint.color = stroke.color.withOpacity(0.5);
        break;
      case DrawingTool.rect:
        paint.style = PaintingStyle.stroke;
        if (stroke.points.length >= 2) {
          final rect = Rect.fromPoints(stroke.points.first, stroke.points.last);
          canvas.drawRect(rect, paint);
        }
        return;
      case DrawingTool.circle:
        paint.style = PaintingStyle.stroke;
        if (stroke.points.length >= 2) {
          final center = stroke.points.first;
          final radius = (stroke.points.last - center).distance;
          canvas.drawCircle(center, radius, paint);
        }
        return;
      case DrawingTool.line:
        paint.style = PaintingStyle.stroke;
        if (stroke.points.length >= 2) {
          canvas.drawLine(stroke.points.first, stroke.points.last, paint);
        }
        return;
      case DrawingTool.arrow:
        paint.style = PaintingStyle.stroke;
        if (stroke.points.length >= 2) {
          _drawArrow(canvas, stroke.points.first, stroke.points.last, paint);
        }
        return;
      default:
        paint.style = PaintingStyle.stroke;
    }

    // Draw path for pen and highlighter
    final path = Path();
    path.moveTo(stroke.points.first.dx, stroke.points.first.dy);
    for (int i = 1; i < stroke.points.length; i++) {
      path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  void _drawArrow(Canvas canvas, Offset start, Offset end, Paint paint) {
    canvas.drawLine(start, end, paint);

    const arrowLength = 10.0;
    const arrowAngle = math.pi / 6;

    final angle = math.atan2(end.dy - start.dy, end.dx - start.dx);

    final arrowPoint1 = Offset(
      end.dx - arrowLength * math.cos(angle - arrowAngle),
      end.dy - arrowLength * math.sin(angle - arrowAngle),
    );

    final arrowPoint2 = Offset(
      end.dx - arrowLength * math.cos(angle + arrowAngle),
      end.dy - arrowLength * math.sin(angle + arrowAngle),
    );

    canvas.drawLine(end, arrowPoint1, paint);
    canvas.drawLine(end, arrowPoint2, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

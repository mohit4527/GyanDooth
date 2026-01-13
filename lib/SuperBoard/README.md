# 🎯 SuperBoard Module

## 📋 Overview

SuperBoard is a comprehensive **collaborative whiteboard and video conferencing module** built with Flutter and powered by **ZEGO Cloud SDK**. It enables real-time collaboration between teachers (hosts) and students with integrated video calling, interactive whiteboard, and real-time drawing synchronization.

### ✨ Key Features
- 🎥 **Real-time Video Conferencing** - Multi-participant video calls with audio/video controls
- 📝 **Interactive Whiteboard** - Real-time collaborative drawing and annotation tools
- 👥 **Role-based Access** - Separate Host and Student roles with different permissions
- 🎨 **Rich Drawing Tools** - Pen, shapes, text, highlighter, eraser with customizable colors and sizes
- 🔄 **Real-time Sync** - Instant synchronization of all drawing actions across participants
- 📱 **Cross-platform** - Works seamlessly across different devices and screen sizes

---

## 🏗️ Architecture Structure

```
SuperBoard/
├── 📁 core/                          # Core definitions and enums
│   └── enums.dart                     # Central enums (UserRole, ScreenMode, DrawingTool, etc.)
│
├── 📁 feature/superboard/             # Main SuperBoard feature implementation
│   ├── 📁 data/                       # Data layer (models, repositories)
│   │   └── 📁 models/
│   │       ├── connected_user.dart    # User model with role and video/audio state
│   │       └── drawing_stroke.dart    # Drawing stroke model with chunking support
│   │
│   └── 📁 presentation/               # Presentation layer (UI, widgets, pages)
│       ├── 📁 pages/
│       │   ├── role_selection_page.dart  # Entry point for role selection
│       │   └── session_page.dart         # Main session with video + whiteboard
│       └── 📁 widgets/
│           └── whiteboard_painter.dart   # Custom painter for drawing canvas
│
├── config.dart                       # ZEGO configuration and app settings
├── token_helper.dart                 # Authentication token generation utilities
├── superboard_module.dart            # Public API and main entry point
└── README.md                         # This documentation file
```

---

## 🔄 Application Flow

### 1. **Module Initialization**
```dart
SuperBoardModule() → RoleSelectionPage()
```

### 2. **Role Selection Flow**
```
RoleSelectionPage
├── Host Role Selected → MainSessionPage(role: UserRole.host)
└── Student Role Selected → Room Join Dialog → MainSessionPage(role: UserRole.student, joinRoomId: roomId)
```

### 3. **Session Flow**
```
MainSessionPage
├── ZEGO Engine Initialization
├── Room Login & User Authentication
├── Video Conference Setup
├── Real-time Message Handling
└── Whiteboard Collaboration
```

### 4. **Data Flow Architecture**
```
User Input → Local State Update → ZEGO Message Broadcast → Remote State Sync → UI Update
```

---

## 📊 Core Components

### 🎭 **Enums (Core Definitions)**

| Enum | Values | Description |
|------|--------|-------------|
| `UserRole` | `host`, `student` | Defines user permissions and capabilities |
| `ScreenMode` | `videoConference`, `whiteboard` | Current active screen mode |
| `DrawingTool` | `pen`, `text`, `line`, `rect`, `circle`, `arrow`, `eraser`, `highlighter` | Available drawing tools |
| `DrawingMode` | `draw`, `scroll`, `none` | Interaction mode on whiteboard |

### 👤 **User Management**

**ConnectedUser Model:**
- User identification (ID, name, role)
- Connection timestamp
- Video/Audio status tracking
- JSON serialization for network transfer

### 🎨 **Drawing System**

**DrawingStroke Model:**
- Unique stroke identification
- Point collection with coordinates
- Drawing tool and styling information
- Chunking system for large strokes (network optimization)
- Support for shapes, text, and freehand drawing

---

## 🚀 Integration Guide

### **Basic Integration**
```dart
import 'package:your_app/SuperBoard/superboard_module.dart';

class MyScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SuperBoardModule(); // Shows role selection
  }
}
```

### **Direct Role Navigation**
```dart
import 'package:your_app/SuperBoard/superboard_module.dart';

// Navigate directly as host
Navigator.push(context, MaterialPageRoute(
  builder: (_) => const MainSessionPage(role: UserRole.host),
));

// Join as student with room ID
Navigator.push(context, MaterialPageRoute(
  builder: (_) => const MainSessionPage(
    role: UserRole.student,
    joinRoomId: "room_123",
  ),
));
```

---

## ⚙️ Configuration

### **ZEGO Setup** (`config.dart`)
```dart
class ZegoConfig {
  static const int appID = YOUR_APP_ID;           // Replace with your ZEGO App ID
  static const String appSign = "YOUR_APP_SIGN";  // Replace with your App Sign
  
  // Room and drawing configurations
  static const String defaultRoomPrefix = "superboard_room_";
  static const double defaultBrushSize = 4.0;
  static const int maxDrawingPoints = 5000;
}
```

### **Required Permissions**
- 📸 **Camera** - For video conferencing
- 🎤 **Microphone** - For audio communication
- 💾 **Storage** - For potential file operations

---

## 🔧 Technical Features

### **Real-time Synchronization**
- **Message Broadcasting**: Uses ZEGO's real-time messaging for drawing sync
- **Chunking System**: Large strokes are split into smaller chunks for optimal network transfer
- **State Management**: Efficient local and remote state synchronization

### **Drawing Optimization**
- **Stroke Chunking**: Breaks large drawings into manageable network packets
- **Custom Painter**: Optimized rendering with Flutter's CustomPainter
- **Tool Variety**: Supports multiple drawing tools with different behaviors

### **Video Integration**
- **Multi-participant Support**: Host and multiple students in video calls
- **Stream Management**: Automatic handling of video/audio streams
- **Permission Handling**: Robust camera and microphone permission management

---

## 📱 User Experience Flow

### **Host Experience:**
1. Select "Join as Host" → Auto-creates room → Share Room ID
2. Start video call with students
3. Control whiteboard visibility for all participants
4. Draw and annotate in real-time
5. Manage participant video/audio permissions

### **Student Experience:**
1. Select "Join as Student" → Enter Room ID → Join session
2. Participate in video call
3. Access whiteboard when host enables it
4. Collaborate in real-time drawing
5. View host's annotations and drawings

---

## 🔐 Security & Authentication

- **Token-based Authentication**: Uses ZEGO's token system for secure room access
- **Role-based Permissions**: Different capabilities for hosts vs students
- **Room-based Isolation**: Each session is isolated in separate rooms

---

## 📦 Dependencies

### **Core Dependencies:**
- `flutter` - UI framework
- `zego_express_engine` - Video conferencing and real-time messaging
- `permission_handler` - Device permission management
- `fluttertoast` - User notifications
- `crypto` - Token generation utilities

---

## 🎯 Use Cases

### **Educational Scenarios:**
- 👩‍🏫 **Online Teaching** - Teachers can conduct live classes with whiteboard
- 📚 **Tutoring Sessions** - One-on-one or group tutoring with visual aids
- 🎓 **Collaborative Learning** - Students working together on problems
- 📝 **Digital Classroom** - Complete virtual classroom experience

### **Business Applications:**
- 💼 **Remote Meetings** - Team collaboration with visual brainstorming
- 📊 **Presentations** - Interactive presentations with real-time annotations
- 🤝 **Client Consultations** - Visual explanation of concepts and ideas

---

## 🔮 Future Enhancements

- 📄 **File Sharing** - Support for document and image sharing
- 💾 **Session Recording** - Record and save collaboration sessions
- 🔄 **Session Replay** - Playback of drawing sequences
- 📱 **Mobile Optimization** - Enhanced mobile drawing experience
- 🎨 **Advanced Tools** - More drawing tools and effects

---

## 🐛 Troubleshooting

### **Common Issues:**

1. **ZEGO Connection Fails**
   - Verify `appID` and `appSign` in `config.dart`
   - Check internet connectivity
   - Ensure permissions are granted

2. **Drawing Not Syncing**
   - Check room connection status
   - Verify message broadcasting is working
   - Ensure both users are in same room

3. **Video Not Working**
   - Grant camera/microphone permissions
   - Check device compatibility
   - Verify ZEGO stream setup

---

## 📞 Support

For technical support and feature requests:
- 📧 **Email**: support@gyandooth.com
- 📚 **Documentation**: [ZEGO Flutter SDK Docs](https://docs.zegocloud.com/flutter)
- 🐛 **Issues**: Report bugs through your project management system

---

*Built with ❤️ using Flutter and ZEGO Cloud SDK*
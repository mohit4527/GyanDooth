// Central enums used across the SuperBoard feature.

/// User role in a session
enum UserRole { host, student }

/// Screen currently displayed inside the session page
enum ScreenMode { videoConference, whiteboard, imageDisplay }

/// Drawing tool types available on whiteboard
enum DrawingTool {
  none,
  pen,
  text,
  line,
  rect,
  circle,
  arrow,
  eraser,
  highlighter,
}

/// Interaction mode on whiteboard surface
enum DrawingMode { draw, scroll, none }

/// File types supported for upload
enum SuperBoardFileType { pdf, ppt, pptx, doc, docx, image, unknown }

/// File sharing status
enum FileShareStatus { uploading, uploaded, sharing, shared, error }

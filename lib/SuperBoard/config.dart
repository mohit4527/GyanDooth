class AgoraConfig {
  // Agora App credentials - From Gyan Dooth project
  static const String appID =
      "f51ece45c18e4d78bc317d201b6bc904"; // Gyan Dooth App ID
  static const String appCertificate =
      "84e917aaf141435fb7f1814ec18ae50e"; // Primary Certificate

  // Default room and user settings
  static const String defaultChannelPrefix = "superboard_channel_";
  static const String defaultUserPrefix = "user_";
  static const int defaultPageCount = 5;

  // Drawing settings
  static const double defaultBrushSize = 4.0;
  static const double minBrushSize = 1.0;
  static const double maxBrushSize = 20.0;

  // Real-time sync settings
  static const int maxDrawingPoints = 5000; // Maximum points per stroke
  static const int messageRetryCount = 4;
  static const int messageTimeoutMs = 50000;

  // File upload settings
  static const int maxFileSize = 10 * 1024 * 1024; // 10MB
  static const List<String> supportedFileTypes = [
    'pdf',
    'ppt',
    'pptx',
    'doc',
    'docx',
    'jpg',
    'jpeg',
    'png',
    'gif',
    'bmp',
  ];
}

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class YouTubeLiveStreamWebView extends StatefulWidget {
  final String youtubeUrl;
  final String title;

  const YouTubeLiveStreamWebView({
    super.key,
    required this.youtubeUrl,
    required this.title,
  });

  @override
  State<YouTubeLiveStreamWebView> createState() =>
      _YouTubeLiveStreamWebViewState();
}

class _YouTubeLiveStreamWebViewState extends State<YouTubeLiveStreamWebView> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeWebView();
  }

  void _initializeWebView() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            // Update loading progress
          },
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
            });
          },
          onPageFinished: (String url) {
            setState(() {
              _isLoading = false;
            });
            // Inject CSS to hide YouTube navigation and other elements
            _injectRestrictiveCSS();
          },
          onWebResourceError: (WebResourceError error) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error loading stream: ${error.description}'),
                backgroundColor: Colors.red,
              ),
            );
          },
          onNavigationRequest: (NavigationRequest request) {
            // Allow only YouTube video URLs and related functionality
            if (request.url.contains('youtube.com/watch') ||
                request.url.contains('youtube.com/embed') ||
                request.url.contains('youtube.com/live_chat') ||
                request.url.contains('youtubei.googleapis.com') ||
                request.url.contains('youtube.com/api/') ||
                request.url.contains('youtube.com/youtubei/') ||
                request.url.startsWith('https://www.youtube.com/live_chat')) {
              return NavigationDecision.navigate;
            }
            // Block navigation to other YouTube pages or external sites
            return NavigationDecision.prevent;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.youtubeUrl));
  }

  void _injectRestrictiveCSS() {
    // Inject CSS to hide YouTube elements that we don't want users to access
    _controller.runJavaScript('''
      // Hide YouTube header/navigation
      var header = document.querySelector('#masthead');
      if (header) header.style.display = 'none';
      
      // Hide YouTube sidebar/recommendations
      var sidebar = document.querySelector('#secondary');
      if (sidebar) sidebar.style.display = 'none';
      
      // Hide suggested videos overlay
      var suggestions = document.querySelectorAll('.ytp-endscreen-content, .ytp-ce-element, .ytp-cards-teaser');
      suggestions.forEach(function(el) { el.style.display = 'none'; });
      
      // Hide YouTube logo and other navigation elements
      var logo = document.querySelector('#logo');
      if (logo) logo.style.display = 'none';
      
      // Hide menu button
      var menu = document.querySelector('#guide-button');
      if (menu) menu.style.display = 'none';
      
      // Hide search box
      var search = document.querySelector('#search');
      if (search) search.style.display = 'none';
      
      // Make video player take full width
      var player = document.querySelector('#player');
      if (player) {
        player.style.width = '100%';
        player.style.maxWidth = '100%';
      }
      
      // Hide description and comments section for mobile
      var description = document.querySelector('#description');
      if (description) description.style.display = 'none';
      
      var comments = document.querySelector('#comments');
      if (comments) comments.style.display = 'none';
      
      // Keep only the live chat if available
      var chatFrame = document.querySelector('iframe[src*="live_chat"]');
      if (chatFrame) {
        chatFrame.style.display = 'block';
        chatFrame.style.width = '100%';
      }
    ''');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.red,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              _controller.reload();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.red, strokeWidth: 3),
                  SizedBox(height: 16),
                  Text(
                    'Loading live stream...',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

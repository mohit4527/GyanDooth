import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../providers/material_provider.dart';
import '../../services/session_manager.dart';
import '../../services/material_api_service.dart';
import '../../services/payment_service.dart';
import '../VideoPlayerScreen.dart';

class StudyMaterialsScreen extends ConsumerStatefulWidget {
  const StudyMaterialsScreen({super.key});

  @override
  ConsumerState<StudyMaterialsScreen> createState() =>
      _StudyMaterialsScreenState();
}

class _StudyMaterialsScreenState extends ConsumerState<StudyMaterialsScreen> {
  // Subscription state
  String subscriptionStatus = 'inactive';

  // Razorpay payment fields
  late Razorpay _razorpay;
  bool isProcessingPayment = false;
  String? currentOrderId;
  List<Map<String, dynamic>> availablePlans = [];
  bool isLoadingPlans = false;
  String? selectedPlanId;

  // Filter dropdown values
  String? selectedClass;
  String? selectedSubject;
  String? selectedTopics;
  String? selectedResource;
  final List<String> _subjects = [
    'Math',
    'Physics',
    'Chemistry',
    'Biology',
    'English',
    'History',
  ];
  final List<String> _classes = [
    'Class 6',
    'Class 7',
    'Class 8',
    'Class 9',
    'Class 10',
    'Class 11',
    'Class 12',
  ];
  final List<String> _resources = ['All', 'Videos', 'PDFs', 'Quizzes'];
  final List<String> _studentTopics = [
    "One Video Overview",
    "Zero to Hero",
    "Study Guide",
    "Chapter Overview",
    "Important Questions",
    "Formula Sheet",
    "Concept Builder",
    "Quick Revision",
    "Previous Year Papers",
    "Doubt Solving Session",
    "Assignment Practice",
    "MCQ Test Series",
    "Crash Course",
    "Topic-wise Explanation",
    "Step-by-Step Solutions",
    "Exam Preparation Tips",
    "Interactive Quiz",
    "Daily Challenge",
    "Notes & Summaries",
    "Live Class Recording",
  ];

  @override
  void initState() {
    super.initState();
    _initializeRazorpay();
    _checkSubscriptionStatus();
    _loadPlans();
    // Fetch materials when screen loads
    _loadMaterials();
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  // 💳 Initialize Razorpay
  void _initializeRazorpay() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  // 🎉 Handle Razorpay payment success
  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    print('🎉 Material Subscription Payment Success: ${response.paymentId}');
    print('📧 Order ID: ${response.orderId}');
    print('🔐 Signature: ${response.signature}');

    setState(() {
      isProcessingPayment = true;
    });

    _verifySubscriptionPayment(response);
  }

  // ❌ Handle Razorpay payment error
  void _handlePaymentError(PaymentFailureResponse response) {
    print('❌ Payment Error: ${response.code} - ${response.message}');
    setState(() {
      isProcessingPayment = false;
    });

    if (mounted) {
      Fluttertoast.showToast(
        msg: '❌ Payment Failed: ${response.message ?? 'Unknown error'}',
        backgroundColor: Colors.red,
      );
    }
  }

  // 🏦 Handle external wallet
  void _handleExternalWallet(ExternalWalletResponse response) {
    print('🏦 External Wallet: ${response.walletName}');
    setState(() {
      isProcessingPayment = false;
    });

    if (mounted) {
      Fluttertoast.showToast(
        msg: 'External wallet payments not supported yet.',
        backgroundColor: Colors.orange,
      );
    }
  }

  // ✅ Verify subscription payment
  Future<void> _verifySubscriptionPayment(PaymentSuccessResponse response) async {
    try {
      final verificationResponse = await PaymentService.verifySubscriptionPayment(
        razorpayOrderId: response.orderId!,
        razorpayPaymentId: response.paymentId!,
        razorpaySignature: response.signature!,
        planId: selectedPlanId!,
      );

      if (verificationResponse['success'] == true ||
          verificationResponse['message']?.contains('successful') == true) {
        setState(() {
          isProcessingPayment = false;
          subscriptionStatus = 'active';
        });

        // Refresh subscription status
        _checkSubscriptionStatus();

        if (mounted) {
          Fluttertoast.showToast(
            msg: '🎉 Subscription Successful! All videos unlocked! 🔓',
            backgroundColor: Colors.green,
            toastLength: Toast.LENGTH_LONG,
          );
        }
      } else {
        setState(() {
          isProcessingPayment = false;
        });

        if (mounted) {
          Fluttertoast.showToast(
            msg: '❌ Payment verification failed. Please contact support.',
            backgroundColor: Colors.red,
          );
        }
      }
    } catch (e) {
      setState(() {
        isProcessingPayment = false;
      });

      if (mounted) {
        Fluttertoast.showToast(
          msg: '❌ Payment verification failed: ${e.toString()}',
          backgroundColor: Colors.red,
        );
      }
    }
  }

  // 🔐 Check subscription status
  void _checkSubscriptionStatus() async {
    try {
      final data = await PaymentService.checkSubscriptionStatus();
      final hasActive = data['hasActiveSubscription'] == true;

      setState(() {
        subscriptionStatus = hasActive ? 'active' : 'inactive';
      });

      print('📊 Material Subscription Status: $subscriptionStatus');
    } catch (e) {
      print('❌ Subscription check error: $e');
    }
  }

  // 📋 Load available plans
  void _loadPlans() async {
    setState(() {
      isLoadingPlans = true;
    });

    try {
      final plans = await PaymentService.getPlans();
      setState(() {
        availablePlans = plans;
        isLoadingPlans = false;
        if (plans.isNotEmpty && selectedPlanId == null) {
          selectedPlanId = plans.first['_id'];
        }
      });
      print('✅ Loaded ${plans.length} plans');
    } catch (e) {
      setState(() {
        isLoadingPlans = false;
      });
      print('❌ Plans load error: $e');
    }
  }

  // 📱 Get user phone
  Future<String> _getUserPhone() async {
    try {
      return await SessionManager.getUserPhone() ?? '9999999999';
    } catch (e) {
      return '9999999999';
    }
  }

  // 📧 Get user email
  Future<String> _getUserEmail() async {
    try {
      final userName = await SessionManager.getUserName() ?? 'student';
      return '${userName.toLowerCase().replaceAll(' ', '')}@gyandooth.com';
    } catch (e) {
      return 'student@gyandooth.com';
    }
  }

  // Get selected plan price
  String _getSelectedPlanPrice() {
    if (selectedPlanId == null || availablePlans.isEmpty) return _getLowestPlanPrice();
    final selectedPlan = availablePlans.firstWhere(
      (plan) => plan['_id'] == selectedPlanId,
      orElse: () => availablePlans.isNotEmpty ? availablePlans.first : {'price': 0},
    );
    return '₹${selectedPlan['price'] ?? 0}';
  }

  // Get lowest plan price from API for display
  String _getLowestPlanPrice() {
    if (availablePlans.isEmpty) return '₹--';
    
    // Find the lowest priced plan
    int lowestPrice = availablePlans
        .map((plan) => plan['price'] as int? ?? 0)
        .reduce((a, b) => a < b ? a : b);
    
    return '₹$lowestPrice';
  }

  Future<void> _loadMaterials() async {
    final token = await SessionManager.getUserToken();
    if (token != null) {
      try {
        await ref.read(materialProvider.notifier).getMaterials(token);
        // Update subscription status from provider
        if (mounted) {
          final providerState = ref.read(materialProvider);
          setState(() {
            subscriptionStatus = providerState.subscriptionStatus;
          });
        }
      } catch (e) {
        print('Error loading materials: $e');
      }
    }
  }

  Future<void> _applyFilters() async {
    final token = await SessionManager.getUserToken();
    if (token != null && selectedSubject != null) {
      ref
          .read(materialProvider.notifier)
          .getMaterialsBySubject(
            selectedSubject ?? '',
            selectedTopics ?? '',
            token,
          );
    } else if (token != null) {
      ref.read(materialProvider.notifier).getMaterials(token);
    }
  }

  @override
  Widget build(BuildContext context) {
    final materialState = ref.watch(materialProvider);

    // Listen for subscription status changes
    ref.listen(materialProvider, (previous, next) {
      if (mounted && previous?.subscriptionStatus != next.subscriptionStatus) {
        setState(() {
          subscriptionStatus = next.subscriptionStatus;
        });
      }
    });

    return PopScope(
      canPop: true,
      onPopInvoked: (bool didPop) {
        if (didPop) {
          return;
        }
        Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF5F5),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text(
            "GyanDoot",
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          centerTitle: false,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFE11D48), Color(0xFFF97316)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          actions: [
            const Icon(Icons.search, color: Colors.white),
            const SizedBox(width: 12),
            const Icon(Icons.notifications_none, color: Colors.white),
            const SizedBox(width: 12),
            // Only show upgrade icon if not premium
            if (subscriptionStatus != 'active')
              IconButton(
                icon: const Icon(Icons.star_border, color: Colors.yellow),
                onPressed: _showSubscriptionPopup,
                tooltip: 'Upgrade to Premium',
              )
            else
              IconButton(
                icon: const Icon(Icons.verified, color: Colors.green),
                onPressed: () {
                  Fluttertoast.showToast(
                    msg: '✅ You have Premium Subscription!',
                    backgroundColor: Colors.green,
                  );
                },
                tooltip: 'Premium Active',
              ),
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: _loadMaterials,
            ),
            const SizedBox(width: 12),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _loadMaterials,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  _buildHeader(),

                  const SizedBox(height: 16),
                  // Subscription Banner - Only show if user doesn't have premium
                  if (subscriptionStatus != 'active')
                    _buildSubscriptionBanner(),

                  if (subscriptionStatus != 'active')
                    const SizedBox(height: 16),
                  // Filter Section
                  _buildFilterSection(),

                  const SizedBox(height: 20),

                  // Loading indicator
                  if (materialState.isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20.0),
                        child: CircularProgressIndicator(),
                      ),
                    ),

                  // Error handling
                  if (materialState.error != null && !materialState.isLoading)
                    _buildErrorWidget(materialState.error!),

                  // Materials Content
                  if (!materialState.isLoading && materialState.error == null)
                    _buildMaterialsContent(materialState.materials),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorWidget(String error) {
    return Card(
      color: Colors.red[50],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 8),
            Text(
              'Error loading materials',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.red[800],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              error,
              style: TextStyle(color: Colors.red[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _loadMaterials,
              icon: const Icon(Icons.refresh),
              label: const Text("Retry"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMaterialsContent(List<dynamic> materials) {
    if (materials.isEmpty) {
      return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: const Padding(
          padding: EdgeInsets.all(32.0),
          child: Column(
            children: [
              Icon(Icons.library_books_outlined, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'No materials found',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Try adjusting your filters or check back later',
                style: TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    // Separate materials by type with null safety
    final videoMaterials = materials
        .where((m) => m.type?.toString() == 'video')
        .toList();
    final pdfMaterials = materials
        .where(
          (m) =>
              m.type?.toString() == 'pdf' ||
              (m.pdfUrl?.toString().isNotEmpty ?? false),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Subscription Status Banner
        _buildSubscriptionStatusBanner(),
        const SizedBox(height: 16),

        // Video Materials
        if (videoMaterials.isNotEmpty) ...[
          _buildSectionTitle("Video Materials", Icons.play_circle_fill),
          const SizedBox(height: 10),
          _buildVideoMaterialCards(videoMaterials),
          const SizedBox(height: 20),
        ],

        // PDF Materials
        if (pdfMaterials.isNotEmpty) ...[
          _buildSectionTitle("Study Guides & PDFs", Icons.picture_as_pdf),
          const SizedBox(height: 10),
          _buildPdfMaterials(pdfMaterials),
          const SizedBox(height: 20),
        ],

        // All Materials List
        _buildSectionTitle("All Materials", Icons.list),
        const SizedBox(height: 10),
        _buildAllMaterialsList(materials),
      ],
    );
  }

  Widget _buildVideoMaterialCards(List<dynamic> materials) {
    return SizedBox(
      height: 180,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: materials.length,
        itemBuilder: (context, index) {
          final material = materials[index];
          return Container(
            width: 220,
            margin: const EdgeInsets.only(right: 12),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: InkWell(
                onTap: () {
                  print('🎬 DEBUG: Video card tapped');
                  print('🎬 DEBUG: Material: ${material.toString()}');
                  print('🎬 DEBUG: Subscription Status: $subscriptionStatus');

                  // First check: User must have premium subscription
                  if (subscriptionStatus != 'active') {
                    print('🔒 DEBUG: No premium subscription, showing upgrade dialog');
                    _showSubscriptionPopup();
                    return;
                  }

                  // User has premium - play the video
                  print('✅ DEBUG: Premium user - Access granted');
                  print('🎬 DEBUG: VideoURL: ${material.videoUrl}');
                  print('🎬 DEBUG: Material ID: ${material.id}');

                  // Try to fetch detailed material information if videoUrl is null
                  if (material.videoUrl == null ||
                      material.videoUrl.toString().isEmpty) {
                    print(
                      '🎬 DEBUG: VideoURL is null/empty, fetching detailed material info',
                    );
                    _fetchAndPlayMaterialVideo(
                      material.id,
                      material.title ?? 'Video',
                    );
                  } else {
                    final videoUrl = material.videoUrl?.toString() ?? '';
                    final fullUrl = videoUrl.startsWith('http')
                        ? videoUrl
                        : "http://tourpicker.sohail.codes$videoUrl";
                    print('🎬 DEBUG: Playing video: $fullUrl');
                    _playVideo(fullUrl);
                  }
                },
                borderRadius: BorderRadius.circular(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Video thumbnail placeholder
                    Container(
                      height: 100,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(16),
                        ),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE11D48), Color(0xFFF97316)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Stack(
                        children: [
                          const Center(
                            child: Icon(
                              Icons.play_circle_fill,
                              size: 48,
                              color: Colors.white,
                            ),
                          ),
                          // Lock overlay - show if user doesn't have premium subscription
                          if (subscriptionStatus != 'active')
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.7),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(16),
                                ),
                              ),
                              child: const Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.lock,
                                      size: 24,
                                      color: Colors.yellow,
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      '🔒 PREMIUM',
                                      style: TextStyle(
                                        color: Colors.yellow,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              material.title ?? 'Untitled',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              material.subject ?? 'Unknown Subject',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              'by ${material.teacher?.name ?? 'Unknown Teacher'}',
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 9,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Flexible(
                              child: Text(
                                material.topic ?? 'General',
                                style: TextStyle(
                                  color: Colors.grey[500],
                                  fontSize: 10,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPdfMaterials(List<dynamic> materials) {
    return Column(
      children: materials.take(3).map((material) {
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: const Icon(Icons.picture_as_pdf, color: Color(0xFFE11D48)),
            title: Text(
              material.title ?? 'Untitled Material',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text(
              "${material.subject ?? 'Unknown'} • ${material.topic ?? 'General'}",
            ),
            trailing: const Icon(Icons.download, color: Colors.grey),
            onTap: () {
              // Handle PDF download/view
              _showMaterialDetails(material);
            },
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAllMaterialsList(List<dynamic> materials) {
    return Column(
      children: materials.map((material) {
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: (material.type?.toString() == 'video')
                  ? Colors.red[100]
                  : Colors.blue[100],
              child: Icon(
                (material.type?.toString() == 'video')
                    ? Icons.play_arrow
                    : Icons.description,
                color: (material.type?.toString() == 'video')
                    ? Colors.red
                    : Colors.blue,
              ),
            ),
            title: Text(
              material.title ?? 'Untitled Material',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Text(
              "${material.subject ?? 'Unknown'} • ${material.topic ?? 'General'} • ${material.contentType ?? 'Material'}",
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => _showMaterialDetails(material),
          ),
        );
      }).toList(),
    );
  }

  void _showMaterialDetails(dynamic material) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(material.title ?? 'Material Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Subject: ${material.subject ?? 'Unknown'}"),
            Text("Topic: ${material.topic ?? 'General'}"),
            Text("Type: ${material.type ?? 'Unknown'}"),
            Text("Content Type: ${material.contentType ?? 'Material'}"),
            const SizedBox(height: 8),
            Text(
              material.description ?? 'No description available',
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close"),
          ),
          if (material.videoUrl != null)
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                // Navigate to video player
                _playVideo(
                  "https://tourpicker.sohail.codes${material.videoUrl ?? ''}",
                );
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text("Play"),
            ),
        ],
      ),
    );
  }

  void _playVideo(String videoUrl) {
    print('🎬 DEBUG: Playing video URL: $videoUrl');

    // Navigate to enhanced video player screen
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VideoPlayerScreen(
          videoUrl: videoUrl,
          title: "Study Material Video",
        ),
      ),
    );
  }

  Future<void> _fetchAndPlayMaterialVideo(
    String materialId,
    String title,
  ) async {
    try {
      print('🎬 DEBUG: Fetching detailed material for ID: $materialId');

      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Loading video...'),
          backgroundColor: Colors.blue,
          duration: Duration(seconds: 2),
        ),
      );

      final token = await SessionManager.getUserToken();
      if (token == null) {
        throw Exception('No authentication token found');
      }

      // Try to get detailed material info
      final materialResponse = await MaterialApiService.getMaterialById(
        materialId,
        token,
      );
      final detailedMaterial = materialResponse.material;

      print(
        '🎬 DEBUG: Detailed material response: ${detailedMaterial?.videoUrl}',
      );

      // Also try alternative stream endpoint
      final streamUrl = await MaterialApiService.getVideoStreamUrl(
        materialId,
        token,
      );
      print('🎬 DEBUG: Stream endpoint response: $streamUrl');

      // Create list of URLs to try
      List<String> urlsToTry = [];

      // Add stream URL if available
      if (streamUrl != null && streamUrl.isNotEmpty) {
        urlsToTry.add(streamUrl);
        print('🎬 DEBUG: Added stream URL to try: $streamUrl');
      }

      // Add detailed material URL if available
      if (detailedMaterial?.videoUrl != null &&
          detailedMaterial!.videoUrl!.isNotEmpty) {
        final videoUrl = detailedMaterial.videoUrl!;

        // Add multiple URL patterns for video access
        urlsToTry.addAll([
          // Original path with https
          videoUrl.startsWith('http')
              ? videoUrl
              : "https://tourpicker.sohail.codes$videoUrl",
          // Original path with http
          videoUrl.startsWith('http')
              ? videoUrl
              : "http://tourpicker.sohail.codes$videoUrl",
          // Direct file access with different paths
          "https://tourpicker.sohail.codes/api/files$videoUrl",
          "http://tourpicker.sohail.codes/api/files$videoUrl",
        ]);
      }

      // Add additional stream endpoints
      urlsToTry.addAll([
        // API route for video streaming
        "https://tourpicker.sohail.codes/api/materials/stream/$materialId",
        "http://tourpicker.sohail.codes/api/materials/stream/$materialId",
        // Video endpoint alternatives
        "https://tourpicker.sohail.codes/api/materials/video/$materialId",
        "http://tourpicker.sohail.codes/api/materials/video/$materialId",
      ]);

      if (urlsToTry.isNotEmpty) {
        // Test each URL pattern
        for (String testUrl in urlsToTry) {
          print('🎬 DEBUG: Testing URL: $testUrl');

          try {
            final testResponse = await http.head(Uri.parse(testUrl));
            print(
              '🎬 DEBUG: URL $testUrl returned status: ${testResponse.statusCode}',
            );

            if (testResponse.statusCode == 200) {
              print('🎬 DEBUG: ✅ Working URL found: $testUrl');
              _playVideo(testUrl);
              return;
            }
          } catch (e) {
            print('🎬 DEBUG: URL $testUrl failed: $e');
            continue;
          }
        }

        // If no URL works, show error message - video files not found on server
        print('🎬 DEBUG: ❌ No working URL found - Server video files missing (404)');
        print('🎬 DEBUG: Video title: $title');

        // Show clear error message to user
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '⚠️ Video "$title" not available on server.\nPlease contact admin to re-upload.',
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: () => _fetchAndPlayMaterialVideo(materialId, title),
            ),
          ),
        );
      } else {
        print('🎬 DEBUG: No video URL in detailed material response');

        // Show clear error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '⚠️ Video "$title" URL not found.\nContact admin to fix this.',
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      print('🎬 DEBUG: Error fetching detailed material: $e');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading video: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () => _fetchAndPlayMaterialVideo(materialId, title),
          ),
        ),
      );
    }
  }

  void _showSubscriptionPopup() {
    // Add null check for context
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE11D48), Color(0xFFF97316)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            children: [
              Icon(Icons.star, color: Colors.yellow, size: 28),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '🎆 Premium Subscription',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: Column(
                children: [
                  const Icon(Icons.school, size: 48, color: Colors.blue),
                  const SizedBox(height: 8),
                  Text(
                    '🚀 Unlock Premium Features',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[800],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '✨ Unlock Premium Videos\n'
                    '📚 Access All Study Materials\n'
                    '📹 Watch HD Video Lectures\n'
                    '📊 Track Your Progress\n'
                    '📧 Priority Teacher Support',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Plans Selection
            if (isLoadingPlans)
              const Center(child: CircularProgressIndicator())
            else if (availablePlans.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.purple[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.purple[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '📋 Select Plan:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.purple[800],
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...availablePlans.map((plan) => RadioListTile<String>(
                      title: Text(
                        plan['name'] ?? 'Premium Plan',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(
                        '₹${plan['price']} / ${plan['duration'] ?? 'month'}',
                      ),
                      value: plan['_id'],
                      groupValue: selectedPlanId,
                      activeColor: Colors.purple,
                      onChanged: (value) {
                        setState(() {
                          selectedPlanId = value;
                        });
                        Navigator.of(context).pop();
                        _showSubscriptionPopup(); // Refresh dialog
                      },
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    )),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.local_offer, color: Colors.green),
                    const SizedBox(width: 8),
                    Text(
                      '💰 Special Offer: ${_getLowestPlanPrice()}/month',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green[700],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (mounted) Navigator.of(context).pop();
            },
            child: Text(
              'Maybe Later',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          ElevatedButton(
            onPressed: isProcessingPayment
                ? null
                : () {
                    if (mounted) {
                      Navigator.of(context).pop();
                      _handleSubscriptionPurchase();
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: isProcessingPayment
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.credit_card, size: 18),
                      const SizedBox(width: 8),
                      Text('Pay ${_getSelectedPlanPrice()}'),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  void _handleSubscriptionPurchase() async {
    if (!mounted) return;

    // Check if plan is selected
    if (selectedPlanId == null && availablePlans.isNotEmpty) {
      selectedPlanId = availablePlans.first['_id'];
    }

    if (selectedPlanId == null) {
      Fluttertoast.showToast(
        msg: '⚠️ No subscription plan available. Please try again later.',
        backgroundColor: Colors.orange,
      );
      return;
    }

    setState(() {
      isProcessingPayment = true;
    });

    try {
      // Create subscription order from backend
      final orderResponse = await PaymentService.createSubscriptionOrder(
        planId: selectedPlanId!,
      );

      currentOrderId = orderResponse['order']['id'];

      if (currentOrderId == null) {
        throw Exception('Failed to get order ID from payment service');
      }

      setState(() {
        isProcessingPayment = false;
      });

      // Open Razorpay payment
      var options = {
        'key': PaymentService.razorpayLiveKey,
        'amount': orderResponse['order']['amount'], // Amount in paise
        'name': 'GyanDoot - Premium Subscription',
        'order_id': currentOrderId,
        'description': 'Premium Study Materials Access',
        'timeout': 300, // 5 minutes
        'prefill': {
          'contact': await _getUserPhone(),
          'email': await _getUserEmail(),
        },
        'theme': {'color': '#991B1B'},
        'method': {
          'netbanking': true,
          'card': true,
          'wallet': true,
          'upi': true,
        },
      };

      _razorpay.open(options);
    } catch (e) {
      setState(() {
        isProcessingPayment = false;
      });

      if (mounted) {
        Fluttertoast.showToast(
          msg: '❌ Payment Error: ${e.toString()}',
          backgroundColor: Colors.red,
        );
      }
    }
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE11D48), Color(0xFFF97316)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "📚 Study Materials Hub",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 6),
          Text(
            "Access curated educational resources for your learning journey",
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionStatusBanner() {
    // For premium users - show premium active banner
    if (subscriptionStatus == 'active') {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.green[400]!, Colors.teal[400]!],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.green.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.workspace_premium,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '🎉 Premium Member',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'All videos unlocked! Enjoy learning.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.verified,
              color: Colors.white,
              size: 28,
            ),
          ],
        ),
      );
    }

    // For non-premium users - show upgrade prompt
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange[200]!),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            color: Colors.orange[600],
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '🔒 Free Plan - Upgrade to unlock premium videos',
              style: TextStyle(
                color: Colors.orange[800],
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
          TextButton(
            onPressed: _showSubscriptionPopup,
            child: const Text('Upgrade'),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionBanner() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple[400]!, Colors.blue[400]!],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Card(
        elevation: 0,
        color: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          onTap: _showSubscriptionPopup,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Stack(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.workspace_premium,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: const Text(
                          'NEW',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '🚀 Upgrade to Premium',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Unlock unlimited access to all study materials',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _getLowestPlanPrice(),
                    style: TextStyle(
                      color: Colors.purple[600],
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterSection() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Refine Your Search",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFFE11D48),
              ),
            ),
            const SizedBox(height: 12),
            _buildDropdown(
              "Select Class",
              (val) => setState(() => selectedClass = val),
              _classes,
            ),
            const SizedBox(height: 10),
            _buildDropdown(
              "Select Subject",
              (val) => setState(() => selectedSubject = val),
              _subjects,
            ),
            const SizedBox(height: 10),
            _buildDropdown(
              "Topics",
              (val) => setState(() => selectedTopics = val),
              _studentTopics,
            ),
            const SizedBox(height: 10),
            _buildDropdown(
              "All Resources",
              (val) => setState(() => selectedResource = val),
              _resources,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                _applyFilters();
              },
              icon: const Icon(Icons.search),
              label: const Text("Apply Filters"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF97316),
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown(
    String hint,
    Function(String?) onChanged,
    List<String> data,
  ) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      hint: Text(hint),
      items: data
          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFFE11D48)),
        const SizedBox(width: 6),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Color(0xFF991B1B),
          ),
        ),
      ],
    );
  }
}

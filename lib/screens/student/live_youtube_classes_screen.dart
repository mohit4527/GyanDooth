import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/youtube_livestream_model.dart';
import '../../providers/youtube_livestream_provider.dart';
import '../../services/session_manager.dart';
import '../../services/payment_service.dart';

class LiveYouTubeClassesScreen extends ConsumerStatefulWidget {
  const LiveYouTubeClassesScreen({super.key});

  @override
  ConsumerState<LiveYouTubeClassesScreen> createState() =>
      _LiveYouTubeClassesScreenState();
}

class _LiveYouTubeClassesScreenState
    extends ConsumerState<LiveYouTubeClassesScreen> {
  String selectedSubject = "All";
  String selectedMedium = "All";

  // Subscription and payment fields
  late Razorpay _razorpay;
  bool isProcessingPayment = false;
  String? currentOrderId;
  bool hasActiveSubscription = false;
  Map<String, dynamic>? currentSubscription;
  List<Map<String, dynamic>> availablePlans = [];
  bool isLoadingPlans = false;
  String? selectedPlanId;
  bool hasEverMadePayment = false; // Track if student has made any payment

  @override
  void initState() {
    super.initState();
    _initializeRazorpay();
    _checkSubscriptionStatus();
    _loadPlans();
    _checkPaymentHistory(); // Check if student has made payment before
    // Fetch YouTube streams when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(youtubeLivestreamProvider.notifier).fetchLivestreams();
    });
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final youtubeState = ref.watch(youtubeLivestreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('YouTube Live Classes'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        actions: [
          // Subscription status indicator
          if (hasActiveSubscription)
            Container(
              margin: const EdgeInsets.only(right: 8),
              child: Chip(
                backgroundColor: Colors.green,
                label: const Text(
                  'SUBSCRIBED',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                avatar: const Icon(
                  Icons.check_circle,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              print('🔄 MANUAL REFRESH TRIGGERED');
              Fluttertoast.showToast(msg: '🔄 Force refreshing everything...');
              ref.read(youtubeLivestreamProvider.notifier).fetchLivestreams();
              _checkSubscriptionStatus();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: Colors.grey.shade100,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildFilterDropdown(
                        "Subject",
                        selectedSubject,
                        _getSubjects(youtubeState.response?.streams ?? []),
                        (value) => setState(() => selectedSubject = value),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildFilterDropdown(
                        "Medium",
                        selectedMedium,
                        _getMediums(youtubeState.response?.streams ?? []),
                        (value) => setState(() => selectedMedium = value),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Content
          Expanded(child: _buildContent(youtubeState)),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown(
    String label,
    String value,
    List<String> options,
    Function(String) onChanged,
  ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey.shade300),
        color: Colors.white,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          hint: Text(label, style: const TextStyle(fontSize: 12)),
          style: const TextStyle(fontSize: 12, color: Colors.black87),
          items: options
              .map(
                (option) => DropdownMenuItem(
                  value: option,
                  child: Text(
                    option,
                    style: const TextStyle(fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: (newValue) {
            if (newValue != null) {
              onChanged(newValue);
            }
          },
        ),
      ),
    );
  }

  Widget _buildContent(YouTubeLivestreamState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator(color: Colors.red));
    }

    if (state.error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
            const SizedBox(height: 16),
            Text(
              'Failed to load YouTube classes',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              state.error!,
              style: TextStyle(color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                ref.read(youtubeLivestreamProvider.notifier).fetchLivestreams();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final filteredStreams = _getFilteredStreams(state.response?.streams ?? []);

    if (filteredStreams.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.video_call_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No YouTube Live Classes',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Check back later for live streams',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      itemCount: filteredStreams.length,
      itemBuilder: (context, index) {
        final stream = filteredStreams[index];
        return _buildYouTubeCard(stream);
      },
    );
  }

  Widget _buildYouTubeCard(YouTubeLivestream stream) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: LinearGradient(
            colors: [Colors.red.shade50, Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header with live indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Text(
                            'LIVE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Icon(
                    Icons.smart_display,
                    color: Colors.red.shade300,
                    size: 24,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Title
              Text(
                stream.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              // Subject and Medium
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      stream.subject,
                      style: TextStyle(
                        color: Colors.blue.shade700,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      stream.medium,
                      style: TextStyle(
                        color: Colors.green.shade700,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Teacher info
              Row(
                children: [
                  Icon(Icons.person, size: 14, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      stream.teacher,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Join Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _onVideoTap(stream),
                  icon: const Icon(
                    Icons.play_arrow,
                    color: Colors.white,
                    size: 18,
                  ),
                  label: const Text(
                    'Join Live Stream',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onVideoTap(YouTubeLivestream stream) async {
    print('🎯 Video tapped: ${stream.title}');

    // Show loading toast while checking access
    Fluttertoast.showToast(
      msg: '🔄 Checking subscription status...',
      toastLength: Toast.LENGTH_SHORT,
    );

    final hasAccess = await _checkStudentAccess(stream);

    if (hasAccess) {
      // Student has active subscription - open YouTube video
      print('✅ Access granted for subscribed user');

      Fluttertoast.showToast(
        msg: '🎉 Opening video for premium subscriber!',
        backgroundColor: Colors.green,
      );

      try {
        final url = Uri.parse(stream.youtubeUrl);
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
        } else {
          Fluttertoast.showToast(msg: '❌ Cannot open YouTube app');
        }
      } catch (e) {
        Fluttertoast.showToast(msg: '❌ Error opening video: $e');
      }
    } else {
      // No subscription - show subscription popup
      print('🔒 Access denied - showing subscription popup');

      Fluttertoast.showToast(
        msg: '🔐 Subscription required for video access',
        backgroundColor: Colors.orange,
      );

      _showSubscriptionPopup(stream);
    }
  }

  Future<bool> _checkStudentAccess(YouTubeLivestream stream) async {
    print('🔐 Checking student access for video: ${stream.title}');

    try {
      // Force refresh livestreams to get latest subscription data from API
      await ref.read(youtubeLivestreamProvider.notifier).fetchLivestreams();

      final youtubeState = ref.read(youtubeLivestreamProvider);

      // Check if API response has subscription data
      if (youtubeState.response != null &&
          youtubeState.response!.hasActiveSubscription != null) {
        final apiSubscriptionStatus =
            youtubeState.response!.hasActiveSubscription!;

        print('📊 API subscription status: $apiSubscriptionStatus');
        print(
          '📝 API subscription data: ${youtubeState.response!.subscriptionData}',
        );

        // Update local subscription status from API
        if (apiSubscriptionStatus != hasActiveSubscription) {
          setState(() {
            hasActiveSubscription = apiSubscriptionStatus;
            if (youtubeState.response!.subscriptionData != null) {
              currentSubscription = youtubeState.response!.subscriptionData;
            }
          });
          print(
            '✅ Subscription status updated from API: $hasActiveSubscription',
          );
        }
      } else {
        print('⚠️ No subscription data in API response, using fallback check');
        // If API doesn't have subscription data, do a backup check
        _checkSubscriptionStatus();
        await Future.delayed(Duration(milliseconds: 800));
      }

      print('🔐 Final access result: $hasActiveSubscription');
      return hasActiveSubscription;
    } catch (e) {
      print('❌ Access check error: $e');
      // On error, do backup subscription check
      _checkSubscriptionStatus();
      await Future.delayed(Duration(milliseconds: 500));
      return hasActiveSubscription;
    }
  }

  void _showSubscriptionPopup(YouTubeLivestream stream) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [Colors.orange.shade50, Colors.white],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Lock Icon
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.lock,
                      color: Colors.orange.shade600,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Title
                  Text(
                    'Upgrade to Premium! 🔒',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange.shade700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),

                  // Class info
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Text(
                          stream.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${stream.subject} • ${stream.medium}',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Message
                  const Text(
                    'You can watch this video, but subscribe now to access all premium features and unlimited live classes!',
                    style: TextStyle(fontSize: 14, color: Colors.black87),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),

                  // Subscription Plans
                  if (isLoadingPlans)
                    Container(
                      padding: const EdgeInsets.all(20),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(strokeWidth: 2),
                          SizedBox(width: 12),
                          Text('Loading plans...'),
                        ],
                      ),
                    )
                  else if (availablePlans.isNotEmpty)
                    Column(
                      children: availablePlans
                          .map(
                            (plan) => Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: selectedPlanId == plan['_id']
                                    ? Colors.green.shade50
                                    : Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: selectedPlanId == plan['_id']
                                      ? Colors.green.shade200
                                      : Colors.grey.shade200,
                                  width: selectedPlanId == plan['_id'] ? 2 : 1,
                                ),
                              ),
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    selectedPlanId = plan['_id'];
                                  });
                                },
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '🎓 ${plan['name'] ?? 'Premium Plan'}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color:
                                                    selectedPlanId ==
                                                        plan['_id']
                                                    ? Colors.green
                                                    : Colors.grey.shade600,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                '₹${plan['price'] ?? '299'}/${plan['duration'] ?? 'month'}',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            if (selectedPlanId == plan['_id'])
                                              const Icon(
                                                Icons.check_circle,
                                                color: Colors.green,
                                                size: 20,
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      plan['description'] ??
                                          '✓ All YouTube Live Classes\n✓ Unlimited Access\n✓ Premium Support',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: const Text(
                        'No plans available. Please try again later.',
                        style: TextStyle(fontSize: 12, color: Colors.black87),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  const SizedBox(height: 20),

                  // Buttons
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(color: Colors.grey.shade300),
                            ),
                          ),
                          child: const Text(
                            'Maybe Later',
                            style: TextStyle(
                              color: Colors.black54,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed:
                              (isProcessingPayment || selectedPlanId == null)
                              ? null
                              : () {
                                  Navigator.of(context).pop();
                                  _processSubscription(stream);
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: isProcessingPayment
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Text('Processing...'),
                                  ],
                                )
                              : Text(
                                  selectedPlanId == null
                                      ? 'Select a Plan'
                                      : '💳 Subscribe Now (${_getSelectedPlanPrice()})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _processSubscription(YouTubeLivestream stream) async {
    setState(() {
      isProcessingPayment = true;
    });

    try {
      // Create subscription order
      final orderResponse = await _createSubscriptionOrder();
      currentOrderId = orderResponse['order']['id'];

      if (currentOrderId == null) {
        throw Exception('Failed to get order ID from payment service');
      }

      setState(() {
        isProcessingPayment = false;
      });

      // Open Razorpay payment
      var options = {
        'key': PaymentService
            .razorpayLiveKey, // Live Razorpay key for admin payments
        'amount': orderResponse['order']['amount'], // Amount in paise
        'name': 'GyanDoot - YouTube Subscription',
        'order_id': currentOrderId,
        'description': 'Premium YouTube Classes Access',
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

  List<YouTubeLivestream> _getFilteredStreams(List<YouTubeLivestream> streams) {
    return streams.where((stream) {
      final matchesSubject =
          selectedSubject == "All" ||
          stream.subject.toLowerCase().contains(selectedSubject.toLowerCase());
      final matchesMedium =
          selectedMedium == "All" ||
          stream.medium.toLowerCase().contains(selectedMedium.toLowerCase());
      return matchesSubject && matchesMedium;
    }).toList();
  }

  List<String> _getSubjects(List<YouTubeLivestream> streams) {
    final subjects = streams.map((s) => s.subject).toSet().toList();
    subjects.sort();
    return ["All", ...subjects];
  }

  List<String> _getMediums(List<YouTubeLivestream> streams) {
    final mediums = streams.map((s) => s.medium).toSet().toList();
    mediums.sort();
    return ["All", ...mediums];
  }

  // 💳 Initialize Razorpay
  void _initializeRazorpay() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  // 🔐 Check subscription status on app start
  void _checkSubscriptionStatus() async {
    try {
      print('🔍 DETAILED SUBSCRIPTION CHECK STARTED...');

      // Show loading toast
      Fluttertoast.showToast(msg: '🔄 Checking subscription status...');

      final data = await PaymentService.checkSubscriptionStatus();

      print('📊 RAW API RESPONSE: $data');
      print(
        '🔍 hasActiveSubscription from API: ${data['hasActiveSubscription']}',
      );
      print('📝 subscription data: ${data['subscription']}');

      final hasActive = data['hasActiveSubscription'] == true;

      setState(() {
        hasActiveSubscription = hasActive;
        currentSubscription = data['subscription'];
      });

      print('✅ FINAL STATUS AFTER UPDATE: $hasActiveSubscription');

      if (hasActiveSubscription) {
        print('🔓 SUCCESS! All YouTube videos should now be accessible!');
        Fluttertoast.showToast(
          msg: '✅ Subscription Active! Videos Unlocked! 🔓',
          backgroundColor: Colors.green,
          toastLength: Toast.LENGTH_LONG,
        );
      } else {
        print('🔒 WARNING: Subscription not detected as active');
        print('🤔 This might be a sync issue - trying alternative check...');

        // Try alternative check - look for any subscription data
        if (data['subscription'] != null) {
          print('📝 Found subscription data, forcing activation...');
          setState(() {
            hasActiveSubscription = true;
          });
          Fluttertoast.showToast(
            msg: '🔓 Subscription Found! Videos Unlocked!',
            backgroundColor: Colors.green,
          );
        } else {
          Fluttertoast.showToast(
            msg: '⚠️ No subscription found. Try refreshing.',
            backgroundColor: Colors.orange,
          );
        }
      }

      // Force UI refresh
      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      print('❌ SUBSCRIPTION CHECK ERROR: $e');
      Fluttertoast.showToast(
        msg: '❌ Error checking subscription: $e',
        backgroundColor: Colors.red,
      );

      // Keep current state but try again after delay
      Future.delayed(Duration(seconds: 3), () {
        if (mounted) {
          print('🔄 Retrying subscription check...');
          _checkSubscriptionStatus();
        }
      });
    }
  }

  // 🎉 Handle Razorpay payment success
  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    print('🎉 Subscription Payment Success: ${response.paymentId}');
    print('📧 Order ID: ${response.orderId}');
    print('🔐 Signature: ${response.signature}');

    setState(() {
      isProcessingPayment = true;
    });

    _verifySubscriptionPayment(response);
  }

  // ❌ Handle Razorpay payment error
  void _handlePaymentError(PaymentFailureResponse response) {
    print(
      '❌ Subscription Payment Error: ${response.code} - ${response.message}',
    );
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

  // Get selected plan price for button display
  String _getSelectedPlanPrice() {
    if (selectedPlanId == null || availablePlans.isEmpty) return '';

    final selectedPlan = availablePlans.firstWhere(
      (plan) => plan['_id'] == selectedPlanId,
      orElse: () => {},
    );

    return '₹${selectedPlan['price'] ?? '299'}';
  }

  // Check if student has made payment before (from local storage)
  void _checkPaymentHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = await SessionManager.getUserId();
      if (userId != null) {
        final paymentKey = 'payment_made_$userId';
        final hasPaid = prefs.getBool(paymentKey) ?? false;
        setState(() {
          hasEverMadePayment = hasPaid;
        });
        print('💳 Payment history check: $hasPaid for user $userId');
      }
    } catch (e) {
      print('❌ Payment history check error: $e');
    }
  }

  // Mark that student has made a successful payment
  void _markPaymentMade() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = await SessionManager.getUserId();
      if (userId != null) {
        final paymentKey = 'payment_made_$userId';
        await prefs.setBool(paymentKey, true);
        setState(() {
          hasEverMadePayment = true;
        });
        print('✅ Payment recorded for user $userId');
      }
    } catch (e) {
      print('❌ Payment marking error: $e');
    }
  }

  // 💰 Create subscription order
  Future<Map<String, dynamic>> _createSubscriptionOrder() async {
    if (selectedPlanId == null) {
      throw Exception('Please select a plan first');
    }
    return await PaymentService.createSubscriptionOrder(
      planId: selectedPlanId!,
    );
  }

  // ✅ Verify subscription payment
  Future<void> _verifySubscriptionPayment(
    PaymentSuccessResponse response,
  ) async {
    try {
      final verificationResponse =
          await PaymentService.verifySubscriptionPayment(
            razorpayOrderId: response.orderId!,
            razorpayPaymentId: response.paymentId!,
            razorpaySignature: response.signature!,
            planId: selectedPlanId!,
          );

      // Check if verification was successful
      if (verificationResponse['success'] == true ||
          verificationResponse['message']?.contains('successful') == true) {
        setState(() {
          isProcessingPayment = false;
          hasActiveSubscription = true; // FORCE subscription status to true
          currentSubscription =
              verificationResponse['subscription']; // Store subscription data
        });

        // Force refresh subscription status multiple times to ensure it's updated
        await Future.delayed(Duration(milliseconds: 500));
        _checkSubscriptionStatus();

        await Future.delayed(Duration(milliseconds: 1000));
        _checkSubscriptionStatus();

        // Track successful payment and force rebuild the entire screen
        _markPaymentMade(); // Mark that this student has made a payment

        if (mounted) {
          setState(() {
            hasActiveSubscription = true; // Double ensure it's true
            hasEverMadePayment = true; // Update payment flag
          });

          Fluttertoast.showToast(
            msg: '🎉 Subscription Successful! All videos are now unlocked! 🔓',
            backgroundColor: Colors.green,
            toastLength: Toast.LENGTH_LONG,
          );

          // Refresh the YouTube streams to reflect subscription status
          ref.read(youtubeLivestreamProvider.notifier).fetchLivestreams();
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
        // Select first plan by default if available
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
}

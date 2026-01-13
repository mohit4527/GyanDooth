import 'package:flutter/material.dart';
import 'package:gyan_dooth/screens/login_screen.dart';
import 'package:gyan_dooth/screens/student/student_home_screen.dart';
import 'package:gyan_dooth/screens/teacher/teacher_home_screen.dart';
import 'package:gyan_dooth/widgets/onboarding_widgets.dart';
import 'package:gyan_dooth/widgets/dropdown_widgets.dart';
import 'package:gyan_dooth/services/onboarding_api_service.dart';
import 'package:gyan_dooth/services/onboarding_validator.dart';
import '../common/CommonFun.dart';
import 'package:geolocator/geolocator.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  // Step and role management
  int step = 1;
  String selectedRole = "";

  // 🔑 Store verification token temporarily
  String? _verificationToken;

  // 📍 Location coordinates for teacher registration
  double? _latitude;
  double? _longitude;
  bool _isFetchingLocation = false;

  // Form controllers
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController otpController = TextEditingController();
  final TextEditingController budgetController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController experienceController = TextEditingController();
  final TextEditingController monthlyFeeController = TextEditingController();
  final TextEditingController demoPriceController = TextEditingController();
  final TextEditingController locationController = TextEditingController();
  final TextEditingController bankUpiController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController studentNameController = TextEditingController();
  final TextEditingController studentPasswordController = TextEditingController();
  final TextEditingController addressController = TextEditingController();

  // Loading states
  bool isLoadingOTP = false;
  bool isVerifyingOTP = false;
  bool otpSent = false;
  bool isRegisteringStudent = false;
  bool isRegisteringTeacher = false;
  bool isLoadingBoards = false;
  bool isLoadingMediums = false;
  bool isLoadingClasses = false;

  // Dropdown data
  List<String> classes = [];
  final List<String> subjects = [
    "Maths",
    "Science",
    "Physics",
    "Chemistry",
    "Biology",
    "English",
    "Hindi",
  ];
  List<Map<String, dynamic>> boards = [];
  List<String> mediums = [];
  final List<String> tuitionTypes = ["Online", "Offline", "Both"];
  final List<String> teachingModes = ["Online", "Offline", "Both"];
  final List<String> demoPolicies = ["Free", "Paid"];

  // Selected values
  String? selectedClass;
  Map<String, dynamic>? selectedBoard;
  String? selectedMedium;
  String? selectedTuitionType;
  String? selectedTeachingMode;
  String? selectedDemoPolicy;
  List<String> selectedSubjects = [];
  List<String> selectedClasses = [];

  @override
  void initState() {
    super.initState();
    _initializeDefaultData();
    _loadBoards();
  }

  void _initializeDefaultData() {
    classes = [
      "Class 1", "Class 2", "Class 3", "Class 4", "Class 5", "Class 6",
      "Class 7", "Class 8", "Class 9", "Class 10", "Class 11", "Class 12",
    ];
  }

  Future<void> _loadBoards() async {
    setState(() => isLoadingBoards = true);
    try {
      final boardsData = await OnboardingApiService.fetchBoards();
      setState(() => boards = boardsData);
    } catch (e) {
      _showSnackBar("Error loading boards: ${e.toString()}");
    } finally {
      setState(() => isLoadingBoards = false);
    }
  }

  void _onBoardSelected(Map<String, dynamic>? board) {
    setState(() {
      selectedBoard = board;
      selectedMedium = null;
      selectedClass = null;
      classes.clear();
      mediums.clear();
    });

    if (board != null) {
      _loadMediums(board['_id']);
      _loadClasses(board['_id']);
    }
  }

  Future<void> _loadMediums(String boardId) async {
    setState(() => isLoadingMediums = true);
    try {
      final mediumsData = await OnboardingApiService.fetchMediums(boardId);
      setState(() => mediums = mediumsData);
    } catch (e) {
      _showSnackBar("Error loading mediums: ${e.toString()}");
    } finally {
      setState(() => isLoadingMediums = false);
    }
  }

  Future<void> _loadClasses(String boardId) async {
    setState(() => isLoadingClasses = true);
    try {
      final classesData = await OnboardingApiService.fetchClasses(boardId);
      setState(() => classes = classesData);

      if (classes.isEmpty) {
        setState(() => classes = [
          "Class 1", "Class 2", "Class 3", "Class 4", "Class 5", "Class 6",
          "Class 7", "Class 8", "Class 9", "Class 10", "Class 11", "Class 12",
        ]);
        _showSnackBar("Using default classes - API returned empty data");
      }
    } catch (e) {
      setState(() => classes = [
        "Class 1", "Class 2", "Class 3", "Class 4", "Class 5", "Class 6",
        "Class 7", "Class 8", "Class 9", "Class 10", "Class 11", "Class 12",
      ]);
    } finally {
      setState(() => isLoadingClasses = false);
    }
  }

  // 📍 Fetch current location with coordinates
  Future<void> _fetchCurrentLocation() async {
    setState(() => _isFetchingLocation = true);
    
    try {
      // Check location permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showSnackBar('Location permissions are denied');
          setState(() => _isFetchingLocation = false);
          return;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        _showSnackBar('Location permissions are permanently denied');
        setState(() => _isFetchingLocation = false);
        return;
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Get address using your existing function
      final address = await getCurrentAddress();

      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        if (address != null) {
          locationController.text = address;
        } else {
          locationController.text = "Lat: ${position.latitude.toStringAsFixed(4)}, Lng: ${position.longitude.toStringAsFixed(4)}";
        }
      });

      print('📍 Location fetched: lat=$_latitude, lng=$_longitude');
      print('📍 Address: ${locationController.text}');
      
      _showSnackBar("Location fetched successfully! ✓");
    } catch (e) {
      print('❌ Location fetch error: ${e.toString()}');
      _showSnackBar("Failed to fetch location: ${e.toString()}");
    } finally {
      setState(() => _isFetchingLocation = false);
    }
  }

  Future<void> _sendOTP() async {
    final validationError = OnboardingValidator.validatePhone(phoneController.text);
    if (validationError != null) {
      _showSnackBar(validationError);
      return;
    }

    setState(() => isLoadingOTP = true);
    try {
      final success = await OnboardingApiService.sendOTP(phoneController.text.trim());
      if (success) {
        setState(() => otpSent = true);
        _showSnackBar("OTP sent successfully!");
      } else {
        _showSnackBar("Failed to send OTP. Please try again.");
      }
    } catch (e) {
      _showSnackBar(e.toString());
    } finally {
      setState(() => isLoadingOTP = false);
    }
  }

  Future<void> _verifyOTP() async {
    print('🔍 === STARTING OTP VERIFICATION ===');
    final validationError = OnboardingValidator.validateOTP(otpController.text);
    if (validationError != null) {
      _showSnackBar(validationError);
      return;
    }

    setState(() => isVerifyingOTP = true);
    try {
      final result = await OnboardingApiService.verifyOTP(
        phoneController.text.trim(),
        otpController.text.trim(),
      );

      print('🔍 OTP Verification Result: $result');

      if (result != null && result['success'] == true) {
        _verificationToken = result['token'];
        
        print('✅ OTP VERIFIED - Token stored: ${_verificationToken != null}');
        if (_verificationToken != null) {
          print('🔑 Token length: ${_verificationToken!.length}');
        }
        
        _showSnackBar("OTP verified successfully!");
        setState(() => step = 3);
      } else {
        print('❌ OTP verification failed - Invalid result');
        _showSnackBar("Invalid OTP. Please try again.");
      }
    } catch (e) {
      print('❌ OTP verification error: ${e.toString()}');
      _showSnackBar(e.toString());
    } finally {
      setState(() => isVerifyingOTP = false);
    }
  }

  Future<void> _submitStudentForm() async {
    print('📝 === STARTING STUDENT REGISTRATION ===');
    print('🔑 Verification token available: ${_verificationToken != null}');
    
    final validationError = OnboardingValidator.validateStudentForm(
      name: studentNameController.text,
      password: studentPasswordController.text,
      selectedClass: selectedClass,
      selectedBoard: selectedBoard,
      selectedMedium: selectedMedium,
      selectedTuitionType: selectedTuitionType,
      budget: budgetController.text,
      address: addressController.text,
    );

    if (validationError != null) {
      _showSnackBar(validationError);
      return;
    }

    setState(() => isRegisteringStudent = true);
    try {
      final studentData = OnboardingValidator.prepareStudentData(
        phone: phoneController.text,
        name: studentNameController.text,
        password: studentPasswordController.text,
        selectedClass: selectedClass,
        selectedBoard: selectedBoard,
        selectedMedium: selectedMedium,
        selectedTuitionType: selectedTuitionType,
        budget: budgetController.text,
        address: addressController.text,
      );

      print('📤 Sending student registration data...');
      final response = await OnboardingApiService.registerStudent(studentData);
      
      print('📥 Registration response received');
      print('✅ Student registered successfully!');
      
      _showSnackBar("Student registered successfully!");

      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => StudentHomeScreen()),
          );
        }
      });
    } catch (e) {
      print('❌ Student registration error: ${e.toString()}');
      _showSnackBar(e.toString());
    } finally {
      setState(() => isRegisteringStudent = false);
    }
  }

  // ✅ UPDATED: Submit teacher form with location
Future<void> _submitTeacherForm() async {
  print('📝 === STARTING TEACHER REGISTRATION ===');
  print('🔑 Verification token available: ${_verificationToken != null}');
  print('📍 Location: lat=$_latitude, lng=$_longitude');
  
  final validationError = OnboardingValidator.validateTeacherForm(
    name: nameController.text,
    password: passwordController.text,
    experience: experienceController.text,
    selectedSubjects: selectedSubjects,
    selectedClasses: selectedClasses,
    selectedBoard: selectedBoard,
    selectedMedium: selectedMedium,
    selectedTeachingMode: selectedTeachingMode,
    monthlyFee: monthlyFeeController.text,
    address: locationController.text,
    lat: _latitude,
    lng: _longitude,
  );

  if (validationError != null) {
    _showSnackBar(validationError);
    return;
  }

  setState(() => isRegisteringTeacher = true);
  
  try {
    final teacherData = OnboardingValidator.prepareTeacherData(
      phone: phoneController.text,
      name: nameController.text,
      password: passwordController.text,
      experience: experienceController.text,
      selectedSubjects: selectedSubjects,
      selectedClasses: selectedClasses,
      selectedBoard: selectedBoard,
      selectedMedium: selectedMedium,
      selectedTeachingMode: selectedTeachingMode,
      monthlyFee: monthlyFeeController.text,
      demoPrice: demoPriceController.text.isNotEmpty ? demoPriceController.text : null,
      demoPolicy: selectedDemoPolicy,
      address: locationController.text,
      lat: _latitude,
      lng: _longitude,
      bankUpi: bankUpiController.text.isNotEmpty ? bankUpiController.text : null,
    );

    print('📤 Sending teacher registration data...');
    print('📍 Location in payload: ${teacherData['address']} (${teacherData['lat']}, ${teacherData['lng']})');
    print('📋 Mode: ${teacherData['mode']} (Type: ${teacherData['mode'].runtimeType})');
    print('💰 Demo Policy: ${teacherData['demoPolicy']}');
    print('🏦 Bank/UPI: ${teacherData['bankUpi']}');
    
    final response = await OnboardingApiService.registerTeacher(teacherData);
    
    print('📥 Registration response received');
    
    // ✅ Handle different registration statuses
    if (response['status'] == 'approved' && response['canLogin'] == true) {
      print('✅ Teacher registered and APPROVED - Can login immediately');
      _showSnackBar("Registration successful! Welcome aboard! 🎉");
      
      // Navigate to teacher home
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => TeacherHomeScreen()),
          );
        }
      });
    } 
    else if (response['status'] == 'pending_verification') {
      print('⚠️ Teacher registered but PENDING admin verification');
      
      // Show detailed pending dialog
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.hourglass_empty, color: Colors.orange, size: 28),
                SizedBox(width: 12),
                Expanded(child: Text('Pending Verification')),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  response['message'] ?? 
                  'Your registration is pending admin approval.',
                  style: TextStyle(fontSize: 16),
                ),
                SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '📱 Phone: ${phoneController.text}',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '👤 Name: ${nameController.text}',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'You can try logging in after admin approval.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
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
                  Navigator.of(context).pop();
                  // Navigate to login or home
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (context)=> LoginScreen()));
                },
                child: Text('Go to Login'),
              ),
            ],
          ),
        );
      }
    }
    else {
      print('✅ Teacher registered successfully');
      _showSnackBar("Teacher registered successfully!");
      
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => TeacherHomeScreen()),
          );
        }
      });
    }
    
  } catch (e) {
    print('❌ Teacher registration error: ${e.toString()}');
    
    String errorMessage = e.toString().replaceAll('Exception: ', '');
    
    // Show user-friendly error dialog
    if (mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.error_outline, color: Colors.red, size: 28),
              SizedBox(width: 12),
              Expanded(child: Text('Registration Failed')),
            ],
          ),
          content: Text(errorMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('OK'),
            ),
          ],
        ),
      );
    }
  } finally {
    setState(() => isRegisteringTeacher = false);
  }
}
  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFE11D48),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE11D48),
        title: const Text('Onboarding', style: TextStyle(color: Colors.white)),
        automaticallyImplyLeading: step > 1,
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.search, color: Colors.white),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications, color: Colors.white),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.person, color: Colors.white),
          ),
        ],
        leading: step > 1
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () {
                  setState(() {
                    if (step == 3) {
                      step = 2;
                    } else if (step == 2) {
                      step = 1;
                      otpSent = false;
                      otpController.clear();
                    }
                  });
                },
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OnboardingWidgets.buildHeaderCard(),
              const SizedBox(height: 24),
              OnboardingWidgets.buildStepIndicator(step),
              const SizedBox(height: 12),
              if (step == 1) _buildStep1(),
              if (step == 2) _buildStep2(),
              if (step == 3) _buildStep3(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Choose Your Role",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF991B1B),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OnboardingWidgets.roleCard(
                icon: Icons.school,
                title: "Student / Parent",
                subtitle: "Learn, book classes, buy/sell books",
                isSelected: selectedRole == "student",
                onTap: () => setState(() => selectedRole = "student"),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OnboardingWidgets.roleCard(
                icon: Icons.person,
                title: "Teacher / Educator",
                subtitle: "Get verified, teach, earn",
                isSelected: selectedRole == "teacher",
                onTap: () => setState(() => selectedRole = "teacher"),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        OnboardingWidgets.primaryButton(
          text: "Continue",
          onPressed: selectedRole.isEmpty ? null : () => setState(() => step = 2),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Phone Verification",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF991B1B),
          ),
        ),
        const SizedBox(height: 16),
        OnboardingWidgets.customTextField(
          controller: phoneController,
          labelText: "Phone Number",
          hintText: "Enter phone number (e.g. 9876543210)",
          prefixIcon: Icons.phone,
          keyboardType: TextInputType.phone,
          enabled: !otpSent,
          suffixIcon: Icons.location_city,
          onSuffixIconPressed: () {},
        ),
        const SizedBox(height: 16),
        if (!otpSent)
          OnboardingWidgets.secondaryButton(
            text: isLoadingOTP ? "Sending..." : "Send OTP",
            onPressed: isLoadingOTP ? null : _sendOTP,
            isLoading: isLoadingOTP,
          ),
        if (otpSent) ...[
          const Text(
            "Enter OTP",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          OnboardingWidgets.customTextField(
            controller: otpController,
            labelText: "OTP",
            hintText: "Enter 4-digit OTP",
            prefixIcon: Icons.lock,
            keyboardType: TextInputType.number,
            maxLength: 6,
          ),
          const SizedBox(height: 16),
          OnboardingWidgets.primaryButton(
            text: isVerifyingOTP ? "Verifying..." : "Verify & Continue",
            onPressed: isVerifyingOTP ? null : _verifyOTP,
            isLoading: isVerifyingOTP,
            icon: Icons.verified,
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: isLoadingOTP
                ? null
                : () {
                    setState(() {
                      otpSent = false;
                      otpController.clear();
                    });
                  },
            child: const Text(
              "Resend OTP",
              style: TextStyle(color: Color(0xFFE11D48)),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          selectedRole == "teacher" ? "Teacher Details" : "Student Details",
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF991B1B),
          ),
        ),
        const SizedBox(height: 16),
        selectedRole == "teacher" ? _buildTeacherForm() : _buildStudentForm(),
      ],
    );
  }

  Widget _buildStudentForm() {
    return Column(
      children: [
        OnboardingWidgets.customTextField(
          controller: studentNameController,
          labelText: "Full Name",
          prefixIcon: Icons.person,
        ),
        const SizedBox(height: 12),
        OnboardingWidgets.customTextField(
          controller: studentPasswordController,
          labelText: "Password",
          prefixIcon: Icons.lock,
          obscureText: true,
        ),
        const SizedBox(height: 12),
        DropdownWidgets.dynamicBoardDropdownField(
          selectedBoard: selectedBoard,
          boards: boards,
          isLoadingBoards: isLoadingBoards,
          onChanged: _onBoardSelected,
        ),
        DropdownWidgets.dynamicMediumDropdownField(
          selectedMedium: selectedMedium,
          mediums: mediums,
          isLoadingMediums: isLoadingMediums,
          selectedBoard: selectedBoard,
          onChanged: (value) => setState(() => selectedMedium = value),
        ),
        DropdownWidgets.dynamicClassDropdownField(
          selectedClass: selectedClass,
          classes: classes,
          isLoadingClasses: isLoadingClasses,
          selectedBoard: selectedBoard,
          onChanged: (value) => setState(() => selectedClass = value),
        ),
        DropdownWidgets.dropdownField(
          "Tuition Preference",
          tuitionTypes,
          selectedTuitionType,
          (value) => setState(() => selectedTuitionType = value),
        ),
        OnboardingWidgets.customTextField(
          controller: budgetController,
          labelText: "Budget Range (₹/month)",
          hintText: "e.g. 2000",
          prefixIcon: Icons.currency_rupee,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 12),
        OnboardingWidgets.customTextField(
          controller: addressController,
          labelText: "Address",
          prefixIcon: Icons.location_on,
          maxLines: 2,
          suffixIcon: Icons.location_city,
          onSuffixIconPressed: () async {
            final address = await getCurrentAddress();
            if (address != null) {
              addressController.text = address;
            }
          },
        ),
        const SizedBox(height: 20),
        OnboardingWidgets.primaryButton(
          text: isRegisteringStudent ? "Registering..." : "Finish & Go to Home",
          onPressed: isRegisteringStudent ? null : _submitStudentForm,
          isLoading: isRegisteringStudent,
        ),
      ],
    );
  }

  Widget _buildTeacherForm() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OnboardingWidgets.customTextField(
                controller: nameController,
                labelText: "Name",
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OnboardingWidgets.customTextField(
                controller: experienceController,
                labelText: "Experience (years)",
                hintText: "e.g. 5",
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        OnboardingWidgets.customTextField(
          controller: passwordController,
          labelText: "Password",
          prefixIcon: Icons.lock,
          obscureText: true,
        ),
        const SizedBox(height: 12),
        DropdownWidgets.multiSelectDropdownField(
          label: "Subjects",
          items: subjects,
          selectedItems: selectedSubjects,
          onChanged: (items) => setState(() => selectedSubjects = items),
          context: context,
        ),
        DropdownWidgets.multiSelectDropdownField(
          label: "Classes you teach",
          items: classes,
          selectedItems: selectedClasses,
          onChanged: (items) => setState(() => selectedClasses = items),
          context: context,
        ),
        Row(
          children: [
            Expanded(
              child: DropdownWidgets.dynamicBoardDropdownField(
                selectedBoard: selectedBoard,
                boards: boards,
                isLoadingBoards: isLoadingBoards,
                onChanged: _onBoardSelected,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownWidgets.dynamicMediumDropdownField(
                selectedMedium: selectedMedium,
                mediums: mediums,
                isLoadingMediums: isLoadingMediums,
                selectedBoard: selectedBoard,
                onChanged: (value) => setState(() => selectedMedium = value),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DropdownWidgets.dropdownField(
                "Teaching Mode",
                teachingModes,
                selectedTeachingMode,
                (value) => setState(() => selectedTeachingMode = value),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OnboardingWidgets.customTextField(
                controller: monthlyFeeController,
                labelText: "Monthly Fee (₹)",
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DropdownWidgets.dropdownField(
                "Demo Class Policy",
                demoPolicies,
                selectedDemoPolicy,
                (value) => setState(() => selectedDemoPolicy = value),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OnboardingWidgets.customTextField(
                controller: demoPriceController,
                labelText: "Demo Price (₹ if Paid)",
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // ✅ UPDATED: Location field with coordinates display
        OnboardingWidgets.customTextField(
          controller: locationController,
          labelText: _latitude != null && _longitude != null
              ? "Location ✓ (${_latitude!.toStringAsFixed(3)}, ${_longitude!.toStringAsFixed(3)})"
              : "Location (Tap icon to fetch)",
          hintText: "Tap location icon to auto-fetch",
          prefixIcon: Icons.location_on,
          suffixIcon: _isFetchingLocation ? Icons.hourglass_empty : Icons.my_location,
          onSuffixIconPressed: _isFetchingLocation ? null : _fetchCurrentLocation,
          enabled: !_isFetchingLocation,
        ),
        const SizedBox(height: 12),
        OnboardingWidgets.customTextField(
          controller: bankUpiController,
          labelText: "Bank / UPI",
          hintText: "you@upi",
          prefixIcon: Icons.account_balance,
        ),
        const SizedBox(height: 20),
        OnboardingWidgets.primaryButton(
          text: isRegisteringTeacher ? "Registering..." : "Finish & Go to Home",
          onPressed: isRegisteringTeacher ? null : _submitTeacherForm,
          isLoading: isRegisteringTeacher,
        ),
      ],
    );
  }
}
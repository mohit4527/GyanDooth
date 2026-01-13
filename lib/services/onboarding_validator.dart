class OnboardingValidator {
  // Validate student form
  static String? validateStudentForm({
    required String name,
    required String password,
    required String? selectedClass,
    required dynamic selectedBoard,
    required String? selectedMedium,
    required String? selectedTuitionType,
    required String budget,
    required String address,
  }) {
    if (name.trim().isEmpty) return "Please enter your name";
    if (password.trim().isEmpty) return "Please enter password";
    if (selectedClass == null) return "Please select class";
    if (selectedBoard == null) return "Please select board";
    if (selectedMedium == null) return "Please select medium";
    if (selectedTuitionType == null) return "Please select tuition preference";
    if (budget.trim().isEmpty) return "Please enter budget";
    if (address.trim().isEmpty) return "Please enter address";

    return null; // No validation errors
  }

  // Validate teacher form - Updated with location validation
  static String? validateTeacherForm({
    required String name,
    required String password,
    required String experience,
    required List<String> selectedSubjects,
    required List<String> selectedClasses,
    required dynamic selectedBoard,
    required String? selectedMedium,
    required String? selectedTeachingMode,
    required String monthlyFee,
    String? address,
    double? lat,
    double? lng,
  }) {
    if (name.trim().isEmpty) return "Please enter your name";
    if (password.trim().isEmpty) return "Please enter password";
    if (experience.trim().isEmpty) return "Please enter experience";
    if (selectedSubjects.isEmpty) return "Please select at least one subject";
    if (selectedClasses.isEmpty) return "Please select at least one class";
    if (selectedBoard == null) return "Please select board";
    if (selectedMedium == null) return "Please select medium";
    if (selectedTeachingMode == null) return "Please select teaching mode";
    if (monthlyFee.trim().isEmpty) return "Please enter monthly fee";
    if (address == null || address.trim().isEmpty) return "Please enter location/address";
    if (lat == null || lng == null) return "Please fetch location coordinates (tap location icon)";

    return null; // No validation errors
  }

  // Validate phone number
  static String? validatePhone(String phone) {
    if (phone.trim().isEmpty) return "Please enter phone number";
    if (phone.trim().length < 10) return "Please enter valid phone number";
    return null;
  }

  // Validate OTP
  static String? validateOTP(String otp) {
    if (otp.trim().isEmpty) return "Please enter OTP";
    if (otp.trim().length < 4) return "Please enter valid OTP";
    return null;
  }

  // Prepare student data for API
  static Map<String, dynamic> prepareStudentData({
    required String phone,
    required String name,
    required String password,
    required String? selectedClass,
    required Map<String, dynamic>? selectedBoard,
    required String? selectedMedium,
    required String? selectedTuitionType,
    required String budget,
    required String address,
  }) {
    return {
      "phone": phone.trim(),
      "name": name.trim(),
      "password": password.trim(),
      "class": "68b95dc595ed9c9782d0711f", // You can make this dynamic later
      "board": selectedBoard?['_id'] ?? "6878f13384242013f84a0ecc",
      "medium": selectedMedium,
      "pref": selectedTuitionType,
      "budget": budget.trim(),
      "address": address.trim(),
    };
  }

  // Prepare teacher data for API - Updated with location support
static Map<String, dynamic> prepareTeacherData({
  required String phone,
  required String name,
  required String password,
  required String experience,
  required List<String> selectedSubjects,
  required List<String> selectedClasses,
  required Map<String, dynamic>? selectedBoard,
  required String? selectedMedium,
  required String? selectedTeachingMode,
  required String monthlyFee,
  String? demoPrice,
  String? demoPolicy,
  String? address,
  double? lat,
  double? lng,
  String? bankUpi,
}) {
  // ✅ FIX: Send mode as a single string, not an array
  String mode = "Online"; // Default
  if (selectedTeachingMode != null) {
    if (selectedTeachingMode == 'Both') {
      mode = 'Both';
    } else if (selectedTeachingMode == 'Offline') {
      mode = 'Offline';
    } else if (selectedTeachingMode == 'Online') {
      mode = 'Online';
    }
  }

  // Build the base payload
  Map<String, dynamic> payload = {
    "phone": phone.trim(),
    "name": name.trim(),
    "password": password.trim(),
    "exp": int.tryParse(experience.trim()) ?? 0,
    "subjects": selectedSubjects,
    "classes": selectedClasses,
    "board": selectedBoard?['_id'] ?? "6878f13384242013f84a0ecc",
    "medium": selectedMedium ?? "English",
    "mode": mode,  // ✅ Send as string, not array
    "fee": int.tryParse(monthlyFee.trim()) ?? 0,
    "address": address?.trim() ?? '',
    "lat": lat ?? 0.0,
    "lng": lng ?? 0.0,
  };

  // ✅ Add optional fields only if they have values
  if (demoPolicy != null && demoPolicy.isNotEmpty) {
    payload["demoPolicy"] = demoPolicy;
  }

  if (demoPrice != null && demoPrice.isNotEmpty) {
    payload["demoPrice"] = int.tryParse(demoPrice.trim()) ?? 0;
  }

  if (bankUpi != null && bankUpi.isNotEmpty) {
    payload["bankUpi"] = bankUpi.trim();
  }

  return payload;
}

}
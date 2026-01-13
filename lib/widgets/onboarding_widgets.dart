import 'package:flutter/material.dart';

class OnboardingWidgets {
  // Step Indicator Widget
  static Widget buildStepIndicator(int currentStep) {
    return Row(
      children: [
        _buildStepCircle(1, "Role", currentStep),
        _buildStepLine(),
        _buildStepCircle(2, "Verify", currentStep),
        _buildStepLine(),
        _buildStepCircle(3, "Details", currentStep),
      ],
    );
  }

  static Widget _buildStepCircle(
    int stepNumber,
    String label,
    int currentStep,
  ) {
    bool isActive = currentStep >= stepNumber;
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? const Color(0xFFE11D48) : Colors.grey.shade300,
            ),
            child: Center(
              child: Text(
                stepNumber.toString(),
                style: TextStyle(
                  color: isActive ? Colors.white : Colors.grey.shade600,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isActive ? const Color(0xFFE11D48) : Colors.grey.shade600,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildStepLine() {
    return Container(
      height: 2,
      width: 30,
      margin: const EdgeInsets.only(bottom: 20),
      color: Colors.grey.shade300,
    );
  }

  // Header Card Widget
  static Widget buildHeaderCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      color: const Color(0xFFE11D48),
      elevation: 8,
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: const [
            Text("🎒", style: TextStyle(fontSize: 44)),
            SizedBox(height: 12),
            Text(
              "Welcome to GyanDoot",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 6),
            Text(
                        'Trusted Offline & Online Tution Platform',
              style: TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Role Card Widget
  static Widget roleCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: isSelected ? 8 : 4,
      color: isSelected
          ? const Color(0xFFE11D48).withOpacity(0.1)
          : Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: isSelected
                ? Border.all(color: const Color(0xFFE11D48), width: 2)
                : null,
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: isSelected
                    ? const Color(0xFFE11D48)
                    : const Color(0xFFFECACA),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : const Color(0xFFBE123C),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? const Color(0xFFE11D48)
                            : Colors.black87,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(Icons.check_circle, color: Color(0xFFE11D48)),
            ],
          ),
        ),
      ),
    );
  }

  // Primary Button Widget
  static Widget primaryButton({
    required String text,
    required VoidCallback? onPressed,
    bool isLoading = false,
    IconData? icon,
  }) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFE11D48),
        minimumSize: const Size(double.infinity, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: isLoading ? null : onPressed,
      icon: isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : Icon(icon ?? Icons.check, color: Colors.white),
      label: Text(text, style: const TextStyle(color: Colors.white)),
    );
  }

  // Secondary Button Widget
  static Widget secondaryButton({
    required String text,
    required VoidCallback? onPressed,
    bool isLoading = false,
    IconData? icon,
    Color? backgroundColor,
  }) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor ?? const Color(0xFFF97316),
        minimumSize: const Size(double.infinity, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: isLoading ? null : onPressed,
      icon: isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : Icon(icon ?? Icons.send, color: Colors.white),
      label: Text(text, style: const TextStyle(color: Colors.white)),
    );
  }

  // Custom TextField Widget
  static Widget customTextField({
    required TextEditingController controller,
    required String labelText,
    String? hintText,
    IconData? prefixIcon,
    bool obscureText = false,
    TextInputType? keyboardType,
    int maxLines = 1,
    bool enabled = true,
    int? maxLength,

    // 🔥 New optional suffix icon button
    IconData? suffixIcon,
    VoidCallback? onSuffixIconPressed,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      maxLines: maxLines,
      maxLength: maxLength,
      enabled: enabled,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText ?? "Enter $labelText",
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, color: const Color(0xFFE11D48))
            : null,
        suffixIcon: suffixIcon != null
            ? IconButton(
                icon: Icon(suffixIcon, color: const Color(0xFFE11D48)),
                onPressed: onSuffixIconPressed,
              )
            : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE11D48), width: 2),
        ),
        counterText: maxLength != null ? "" : null,
      ),
    );
  }
}

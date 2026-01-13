import 'package:flutter/material.dart';

class TermsAndConditionsPage extends StatelessWidget {
  const TermsAndConditionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms and Conditions'),
        backgroundColor: Colors.indigo,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.indigo.shade50, Colors.blue.shade50],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Card
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      Icon(
                         Icons.menu_book,
                        size: 60,
                        color: Colors.indigo,
                      ),
                      const SizedBox(height: 15),
                      const Text(
                        'GyaanDoot',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Last Updated: December 15, 2025',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 25),

              // Terms Content
              _buildSection(
                '1. Acceptance of Terms',
                'By accessing and using GyaanDoot ("the Application"), you accept and agree to be bound by the terms and conditions of this agreement. If you do not agree to these terms, please do not use the Application.',
              ),
              _buildSection(
                '2. Use of Service',
                'GyaanDoot provides educational content and knowledge-sharing services. You agree to use the Application only for lawful purposes and in accordance with these Terms and Conditions.',
              ),
              _buildSection(
                '3. User Accounts',
                'You are responsible for maintaining the confidentiality of your account credentials. You agree to accept responsibility for all activities that occur under your account. Notify us immediately of any unauthorized use of your account.',
              ),
              _buildSection(
                '4. Intellectual Property',
                'All content, features, and functionality of GyaanDoot are owned by us and are protected by international copyright, trademark, and other intellectual property laws. You may not reproduce, distribute, or create derivative works without our express written permission.',
              ),
              _buildSection(
                '5. User Content',
                'You retain ownership of any content you submit to GyaanDoot. By posting content, you grant us a non-exclusive, worldwide, royalty-free license to use, reproduce, and distribute your content within the Application.',
              ),
              _buildSection(
                '6. Privacy Policy',
                'Your use of GyaanDoot is also governed by our Privacy Policy. We collect and process your data in accordance with applicable data protection laws. Please review our Privacy Policy to understand our practices.',
              ),
              _buildSection(
                '7. Prohibited Activities',
                'You agree not to engage in any of the following activities:\n• Violating laws or regulations\n• Infringing intellectual property rights\n• Transmitting harmful code or malware\n• Harassing or threatening other users\n• Attempting to gain unauthorized access',
              ),
              _buildSection(
                '8. Disclaimer of Warranties',
                'GyaanDoot is provided "as is" without warranties of any kind, either express or implied. We do not guarantee that the Application will be error-free, secure, or continuously available.',
              ),
              _buildSection(
                '9. Limitation of Liability',
                'To the fullest extent permitted by law, GyaanDoot shall not be liable for any indirect, incidental, special, consequential, or punitive damages resulting from your use or inability to use the Application.',
              ),
              _buildSection(
                '10. Modifications',
                'We reserve the right to modify these Terms and Conditions at any time. Changes will be effective immediately upon posting. Your continued use of the Application constitutes acceptance of the modified terms.',
              ),
              _buildSection(
                '11. Termination',
                'We may terminate or suspend your access to GyaanDoot immediately, without prior notice, for any breach of these Terms and Conditions or for any other reason at our sole discretion.',
              ),
              _buildSection(
                '12. Governing Law',
                'These Terms and Conditions shall be governed by and construed in accordance with the laws of India, without regard to its conflict of law provisions.',
              ),
              _buildSection(
                '13. Contact Information',
                'If you have any questions about these Terms and Conditions, please contact us through the Contact Us page in the Application.',
              ),

              const SizedBox(height: 30),

              // Acceptance Button
              Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 15,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
                    'I Accept',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.indigo,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              content,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
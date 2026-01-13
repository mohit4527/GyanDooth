import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/StudentProfileProvider.dart';

class StudentProfileEditPage extends ConsumerStatefulWidget {
  final String token;
  const StudentProfileEditPage({super.key, required this.token});

  @override
  ConsumerState<StudentProfileEditPage> createState() =>
      _StudentProfileEditPageState();
}

class _StudentProfileEditPageState
    extends ConsumerState<StudentProfileEditPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _classController = TextEditingController();
  final _boardController = TextEditingController();
  final _mediumController = TextEditingController();
  final _prefController = TextEditingController();
  final _budgetController = TextEditingController();
  final _addressController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final student = ref.read(studentProvider).student;
    if (student != null) {
      _nameController.text = student.name ?? "";
      _classController.text = student.studentClass ?? "";
      _boardController.text = student.board ?? "";
      _mediumController.text = student.medium ?? "";
      _prefController.text = student.pref ?? "";
      _budgetController.text = student.budget?.toString() ?? "";
      _addressController.text = student.address ?? "";
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _classController.dispose();
    _boardController.dispose();
    _mediumController.dispose();
    _prefController.dispose();
    _budgetController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final studentState = ref.watch(studentProvider);

    return Scaffold(
      appBar: AppBar(title: const Text("Edit Profile")),
      body: studentState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    buildTextField("Name", _nameController),
                    buildTextField("Class", _classController),
                    buildTextField("Board", _boardController),
                    buildTextField("Medium", _mediumController),
                    buildTextField("Preference", _prefController),
                    buildTextField(
                      "Budget",
                      _budgetController,
                      keyboard: TextInputType.number,
                    ),
                    buildTextField("Address", _addressController),
                    buildTextField(
                      "Password",
                      _passwordController,
                      obscure: true,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () async {
                        if (_formKey.currentState!.validate()) {
                          final body = {
                            "name": _nameController.text,
                            "class": _classController.text,
                            "board": _boardController.text,
                            "medium": _mediumController.text,
                            "pref": _prefController.text,
                            "budget": int.tryParse(_budgetController.text) ?? 0,
                            "address": _addressController.text,
                            "password": _passwordController.text,
                          };

                          final success = await ref
                              .read(studentProvider.notifier)
                              .updateStudentProfile(widget.token, body);

                          if (success && mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Profile updated successfully"),
                              ),
                            );
                            Navigator.pop(context);
                          } else {
                            // Debug print to see actual error
                            print("Update failed. Error: ${studentState.error}");
                            
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  studentState.error ?? "Update failed",
                                ),
                              ),
                            );
                          }
                        }
                      },
                      child: const Text("Save Changes"),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget buildTextField(
    String label,
    TextEditingController controller, {
    bool obscure = false,
    TextInputType keyboard = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: (value) =>
            value == null || value.isEmpty ? "Enter $label" : null,
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../models/book_model.dart';
import '../../providers/book_provider.dart';
import '../../theme/app_theme.dart';
import '../common/book_seller_status_screen.dart';
import '../../services/session_manager.dart';

class BookSellScreen extends ConsumerStatefulWidget {
  const BookSellScreen({super.key});

  @override
  ConsumerState<BookSellScreen> createState() => _BookSellScreenState();
}

class _BookSellScreenState extends ConsumerState<BookSellScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _cityController = TextEditingController();
  final _pincodeController = TextEditingController();

  String _selectedCondition = 'used';
  String _selectedCategory = 'Textbook';
  String _selectedSellerType = 'teacher';
  final List<String> _selectedImagePaths = [];
  final ImagePicker _picker = ImagePicker();

  final List<String> _conditions = ['new', 'like_new', 'used', 'fair'];
  final List<String> _categories = [
    'Textbook',
    'Novel',
    'Reference',
    'Comics',
    'Magazine',
    'Other',
  ];
  final List<String> _sellerTypes = ['teacher', 'student'];
  final List<String> _deliveryOptions = [
    'Home Delivery',
    'Pickup Only',
    'Both',
  ];
  String _selectedDeliveryOption = 'Home Delivery';

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bookState = ref.watch(bookProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      appBar: AppBar(
        title: const Text(
          'Sell a Book',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        ),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const BookSellerStatusScreen(
                    title: "My Book Orders",
                    userType: "teacher",
                  ),
                ),
              );
            },
            icon: const Icon(Icons.shopping_bag_outlined),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Book Information Section
              _buildSectionCard(
                title: 'Book Information',
                icon: Icons.book,
                children: [
                  _buildTextField(
                    controller: _titleController,
                    label: 'Book Title',
                    hint: 'e.g., Mathematics Class 10',
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter book title';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _authorController,
                    label: 'Author',
                    hint: 'e.g., RD Sharma',
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter author name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildDropdownField(
                    label: 'Category',
                    value: _selectedCategory,
                    items: _categories,
                    onChanged: (value) {
                      setState(() {
                        _selectedCategory = value!;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Pricing & Condition Section
              _buildSectionCard(
                title: 'Pricing & Condition',
                icon: Icons.attach_money,
                children: [
                  _buildTextField(
                    controller: _priceController,
                    label: 'Price (₹)',
                    hint: 'Enter selling price',
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter price';
                      }
                      if (int.tryParse(value) == null) {
                        return 'Please enter valid price';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildDropdownField(
                    label: 'Condition',
                    value: _selectedCondition,
                    items: _conditions,
                    displayMapper: _getConditionLabel,
                    onChanged: (value) {
                      setState(() {
                        _selectedCondition = value!;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Description Section
              _buildSectionCard(
                title: 'Description',
                icon: Icons.description,
                children: [
                  _buildTextField(
                    controller: _descriptionController,
                    label: 'Description',
                    hint: 'Describe the book condition, any damages, etc.',
                    maxLines: 4,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter description';
                      }
                      return null;
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Location Section
              _buildSectionCard(
                title: 'Location',
                icon: Icons.location_on,
                children: [
                  _buildTextField(
                    controller: _cityController,
                    label: 'City',
                    hint: 'e.g., Delhi',
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter city';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(
                    controller: _pincodeController,
                    label: 'Pincode',
                    hint: 'e.g., 110001',
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter pincode';
                      }
                      if (value.length != 6) {
                        return 'Please enter valid 6-digit pincode';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _buildDropdownField(
                    label: 'Delivery Option',
                    value: _selectedDeliveryOption,
                    items: _deliveryOptions,
                    onChanged: (value) {
                      setState(() {
                        _selectedDeliveryOption = value!;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Seller Information Section
              _buildSectionCard(
                title: 'Seller Information',
                icon: Icons.person,
                children: [
                  _buildDropdownField(
                    label: 'Seller Type',
                    value: _selectedSellerType,
                    items: _sellerTypes,
                    displayMapper: (value) =>
                        value == 'teacher' ? 'Teacher' : 'Student',
                    onChanged: (value) {
                      setState(() {
                        _selectedSellerType = value!;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Images Section
              _buildSectionCard(
                title: 'Book Images',
                icon: Icons.camera_alt,
                children: [_buildImageSection()],
              ),
              const SizedBox(height: 30),

              // Submit Button
              Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: AppColors.primaryGradient,
                  boxShadow: [AppColors.defaultShadow],
                ),
                child: ElevatedButton(
                  onPressed: bookState.isLoading ? null : _submitBook,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: bookState.isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.publish, color: Colors.white),
                            const SizedBox(width: 8),
                            Text(
                              'Post Book for Sale',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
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

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.lightGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [AppColors.defaultShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: AppColors.textSecondary),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.primary.withOpacity(0.3)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.primary, width: 2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.primary.withOpacity(0.3)),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
    String Function(String)? displayMapper,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            color: Colors.white,
          ),
          child: DropdownButtonFormField<String>(
            initialValue: value,
            onChanged: onChanged,
            decoration: InputDecoration(
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
            items: items.map((String item) {
              return DropdownMenuItem<String>(
                value: item,
                child: Text(displayMapper != null ? displayMapper(item) : item),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Add photos of your book (Optional)',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
            ),
            TextButton.icon(
              onPressed: _pickImages,
              icon: Icon(Icons.add_photo_alternate, color: AppColors.primary),
              label: Text(
                'Add Images',
                style: TextStyle(color: AppColors.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_selectedImagePaths.isNotEmpty)
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _selectedImagePaths.length,
              itemBuilder: (context, index) {
                return Container(
                  margin: const EdgeInsets.only(right: 12),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(_selectedImagePaths[index]),
                          width: 80,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedImagePaths.removeAt(index);
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.danger,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  String _getConditionLabel(String condition) {
    switch (condition.toLowerCase()) {
      case 'new':
        return 'New';
      case 'like_new':
        return 'Like New';
      case 'used':
        return 'Used';
      case 'fair':
        return 'Fair';
      default:
        return condition;
    }
  }

  Future<void> _pickImages() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage();
      if (images.isNotEmpty) {
        setState(() {
          _selectedImagePaths.addAll(images.map((image) => image.path));
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error picking images: ${e.toString()}'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _submitBook() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      // Get current user's ID from session
      final String? currentUserId = await SessionManager.getUserId();
      
      if (currentUserId == null || currentUserId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User session not found. Please login again.')),
        );
        return;
      }

      final bookRequest = BookRequest(
        title: _titleController.text.trim(),
        author: _authorController.text.trim(),
        price: int.parse(_priceController.text.trim()),
        condition: _selectedCondition,
        description: _descriptionController.text.trim(),
        category: _selectedCategory,
        city: _cityController.text.trim(),
        pincode: _pincodeController.text.trim(),
        sellerType: _selectedSellerType,
        sellerId: currentUserId,
        imagePaths: _selectedImagePaths.isNotEmpty ? _selectedImagePaths : null,
      );

      final success = await ref
          .read(bookProvider.notifier)
          .postBook(bookRequest);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Text('Book posted successfully!'),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );

        // Clear form
        _formKey.currentState!.reset();
        _titleController.clear();
        _authorController.clear();
        _priceController.clear();
        _descriptionController.clear();
        _cityController.clear();
        _pincodeController.clear();
        setState(() {
          _selectedImagePaths.clear();
          _selectedCondition = 'used';
          _selectedCategory = 'Textbook';
          _selectedSellerType = 'teacher';
        });

        // Navigate back
        Navigator.pop(context);
      } else {
        final bookState = ref.read(bookProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(bookState.error ?? 'Failed to post book'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }
}

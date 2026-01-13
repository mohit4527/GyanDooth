import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/teacher_model.dart';
import '../theme/app_theme.dart';
import '../services/razorpay_service.dart';
import '../providers/booked_teachers_provider.dart';
import 'booking_plan_dialog.dart';

class PublicTeacherCard extends ConsumerStatefulWidget {
  final Teacher teacher;
  final VoidCallback? onBookDemo;

  const PublicTeacherCard({super.key, required this.teacher, this.onBookDemo});

  @override
  ConsumerState<PublicTeacherCard> createState() => _PublicTeacherCardState();
}

class _PublicTeacherCardState extends ConsumerState<PublicTeacherCard> {
  late RazorpayService _razorpayService;
  bool _isProcessing = false;
  bool? _isBooked; // Cache booking status
  bool _checkingBooking = false;

  @override
  void initState() {
    super.initState();
    _razorpayService = RazorpayService();
    // Check booking status on init
    _checkBookingStatus();
  }

  Future<void> _checkBookingStatus() async {
    if (_checkingBooking) return;

    setState(() {
      _checkingBooking = true;
    });

    final isBooked = await ref
        .read(bookedTeachersProvider.notifier)
        .checkAndCacheTeacherBooking(widget.teacher.id);

    if (mounted) {
      setState(() {
        _isBooked = isBooked;
        _checkingBooking = false;
      });
    }
  }

  @override
  void dispose() {
    _razorpayService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () => _showTeacherDetails(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Teacher Info Row
              Row(
                children: [
                  // Avatar
                  CircleAvatar(
                    backgroundColor: AppColors.accentLight,
                    radius: 30,
                    child: Text(
                      widget.teacher.name.isNotEmpty
                          ? widget.teacher.name[0].toUpperCase()
                          : 'T',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Teacher Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.teacher.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.star,
                              size: 16,
                              color: Colors.amber,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${widget.teacher.exp}+ yrs exp',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Home Tuition Available',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Home Tuition Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.home,
                          size: 14,
                          color: Colors.green.shade700,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Home',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Subjects
              if (widget.teacher.subjects.isNotEmpty) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: widget.teacher.subjects.take(3).map((subject) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentLight.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.primary.withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        subject,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
              ],

              // Classes & Board
              Row(
                children: [
                  if (widget.teacher.classes.isNotEmpty) ...[
                    const Icon(
                      Icons.class_,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      widget.teacher.classes.take(2).join(', '),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(width: 12),
                  const Icon(
                    Icons.school,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    widget.teacher.board.name,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Price Info
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Monthly Fee',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '₹${widget.teacher.fee}/month',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: widget.teacher.isFreeDemo
                          ? Colors.green.shade50
                          : Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: widget.teacher.isFreeDemo
                            ? Colors.green.shade200
                            : Colors.orange.shade200,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.teacher.isFreeDemo
                              ? Icons.check_circle
                              : Icons.money,
                          size: 14,
                          color: widget.teacher.isFreeDemo
                              ? Colors.green.shade700
                              : Colors.orange.shade700,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Demo: ${widget.teacher.demoPriceString}',
                          style: TextStyle(
                            fontSize: 11,
                            color: widget.teacher.isFreeDemo
                                ? Colors.green.shade700
                                : Colors.orange.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Two Action Buttons or Already Booked Badge
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    // Use cached booking status
    final isBooked = _isBooked ?? false;

    if (_checkingBooking) {
      // Show loading indicator while checking
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: const Center(
          child: SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (isBooked) {
      // Show "Already Booked" badge
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF10B981), Color(0xFF059669)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF10B981).withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            const Text(
              'Already Booked',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    // Show normal booking buttons
    return Row(
      children: [
        // Book Demo Button
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _handleBookDemo(context),
            icon: const Icon(Icons.calendar_today, size: 16),
            label: const Text('Book Demo'),
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.teacher.isFreeDemo
                  ? Colors.green
                  : AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Book Teacher Button
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _handleBookTeacher(context),
            icon: const Icon(Icons.person_add, size: 16),
            label: const Text('Book Teacher'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 10),
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _handleBookDemo(BuildContext context) async {
    if (_isProcessing) return;

    // Show plan dialog first
    final confirmed = await BookingPlanDialog.show(
      context: context,
      teacher: widget.teacher,
      type: 'demo',
      onConfirm: () async {
        setState(() => _isProcessing = true);

        try {
          if (widget.teacher.isFreeDemo) {
            // Free demo - directly book without payment
            // TODO: Call API to book free demo
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '\u2705 Free demo booked with ${widget.teacher.name}!',
                  ),
                  backgroundColor: Colors.green,
                ),
              );
            }
          } else {
            // Paid demo - start Razorpay payment
            await _razorpayService.startPayment(
              teacherId: widget.teacher.id,
              type: 'demo',
              teacherName: widget.teacher.name,
              amount: widget.teacher.demoPrice,
              context: context,
              onPaymentSuccess: (bookingId, response) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('\u2705 Demo class booked successfully!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              onPaymentError: (message) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('\u274c $message'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
            );
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('\u274c Error: ${e.toString()}'),
                backgroundColor: Colors.red,
              ),
            );
          }
        } finally {
          if (mounted) {
            setState(() => _isProcessing = false);
          }
        }
      },
    );

    if (widget.onBookDemo != null && confirmed == true) {
      widget.onBookDemo!();
    }
  }

  void _handleBookTeacher(BuildContext context) async {
    if (_isProcessing) return;

    // Show plan dialog first
    final confirmed = await BookingPlanDialog.show(
      context: context,
      teacher: widget.teacher,
      type: 'class',
      onConfirm: () async {
        setState(() => _isProcessing = true);

        try {
          // Start Razorpay payment for teacher booking
          await _razorpayService.startPayment(
            teacherId: widget.teacher.id,
            type: 'class',
            teacherName: widget.teacher.name,
            amount: widget.teacher.fee,
            context: context,
            onPaymentSuccess: (bookingId, response) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('\u2705 Teacher booked successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            onPaymentError: (message) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('\u274c $message'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
          );
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('\u274c Error: ${e.toString()}'),
                backgroundColor: Colors.red,
              ),
            );
          }
        } finally {
          if (mounted) {
            setState(() => _isProcessing = false);
          }
        }
      },
    );
  }

  void _showTeacherDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => TeacherDetailsSheet(teacher: widget.teacher),
    );
  }
}

// Teacher Details Bottom Sheet
class TeacherDetailsSheet extends ConsumerStatefulWidget {
  final Teacher teacher;

  const TeacherDetailsSheet({super.key, required this.teacher});

  @override
  ConsumerState<TeacherDetailsSheet> createState() =>
      _TeacherDetailsSheetState();
}

class _TeacherDetailsSheetState extends ConsumerState<TeacherDetailsSheet> {
  bool? _isBooked;
  bool _checkingBooking = false;

  @override
  void initState() {
    super.initState();
    _checkBookingStatus();
  }

  Future<void> _checkBookingStatus() async {
    if (_checkingBooking) return;

    setState(() {
      _checkingBooking = true;
    });

    final isBooked = await ref
        .read(bookedTeachersProvider.notifier)
        .checkAndCacheTeacherBooking(widget.teacher.id);

    if (mounted) {
      setState(() {
        _isBooked = isBooked;
        _checkingBooking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Drag Handle
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Teacher Header
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.accentLight,
                            radius: 40,
                            child: Text(
                              widget.teacher.name.isNotEmpty
                                  ? widget.teacher.name[0].toUpperCase()
                                  : 'T',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 32,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.teacher.name,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${widget.teacher.exp}+ years experience',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Mode Info
                      _buildDetailSection(
                        icon: Icons.home,
                        title: 'Teaching Mode',
                        value: widget.teacher.modeString,
                      ),

                      // Subjects
                      if (widget.teacher.subjects.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        const Text(
                          'Subjects',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: widget.teacher.subjects.map((subject) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accentLight.withOpacity(0.3),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.primary.withOpacity(0.3),
                                ),
                              ),
                              child: Text(
                                subject,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],

                      // Classes
                      if (widget.teacher.classes.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        const Text(
                          'Classes',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.teacher.classes.join(', '),
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],

                      // Board
                      const SizedBox(height: 16),
                      const Text(
                        'Board',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.teacher.board.name,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),

                      // Medium
                      const SizedBox(height: 16),
                      const Text(
                        'Medium',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.teacher.medium,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Pricing Information
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.accentLight.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.primary.withOpacity(0.3),
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Monthly Fee:',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  '₹${widget.teacher.fee}/month',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Demo Class:',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: widget.teacher.isFreeDemo
                                        ? Colors.green.shade100
                                        : Colors.orange.shade100,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    widget.teacher.demoPriceString,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: widget.teacher.isFreeDemo
                                          ? Colors.green.shade700
                                          : Colors.orange.shade700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Action Buttons
                      if (_isBooked == true)
                        // Already Booked Badge
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            vertical: 16,
                            horizontal: 16,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green, width: 2),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                                size: 24,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Already Booked',
                                style: TextStyle(
                                  color: Colors.green.shade700,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (_checkingBooking)
                        // Loading state
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else
                        // Normal booking buttons
                        Column(
                          children: [
                            Row(
                              children: [
                                // Book Demo Button
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      if (widget.teacher.isFreeDemo) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              '✅ Free demo booked with ${widget.teacher.name}!',
                                            ),
                                            backgroundColor: Colors.green,
                                          ),
                                        );
                                        // TODO: Call API to book free demo
                                      } else {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Processing demo booking (₹${widget.teacher.demoPrice})...',
                                            ),
                                            backgroundColor: AppColors.primary,
                                          ),
                                        );
                                        // TODO: Call API to book paid demo
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.calendar_today,
                                      size: 18,
                                    ),
                                    label: Text(
                                      widget.teacher.isFreeDemo
                                          ? 'Book Free Demo'
                                          : 'Book Demo (${widget.teacher.demoPriceString})',
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: widget.teacher.isFreeDemo
                                          ? Colors.green
                                          : AppColors.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Book Teacher Button
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Booking ${widget.teacher.name} as your teacher...',
                                      ),
                                      backgroundColor: AppColors.primary,
                                    ),
                                  );
                                  // TODO: Call API to book teacher
                                },
                                icon: const Icon(Icons.person_add, size: 18),
                                label: Text(
                                  'Book Teacher (\u20b9${widget.teacher.fee}/month)',
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  side: const BorderSide(
                                    color: AppColors.primary,
                                    width: 2,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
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
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailSection({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

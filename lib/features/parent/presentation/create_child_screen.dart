import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_logo.dart';
import '../state/parent_controller.dart';

class CreateChildScreen extends StatefulWidget {
  const CreateChildScreen({super.key});

  @override
  State<CreateChildScreen> createState() => _CreateChildScreenState();
}

class _CreateChildScreenState extends State<CreateChildScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _dobController = TextEditingController();
  final _usernameController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  int _selectedAvatarIndex = 0;
  int _selectedStartingPoint = 1; // 0: Visual Blocks, 1: Coding
  bool _pinObscure = true;
  bool _confirmPinObscure = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _dobController.dispose();
    _usernameController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 8, now.month, now.day),
      firstDate: DateTime(now.year - 18),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        _dobController.text =
            '${picked.month.toString().padLeft(2, '0')}/${picked.day.toString().padLeft(2, '0')}/${picked.year}';
      });
    }
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final finalName = name.isEmpty ? 'Malak Ahmed' : name;

    setState(() => _isSubmitting = true);
    try {
      final parent = context.read<ParentController>();
      await parent.addChild(
        nickname: finalName,
        birthdate: DateTime.now().subtract(const Duration(days: 365 * 8)),
      );
    } catch (_) {
      // Fallback for visual demo
    } finally {
      if (mounted) {
        context.go('/confirm-child?name=${Uri.encodeComponent(finalName)}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 24,
        title: const AppLogo(height: 32),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 24),
            child: OutlinedButton.icon(
              onPressed: () => context.go('/dashboard'),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text(
                'Back to My Children',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.ink,
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Let's create your child's profile",
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tell us a little about your child so we can personalize their learning journey.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13.5),
                  ),
                  const SizedBox(height: 24),

                  // Form Card 1: Main Info & Avatars
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Child's Name
                        const Text(
                          "Child's name",
                          style: TextStyle(
                            color: AppColors.navy,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            hintText: "Enter your child's name",
                            hintStyle: const TextStyle(
                              color: AppColors.faint,
                              fontSize: 13,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Date of birth & Username
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth > 420;
                            return Flex(
                              direction: isWide
                                  ? Axis.horizontal
                                  : Axis.vertical,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: isWide ? 1 : 0,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Date of birth',
                                        style: TextStyle(
                                          color: AppColors.navy,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        controller: _dobController,
                                        readOnly: true,
                                        onTap: _selectDate,
                                        decoration: InputDecoration(
                                          hintText: 'mm/dd/yyyy',
                                          hintStyle: const TextStyle(
                                            color: AppColors.faint,
                                            fontSize: 13,
                                          ),
                                          suffixIcon: const Icon(
                                            Icons.calendar_today_outlined,
                                            size: 18,
                                            color: AppColors.slate,
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 12,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFE2E8F0),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isWide)
                                  const SizedBox(width: 16)
                                else
                                  const SizedBox(height: 16),
                                Expanded(
                                  flex: isWide ? 1 : 0,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Username',
                                        style: TextStyle(
                                          color: AppColors.navy,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        controller: _usernameController,
                                        decoration: InputDecoration(
                                          hintText: "Enter your child's name",
                                          hintStyle: const TextStyle(
                                            color: AppColors.faint,
                                            fontSize: 13,
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 12,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFE2E8F0),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 18),

                        // PIN fields
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth > 420;
                            return Flex(
                              direction: isWide
                                  ? Axis.horizontal
                                  : Axis.vertical,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: isWide ? 1 : 0,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Create a 4-Digit PIN',
                                        style: TextStyle(
                                          color: AppColors.navy,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        controller: _pinController,
                                        obscureText: _pinObscure,
                                        keyboardType: TextInputType.number,
                                        maxLength: 4,
                                        decoration: InputDecoration(
                                          counterText: '',
                                          prefixIcon: const Icon(
                                            Icons.more_horiz_rounded,
                                            size: 20,
                                            color: AppColors.slate,
                                          ),
                                          suffixIcon: IconButton(
                                            icon: Icon(
                                              _pinObscure
                                                  ? Icons.visibility_outlined
                                                  : Icons
                                                        .visibility_off_outlined,
                                              size: 18,
                                              color: AppColors.slate,
                                            ),
                                            onPressed: () => setState(
                                              () => _pinObscure = !_pinObscure,
                                            ),
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 12,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFE2E8F0),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isWide)
                                  const SizedBox(width: 16)
                                else
                                  const SizedBox(height: 16),
                                Expanded(
                                  flex: isWide ? 1 : 0,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Confirm PIN',
                                        style: TextStyle(
                                          color: AppColors.navy,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        controller: _confirmPinController,
                                        obscureText: _confirmPinObscure,
                                        keyboardType: TextInputType.number,
                                        maxLength: 4,
                                        decoration: InputDecoration(
                                          counterText: '',
                                          prefixIcon: const Icon(
                                            Icons.check_circle_outline,
                                            size: 18,
                                            color: AppColors.slate,
                                          ),
                                          suffixIcon: IconButton(
                                            icon: Icon(
                                              _confirmPinObscure
                                                  ? Icons.visibility_outlined
                                                  : Icons
                                                        .visibility_off_outlined,
                                              size: 18,
                                              color: AppColors.slate,
                                            ),
                                            onPressed: () => setState(
                                              () => _confirmPinObscure =
                                                  !_confirmPinObscure,
                                            ),
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 12,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFE2E8F0),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 24),

                        // Avatar Selection
                        const Text(
                          'Choose an avatar',
                          style: TextStyle(
                            color: AppColors.navy,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 14),

                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 1.35,
                              ),
                          itemCount: 8,
                          itemBuilder: (context, index) {
                            final isSelected = _selectedAvatarIndex == index;
                            return InkWell(
                              onTap: () =>
                                  setState(() => _selectedAvatarIndex = index),
                              borderRadius: BorderRadius.circular(12),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFAFAFA),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFF3B82F6)
                                        : const Color(0xFFE2E8F0),
                                    width: isSelected ? 2 : 1,
                                  ),
                                ),
                                child: Center(
                                  child: AvatarBlobWidget(
                                    index: index,
                                    size: 38,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Form Card 2: Choose starting point
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '2. Choose starting point',
                          style: TextStyle(
                            color: AppColors.navy,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 16),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth > 480;
                            return Flex(
                              direction: isWide
                                  ? Axis.horizontal
                                  : Axis.vertical,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  flex: isWide ? 1 : 0,
                                  child: _StartingPointCard(
                                    title: 'Visual Blocks',
                                    subtitle: 'Drag-and-drop logic puzzles, interactive stories, and beginner game loops.',
                                    badgeText: 'Age 5 - 9',
                                    badgeColor: const Color(0xFFCBD5E1),
                                    badgeTextColor: const Color(0xFF475569),
                                    icon: Icons.widgets_outlined,
                                    isSelected: _selectedStartingPoint == 0,
                                    onTap: () => setState(
                                      () => _selectedStartingPoint = 0,
                                    ),
                                  ),
                                ),
                                if (isWide)
                                  const SizedBox(width: 16)
                                else
                                  const SizedBox(height: 12),
                                Expanded(
                                  flex: isWide ? 1 : 0,
                                  child: _StartingPointCard(
                                    title: 'Coding',
                                    subtitle: 'Build strong coding foundations through hands-on Python projects',
                                    badgeText: 'Recommended',
                                    badgeColor: const Color(0xFF2563EB),
                                    badgeTextColor: Colors.white,
                                    icon: Icons.code_rounded,
                                    isSelected: _selectedStartingPoint == 1,
                                    onTap: () => setState(
                                      () => _selectedStartingPoint = 1,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Bottom action row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      OutlinedButton(
                        onPressed: () => context.go('/dashboard'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.ink,
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                          backgroundColor: Colors.white,
                        ),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: _isSubmitting ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 14,
                          ),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Create Child Profile'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StartingPointCard extends StatelessWidget {
  const _StartingPointCard({
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.badgeColor,
    required this.badgeTextColor,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String badgeText;
  final Color badgeColor;
  final Color badgeTextColor;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF2563EB)
                : const Color(0xFFE2E8F0),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 24, color: const Color(0xFF2563EB)),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      color: badgeTextColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AvatarBlobWidget extends StatelessWidget {
  const AvatarBlobWidget({super.key, required this.index, this.size = 36});

  final int index;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = [
      const Color(0xFFB8E926), // Lime oblong
      const Color(0xFF22C55E), // Green hexagon
      const Color(0xFF3B82F6), // Blue tilted square
      const Color(0xFF8B5CF6), // Purple teardrop
      const Color(0xFFEC4899), // Pink circle
      const Color(0xFF06B6D4), // Cyan circle
      const Color(0xFFFACC15), // Yellow rounded box
      const Color(0xFFEF4444), // Red triangle
    ];

    final blobColor = colors[index % colors.length];

    return SizedBox(
      width: size,
      height: size,
      child: CustomPainterWidget(index: index, color: blobColor),
    );
  }
}

class CustomPainterWidget extends StatelessWidget {
  const CustomPainterWidget({
    super.key,
    required this.index,
    required this.color,
  });

  final int index;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPainterBox(index: index, color: color);
  }
}

class CustomPainterBox extends StatelessWidget {
  const CustomPainterBox({super.key, required this.index, required this.color});

  final int index;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: BlobPainter(index: index, color: color),
    );
  }
}

class BlobPainter extends CustomPainter {
  BlobPainter({required this.index, required this.color});

  final int index;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final eyePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    final path = Path();

    switch (index % 8) {
      case 0:
        // Lime capsule
        final rRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(2, 6, w - 4, h - 12),
          const Radius.circular(16),
        );
        path.addRRect(rRect);
        break;
      case 1:
        // Green polygon
        path.moveTo(w * 0.3, 2);
        path.lineTo(w * 0.7, 2);
        path.lineTo(w - 2, h * 0.4);
        path.lineTo(w * 0.8, h - 2);
        path.lineTo(w * 0.2, h - 2);
        path.lineTo(2, h * 0.4);
        path.close();
        break;
      case 2:
        // Blue rotated box
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(0.15);
        final boxRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: w * 0.75,
            height: h * 0.75,
          ),
          const Radius.circular(8),
        );
        canvas.drawRRect(boxRect, paint);
        canvas.drawCircle(const Offset(-4, 0), 2, eyePaint);
        canvas.drawCircle(const Offset(4, 0), 2, eyePaint);
        canvas.restore();
        return;
      case 3:
        // Purple teardrop
        path.moveTo(center.dx, 2);
        path.cubicTo(w * 0.8, h * 0.4, w, h * 0.7, center.dx, h - 2);
        path.cubicTo(0, h * 0.7, w * 0.2, h * 0.4, center.dx, 2);
        path.close();
        break;
      case 4:
        // Pink circle
        path.addOval(Rect.fromLTWH(3, 3, w - 6, h - 6));
        break;
      case 5:
        // Cyan circle
        path.addOval(Rect.fromLTWH(2, 4, w - 4, h - 8));
        break;
      case 6:
        // Yellow rounded box
        final rRect2 = RRect.fromRectAndRadius(
          Rect.fromLTWH(4, 4, w - 8, h - 8),
          const Radius.circular(10),
        );
        path.addRRect(rRect2);
        break;
      case 7:
        // Red triangle
        path.moveTo(center.dx, 4);
        path.lineTo(w - 2, h - 4);
        path.lineTo(2, h - 4);
        path.close();
        break;
    }

    canvas.drawPath(path, paint);

    // Draw eye dots
    final eyeY = h * 0.48;
    canvas.drawCircle(Offset(w * 0.4, eyeY), 2.2, eyePaint);
    canvas.drawCircle(Offset(w * 0.6, eyeY), 2.2, eyePaint);
  }

  @override
  bool shouldRepaint(covariant BlobPainter oldDelegate) =>
      oldDelegate.index != index || oldDelegate.color != color;
}

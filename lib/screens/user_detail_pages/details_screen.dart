import 'package:bmi_project/bottomNav/bottom_nav.dart';
import 'package:bmi_project/ui_helper/snackBar_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class UserDetailsScreen extends StatefulWidget {
  const UserDetailsScreen({super.key});

  @override
  State<UserDetailsScreen> createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends State<UserDetailsScreen> {
  static const Color _card = Color(0xFF171718);
  static const Color _border = Color(0xFF2A2A2C);
  static const Color _accent = Color(0xFFFF9800); // orange
  static const Color _accentDeep = Color(0xFFF57C00);
  static const Color _error = Color(0xFFF0603A);

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();

  String _weightUnit = 'kg';
  String _heightUnit = 'cm';
  String _gender = 'Male';

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _nameController.text = user.displayName ?? '';
    }
    // rebuild live preview (avatar + BMI) while typing
    _nameController.addListener(_onChanged);
    _weightController.addListener(_onChanged);
    _heightController.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  // CONVERT WEIGHT TO KG
  double? get _weightInKg {
    final value = double.tryParse(_weightController.text.trim());
    if (value == null) return null;
    if (_weightUnit == 'lb') {
      return value / 2.205;
    }
    return value;
  }

  // CONVERT HEIGHT TO CM
  double? get _heightInCm {
    final value = double.tryParse(_heightController.text.trim());
    if (value == null) return null;
    if (_heightUnit == 'in') {
      return value * 2.54;
    }
    return value;
  }

  // live BMI preview (null until inputs look valid)
  double? get _previewBmi {
    final w = _weightInKg;
    final h = _heightInCm;
    if (w == null || h == null || w <= 0 || h <= 0) return null;
    final m = h / 100;
    final bmi = w / (m * m);
    if (bmi < 8 || bmi > 80) return null;
    return bmi;
  }

  String _bmiCategory(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal weight';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  Color _bmiColor(double bmi) {
    if (bmi < 18.5) return const Color(0xFF4DA3FF);
    if (bmi < 25) return const Color(0xFF4CAF50);
    if (bmi < 30) return _accent;
    return _error;
  }

  // to get the first letter of username .
  String _getInitials(String name) {
    final parts = name
        .trim()
        .split(' ')
        .where((element) => element.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return 'U';
    }
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  // Main functionality
  Future<void> _saveAndContinue() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) {
      SnackBarHelper.show(
        'User session expired. Please login again.',
        context,
        Colors.red,
      );
      return;
    }
    final weightKg = _weightInKg;
    final heightCm = _heightInCm;
    if (weightKg == null || heightCm == null) {
      SnackBarHelper.show(
        'Please enter valid body measurements.',
        context,
        Colors.red,
      );
      return;
    }
    setState(() {
      _isSaving = true;
    });

    try {
      final firestore = FirebaseFirestore.instance;
      final userRef = firestore.collection('users').doc(firebaseUser.uid);
      final name = _nameController.text.trim();

      final userData = {
        'name': name,
        'email': firebaseUser.email ?? '',
        'initials': _getInitials(name),
        'heightCm': heightCm,
        'weightKg': weightKg,
        'gender': _gender,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Save user profile
      await userRef.set(userData, SetOptions(merge: true));

      // Save first/current weight in history
      await userRef.collection('weightEntries').add({
        'weightKg': weightKg,
        'date': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      SnackBarHelper.show(
        'Your details have been saved.',
        context,
        Colors.green,
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const BottomNav()),
      );
    } on FirebaseException {
      if (!mounted) return;
      SnackBarHelper.show('Unable to save your details.', context, Colors.red);
    } catch (e) {
      if (!mounted) return;
      SnackBarHelper.show(
        'Something went wrong. Please try again.',
        context,
        Colors.red,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  // ---------------- UI HELPERS ----------------

  InputDecoration _decoration(String label, IconData icon) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: c, width: w),
    );

    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.poppins(color: Colors.white38, fontSize: 13),
      floatingLabelStyle: GoogleFonts.poppins(color: _accent, fontSize: 12),
      prefixIcon: Icon(icon, color: Colors.white38, size: 20),
      filled: true,
      fillColor: _card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      errorStyle: GoogleFonts.poppins(color: _error, fontSize: 11),
      border: border(_border),
      enabledBorder: border(_border),
      focusedBorder: border(_accent, 1.5),
      errorBorder: border(_error),
      focusedErrorBorder: border(_error, 1.5),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String? Function(String?) validator,
    bool numeric = false,
    TextInputAction action = TextInputAction.next,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      cursorColor: _accent,
      textInputAction: action,
      textCapitalization:
      numeric ? TextCapitalization.none : TextCapitalization.words,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.name,
      inputFormatters:
      numeric ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))] : null,
      style: GoogleFonts.poppins(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      decoration: _decoration(label, icon),
    );
  }

  Widget _unitToggle({
    required String selected,
    required List<String> options,
    required ValueChanged<String> onSelect,
  }) {
    return Container(
      height: 56,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _card,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: options.map((option) {
          final isSelected = option == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(option),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? _accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  option,
                  style: GoogleFonts.poppins(
                    color: isSelected ? Colors.black : Colors.white60,
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _genderChip(String value, IconData icon) {
    final selected = _gender == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _gender = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? _accent.withValues(alpha: 0.14) : _card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? _accent : _border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: selected ? _accent : Colors.white38),
              const SizedBox(width: 6),
              Text(
                value,
                style: GoogleFonts.poppins(
                  color: selected ? _accent : Colors.white60,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepProgress() {
    Widget seg(bool filled) => Expanded(
      child: Container(
        height: 5,
        margin: const EdgeInsets.only(right: 6),
        decoration: BoxDecoration(
          color: filled ? _accent : _border,
          borderRadius: BorderRadius.circular(5),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'STEP 2 OF 3',
              style: GoogleFonts.poppins(
                color: _accent,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
              ),
            ),
            const Spacer(),
            Text(
              'Your details',
              style: GoogleFonts.poppins(color: Colors.white38, fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(children: [seg(true), seg(true), seg(false)]),
      ],
    );
  }

  Widget _buildAvatar() {
    return Center(
      child: Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_accent, _accentDeep],
          ),
          boxShadow: [
            BoxShadow(
              color: _accent.withValues(alpha: 0.30),
              blurRadius: 22,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              _getInitials(_nameController.text),
              key: ValueKey(_getInitials(_nameController.text)),
              style: GoogleFonts.poppins(
                color: Colors.black,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBmiPreview() {
    final bmi = _previewBmi;

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      child: bmi == null
          ? const SizedBox(width: double.infinity)
          : Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 20),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _bmiColor(bmi).withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _bmiColor(bmi).withValues(alpha: 0.30),
          ),
        ),
        child: Row(
          children: [
            Text(
              bmi.toStringAsFixed(1),
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _bmiCategory(bmi),
                    style: GoogleFonts.poppins(
                      color: _bmiColor(bmi),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Estimated BMI from your details',
                    style: GoogleFonts.poppins(
                      color: Colors.white38,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContinueButton() {
    return GestureDetector(
      onTap: _isSaving ? null : _saveAndContinue,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 56,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _isSaving
                ? [_accent.withValues(alpha: 0.6), _accentDeep.withValues(alpha: 0.6)]
                : [_accent, _accentDeep],
          ),
          boxShadow: [
            BoxShadow(
              color: _accent.withValues(alpha: 0.28),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Center(
          child: _isSaving
              ? const SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: Colors.black,
            ),
          )
              : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Continue',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  color: Colors.black,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.black,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- BUILD ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Stack(
          children: [
            // soft orange glow (top right)
            Positioned(
              top: -170,
              right: -180,
              child: Container(
                width: 480,
                height: 480,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _accent.withValues(alpha: 0.22),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // deep warm glow with a faint red tint (bottom left)
            Positioned(
              bottom: -160,
              left: -160,
              child: Container(
                width: 420,
                height: 420,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0x66461808), Colors.transparent],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStepProgress(),
                      const SizedBox(height: 24),
                      Text(
                        'Tell us about yourself',
                        style: GoogleFonts.poppins(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'We’ll use this to calculate your BMI. You can change it later.',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.white54,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildAvatar(),
                      const SizedBox(height: 22),

                      // NAME
                      _field(
                        controller: _nameController,
                        label: 'Name',
                        icon: Icons.person_outline_rounded,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Name is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // WEIGHT
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: _field(
                              controller: _weightController,
                              label: 'Weight',
                              icon: Icons.monitor_weight_outlined,
                              numeric: true,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Required';
                                }
                                final number = double.tryParse(value.trim());
                                if (number == null) {
                                  return 'Numbers only';
                                }
                                if (number <= 0 || number > 500) {
                                  return 'Invalid weight';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: _unitToggle(
                              selected: _weightUnit,
                              options: const ['kg', 'lb'],
                              onSelect: (value) =>
                                  setState(() => _weightUnit = value),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // HEIGHT
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: _field(
                              controller: _heightController,
                              label: 'Height',
                              icon: Icons.height_rounded,
                              numeric: true,
                              action: TextInputAction.done,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Required';
                                }
                                final number = double.tryParse(value.trim());
                                if (number == null) {
                                  return 'Numbers only';
                                }
                                if (number <= 0 || number > 300) {
                                  return 'Invalid height';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: _unitToggle(
                              selected: _heightUnit,
                              options: const ['cm', 'in'],
                              onSelect: (value) =>
                                  setState(() => _heightUnit = value),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      // GENDER
                      Text(
                        'Gender',
                        style: GoogleFonts.poppins(
                          color: Colors.white54,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _genderChip('Male', Icons.male_rounded),
                          const SizedBox(width: 8),
                          _genderChip('Female', Icons.female_rounded),
                          const SizedBox(width: 8),
                          _genderChip('Other', Icons.transgender_rounded),
                        ],
                      ),

                      // LIVE BMI PREVIEW
                      _buildBmiPreview(),

                      const SizedBox(height: 26),
                      _buildContinueButton(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
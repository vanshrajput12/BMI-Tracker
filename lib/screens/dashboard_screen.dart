import 'package:bmi_project/models/user_profile_model.dart';
import 'package:bmi_project/services/dashboard_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/weight_entry_model.dart';
import '../ui_helper/bmi_chart_helper.dart';
import '../ui_helper/weight_history_chart_helper.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DashboardService _service = DashboardService();

  static const Color _bg = Color(0xFF0F0F10);
  static const Color _card = Color(0xFF171718);
  static const Color _cardAlt = Color(0xFF1C1C1E);
  static const Color _border = Color(0xFF2A2A2C);
  static const Color _accent = Color(0xFFFF9800); // orange
  static const Color _accentDeep = Color(0xFFF57C00);

  static const Color _cUnder = Color(0xFF4DA3FF);
  static const Color _cNormal = Color(0xFF4CAF50);
  static const Color _cOver = _accent;
  static const Color _cObese = Color(0xFFF0603A);

  UserProfile? _profile;
  List<WeightEntry> _weightHistory = [];
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      if (mounted) {
        setState(() {
          _isLoading = true;
          _loadError = null;
        });
      }

      final profile = await _service.getUserProfile();

      if (profile == null) {
        if (!mounted) return;
        setState(() {
          _profile = null;
          _weightHistory = [];
          _isLoading = false;
        });
        Navigator.of(context).pushReplacementNamed('/details');
        return;
      }

      final history = await _service.getWeightHistory();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _weightHistory = history;
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      debugPrint('Dashboard load error: $e');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Could not load your data. Please try again.';
      });
    }
  }

  // ---------------- DATA HELPERS ----------------

  double get _bmi {
    if (_profile == null) return 0;
    if (_profile!.heightCm <= 0 || _profile!.weightKg <= 0) return 0;
    final h = _profile!.heightCm / 100;
    return _profile!.weightKg / (h * h);
  }

  String get _bmiCategory {
    if (_bmi == 0) return 'Not available';
    if (_bmi < 18.5) return 'Underweight';
    if (_bmi < 25) return 'Normal weight';
    if (_bmi < 30) return 'Overweight';
    return 'Obese';
  }

  String get _bmiSummary {
    if (_bmi == 0) return 'Add your height and weight to see your BMI.';
    if (_bmi < 18.5) return 'Your weight is below the healthy range for your height.';
    if (_bmi < 25) return 'Your weight is in a healthy range for your height.';
    if (_bmi < 30) return 'Your weight is slightly above the healthy range.';
    return 'Your weight is well above the healthy range.';
  }

  Color get _bmiCategoryColor {
    if (_bmi < 18.5) return _cUnder;
    if (_bmi < 25) return _cNormal;
    if (_bmi < 30) return _cOver;
    return _cObese;
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  double get _healthyMinKg {
    final h = _profile!.heightCm / 100;
    return 18.5 * h * h;
  }

  double get _healthyMaxKg {
    final h = _profile!.heightCm / 100;
    return 24.9 * h * h;
  }

  Future<void> _refresh() => _loadUserData();

  // ---------------- QUICK ACTION CALLBACKS ----------------
  // TODO: connect these to your own screens / routes.

  void _onLogWeight() {}
  void _onInsights() {}
  void _onGoal() {}
  void _onNotifications() {}

  Widget _reveal(int index, Widget child) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 450 + index * 90),
      curve: Curves.easeOutCubic,
      builder: (context, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 18), child: c),
      ),
      child: child,
    );
  }

  // ---------------- BUILD ----------------

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(
          child: CircularProgressIndicator(strokeWidth: 2.5, color: _accent),
        ),
      );
    }

    if (_profile == null) return _buildErrorState();

    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          Positioned(
            top: -130,
            right: -90,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _accent.withValues(alpha: 0.18),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: _refresh,
              color: _accent,
              backgroundColor: _card,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _reveal(0, _buildHeader()),
                    const SizedBox(height: 24),
                    _reveal(1, _buildBmiCard()),
                    const SizedBox(height: 14),
                    _reveal(2, _buildStats()),
                    const SizedBox(height: 12),
                    _reveal(3, _buildHealthyRangeCard()),
                    const SizedBox(height: 14),
                    _reveal(4, _buildQuickActions()),
                    const SizedBox(height: 28),
                    _reveal(5, _buildSectionHeader()),
                    const SizedBox(height: 14),
                    _reveal(6, _buildWeightHistoryCard()),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Scaffold(
      backgroundColor: _bg,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: _card,
                  shape: BoxShape.circle,
                  border: Border.all(color: _border),
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: Colors.white54,
                  size: 32,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                _loadError ?? "Couldn't load your profile.",
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loadUserData,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: Colors.black,
                  elevation: 0,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Retry',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- HEADER ----------------

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting,
                style: GoogleFonts.poppins(
                  color: Colors.white54,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _profile!.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Let’s check your health today',
                style: GoogleFonts.poppins(
                  color: Colors.white38,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        // notification bell
        GestureDetector(
          onTap: _onNotifications,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: Colors.white70,
                  size: 22,
                ),
                Positioned(
                  top: 9,
                  right: 10,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: _accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: _card, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: _showProfileSwitcher,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_accent, _accentDeep],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _accent.withValues(alpha: 0.32),
                      blurRadius: 20,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    _profile!.initials,
                    style: GoogleFonts.poppins(
                      color: Colors.black,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: _cardAlt,
                    shape: BoxShape.circle,
                    border: Border.all(color: _bg, width: 2),
                  ),
                  child: const Icon(
                    Icons.unfold_more_rounded,
                    size: 12,
                    color: Colors.white70,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------- BMI CARD ----------------

  Widget _buildBmiCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _border),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_cardAlt, _card],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.monitor_heart_outlined,
                  color: _accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your BMI',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Body Mass Index',
                    style: GoogleFonts.poppins(
                      color: Colors.white38,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              _buildCategoryPill(),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(height: 185, child: BmiGauge(bmi: _bmi)),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: _bmi),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text(
              v.toStringAsFixed(1),
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 42,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Current BMI',
            style: GoogleFonts.poppins(
              color: Colors.white38,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 18),
          _buildScaleBar(),
          const SizedBox(height: 14),
          Text(
            _bmiSummary,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: Colors.white54,
              fontSize: 11.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: _bmiCategoryColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _bmiCategoryColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: _bmiCategoryColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            _bmiCategory,
            style: GoogleFonts.poppins(
              color: _bmiCategoryColor,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScaleBar() {
    final t = ((_bmi - 15) / 25).clamp(0.0, 1.0);

    Widget seg(Color c, int flex, {bool first = false, bool last = false}) {
      return Expanded(
        flex: flex,
        child: Container(
          height: 8,
          margin: EdgeInsets.only(left: first ? 0 : 2),
          decoration: BoxDecoration(
            color: c.withValues(alpha: 0.85),
            borderRadius: BorderRadius.horizontal(
              left: Radius.circular(first ? 8 : 2),
              right: Radius.circular(last ? 8 : 2),
            ),
          ),
        ),
      );
    }

    Widget label(String text) => Text(
      text,
      style: GoogleFonts.poppins(color: Colors.white38, fontSize: 9.5),
    );

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, c) {
            return SizedBox(
              height: 18,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Row(
                    children: [
                      seg(_cUnder, 35, first: true),
                      seg(_cNormal, 65),
                      seg(_cOver, 50),
                      seg(_cObese, 100, last: true),
                    ],
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: t),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Positioned(
                      left: (c.maxWidth - 14) * v,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: _bg,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            label('Under'),
            label('Normal'),
            label('Over'),
            label('Obese'),
          ],
        ),
      ],
    );
  }

  // ---------------- STATS ----------------

  Widget _buildStats() {
    return Row(
      children: [
        Expanded(
          child: _StatTile(
            icon: Icons.monitor_weight_outlined,
            label: 'Weight',
            value: _profile!.weightKg.toStringAsFixed(1),
            unit: 'kg',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatTile(
            icon: Icons.height_rounded,
            label: 'Height',
            value: _profile!.heightCm.toStringAsFixed(0),
            unit: 'cm',
          ),
        ),
      ],
    );
  }

  // ---------------- HEALTHY RANGE ----------------

  Widget _buildHealthyRangeCard() {
    if (_bmi == 0) return const SizedBox.shrink();

    final w = _profile!.weightKg;
    final lo = _healthyMinKg;
    final hi = _healthyMaxKg;

    String status;
    Color color;
    if (w < lo) {
      status = '${(lo - w).toStringAsFixed(1)} kg below';
      color = _cUnder;
    } else if (w > hi) {
      status = '${(w - hi).toStringAsFixed(1)} kg above';
      color = _cOver;
    } else {
      status = 'In range';
      color = _cNormal;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Healthy range for your height',
                  style: GoogleFonts.poppins(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
                ),
              ),
              Text(
                status,
                style: GoogleFonts.poppins(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${lo.toStringAsFixed(1)} – ${hi.toStringAsFixed(1)} kg',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          _buildRangeBar(w, lo, hi),
        ],
      ),
    );
  }

  Widget _buildRangeBar(double w, double lo, double hi) {
    final min = lo - 10;
    final max = hi + 10;
    final span = max - min;
    double f(double v) => ((v - min) / span).clamp(0.0, 1.0);

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, c) {
            final width = c.maxWidth;
            return SizedBox(
              height: 18,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  Positioned(
                    left: width * f(lo),
                    width: width * (f(hi) - f(lo)),
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: _cNormal.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: f(w)),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Positioned(
                      left: (width - 14) * v,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: _bg,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${min.toStringAsFixed(1)} kg',
              style: GoogleFonts.poppins(color: Colors.white30, fontSize: 10),
            ),
            Text(
              '${max.toStringAsFixed(1)} kg',
              style: GoogleFonts.poppins(color: Colors.white30, fontSize: 10),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------- QUICK ACTIONS ----------------

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _ActionTile(
            icon: Icons.add_rounded,
            label: 'Log weight',
            primary: true,
            onTap: _onLogWeight,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ActionTile(
            icon: Icons.show_chart_rounded,
            label: 'Insights',
            onTap: _onInsights,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ActionTile(
            icon: Icons.flag_outlined,
            label: 'Goal',
            onTap: _onGoal,
          ),
        ),
      ],
    );
  }

  // ---------------- WEIGHT HISTORY ----------------

  Widget _buildSectionHeader() {
    return Row(
      children: [
        Container(
          width: 4,
          height: 22,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_accent, _accentDeep],
            ),
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'Weight History',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${_weightHistory.length} entries',
            style: GoogleFonts.poppins(color: Colors.white54, fontSize: 10.5),
          ),
        ),
      ],
    );
  }

  Widget _buildWeightHistoryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _border),
      ),
      child: _weightHistory.isEmpty
          ? SizedBox(
        height: 180,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.show_chart_rounded,
                  color: _accent,
                  size: 28,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'No weight history yet',
                style: GoogleFonts.poppins(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Add your weight to start tracking',
                style: GoogleFonts.poppins(
                  color: Colors.white30,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      )
          : WeightHistoryChart(entries: _weightHistory),
    );
  }

  // ---------------- PROFILE SHEET ----------------

  void _showProfileSwitcher() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Profile',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Manage your health profile',
                style: GoogleFonts.poppins(color: Colors.white38, fontSize: 11),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _accent.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 23,
                      backgroundColor: _accent,
                      child: Text(
                        _profile!.initials,
                        style: GoogleFonts.poppins(
                          color: Colors.black,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _profile!.name,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Current profile',
                            style: GoogleFonts.poppins(
                              color: Colors.white38,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.check_circle_rounded,
                      color: _cNormal,
                      size: 22,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: const Color(0xFF222222),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      content: Text(
                        'No other profile available.',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.person_add_alt_1_rounded,
                          color: _accent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Text(
                          'Add New Profile',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white38,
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
}

// ======================================================
// STAT TILE
// ======================================================

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String unit;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF171718),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2A2A2C)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFFF9800).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: const Color(0xFFFF9800)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
                ),
                Text.rich(
                  TextSpan(
                    text: value,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                    ),
                    children: [
                      TextSpan(
                        text: ' $unit',
                        style: GoogleFonts.poppins(
                          color: Colors.white38,
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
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

// ======================================================
// QUICK ACTION TILE
// ======================================================

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool primary;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF9800);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: primary ? accent : const Color(0xFF171718),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: primary ? accent : const Color(0xFF2A2A2C),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: primary ? Colors.black : accent),
            const SizedBox(height: 5),
            Text(
              label,
              style: GoogleFonts.poppins(
                color: primary ? Colors.black : Colors.white70,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
import 'dart:async';

import 'package:bmi_project/screens/streak_counter_screen.dart';
import 'package:bmi_project/services/step_tracker_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';

class StepCounterScreen extends StatefulWidget {
  const StepCounterScreen({super.key});

  @override
  State<StepCounterScreen> createState() => _StepCounterScreenState();
}

class _StepCounterScreenState extends State<StepCounterScreen>
    with WidgetsBindingObserver {
  static const Color _backgroundColor = Color(0xFF111111);
  static const Color _cardColor = Color(0xFF151515);
  static const Color _borderColor = Color(0xFF292929);

  StreamSubscription<StepCount>? _sub;
  StepSnapshot _snap = const StepSnapshot.empty();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    super.dispose();
  }

  // Background worker may have updated data while the app was closed/paused.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _init() async {
    await _refresh();

    final status = await Permission.activityRecognition.request();
    if (!status.isGranted) {
      debugPrint('ACTIVITY RECOGNITION PERMISSION DENIED');
      return;
    }

    // Keeps counting even if the user doesn't open the app for days.
    await initBackgroundStepSampling();

    _sub = Pedometer.stepCountStream.listen(
          (event) async {
        await StepTracker.record(event.steps);
        await _refresh();
      },
      onError: (e) => debugPrint('STEP COUNTER ERROR: $e'),
      cancelOnError: false,
    );
  }

  Future<void> _refresh() async {
    final s = await StepTracker.snapshot();
    if (!mounted) return;
    setState(() => _snap = s);
  }

  Future<void> _editGoal() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _GoalSheet(initial: _snap.goal),
    );
    if (picked == null) return;
    await StepTracker.setGoal(picked);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_snap.steps / _snap.goal).clamp(0.0, 1.0).toDouble();

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: true,
        leadingWidth: 84,
        leading: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => StreakScreen(snapshot: _snap),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🔥', style: TextStyle(fontSize: 21)),
                const SizedBox(width: 3),
                Text(
                  '${_snap.streak}',
                  style: GoogleFonts.poppins(
                    color: Colors.orange,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        title: Column(
          children: [
            Text(
              'STEPS COUNTER',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
            const SizedBox(width: 190, child: Divider(color: Colors.white)),
          ],
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 20),
              SizedBox(
                height: 250,
                width: 250,
                child: Lottie.asset(
                  "assets/animations/Indonesia maju.json",
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                "Steps Today",
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatSteps(_snap.steps),
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 15),
                    child: Text(
                      '/ ${formatSteps(_snap.goal)}',
                      style: GoogleFonts.poppins(
                        color: Colors.grey,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // CALORIES CARD
              _card(
                child: Column(
                  children: [
                    Text(
                      "Total Calories Burned",
                      style: GoogleFonts.poppins(
                        color: Colors.white70,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "${(_snap.steps * 0.04).toStringAsFixed(0)} kcal",
                      style: GoogleFonts.poppins(
                        color: Colors.orange,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Estimated calories burned today",
                      style: GoogleFonts.poppins(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // DAILY GOAL CARD (tap to edit)
              GestureDetector(
                onTap: _editGoal,
                child: _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Text(
                                "Daily Goal",
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.edit_rounded,
                                size: 15,
                                color: Colors.white54,
                              ),
                            ],
                          ),
                          Text(
                            '${(progress * 100).toStringAsFixed(0)}%',
                            style: GoogleFonts.poppins(
                              color: Colors.orange,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: progress),
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeInOut,
                        builder: (context, value, _) => _GoalBar(value: value),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "${formatSteps(_snap.steps.clamp(0, _snap.goal).toInt())} / ${formatSteps(_snap.goal)} steps",
                        style: GoogleFonts.poppins(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: _cardColor,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _borderColor),
    ),
    child: child,
  );
}

/// Orange progress bar with just a hint of red at the far end.
class _GoalBar extends StatelessWidget {
  final double value;
  const _GoalBar({required this.value});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 10,
        color: Colors.white12,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: value,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFFF8A1F), Color(0xFFE8590C), Color(0xFFD64A1A)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GoalSheet extends StatefulWidget {
  final int initial;
  const _GoalSheet({required this.initial});

  @override
  State<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<_GoalSheet> {
  static const _presets = [5000, 8000, 10000, 12000, 15000];
  late double _value = widget.initial
      .toDouble()
      .clamp(StepTracker.minGoal.toDouble(), StepTracker.maxGoal.toDouble())
      .toDouble();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Set daily step goal',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            formatSteps(_value.round()),
            style: GoogleFonts.poppins(
              color: Colors.orange,
              fontSize: 40,
              fontWeight: FontWeight.w800,
            ),
          ),
          Slider(
            value: _value,
            min: StepTracker.minGoal.toDouble(),
            max: StepTracker.maxGoal.toDouble(),
            divisions: (StepTracker.maxGoal - StepTracker.minGoal) ~/ 500,
            activeColor: Colors.orange,
            inactiveColor: Colors.white12,
            onChanged: (v) => setState(() => _value = v),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final p in _presets)
                ChoiceChip(
                  label: Text(formatSteps(p)),
                  selected: _value.round() == p,
                  selectedColor: Colors.orange,
                  backgroundColor: const Color(0xFF202020),
                  labelStyle: GoogleFonts.poppins(
                    color: _value.round() == p ? Colors.black : Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide.none,
                  onSelected: (_) => setState(() => _value = p.toDouble()),
                ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.black,
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              onPressed: () => Navigator.pop(context, _value.round()),
              child: Text(
                'Save goal',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
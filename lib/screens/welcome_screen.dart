import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/glass.dart';
import '../core/motion.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import 'shell.dart';
import 'podcasts_widgets.dart';

/// Calm, modern first-run welcome screen for BookTok.
/// Keeps first-launch preferences local until Get started is pressed.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, this.onComplete});

  /// Optional completion hook used by widget tests and automated test harnesses.
  final VoidCallback? onComplete;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final TextEditingController _nameController = TextEditingController();
  int _dailyGoalMinutes = 30;
  final Set<String> _selectedTopics = <String>{};

  static const List<String> _defaultTopics = [
    'Technology',
    'News',
    'History',
    'Comedy',
    'Business',
  ];

  @override
  void initState() {
    super.initState();
    _dailyGoalMinutes = Settings.i.dailyGoalMinutes;
    if (_dailyGoalMinutes < 5 || _dailyGoalMinutes > 240) {
      _dailyGoalMinutes = 30;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _onGetStarted() {
    final name = _nameController.text.trim();
    if (name.isNotEmpty) {
      Settings.i.userName = name;
    }
    Settings.i.dailyGoalMinutes = _dailyGoalMinutes;
    if (_selectedTopics.isNotEmpty) {
      Settings.i.fypTopics = _selectedTopics.toList();
    }
    Settings.i.hasSeenWelcome = true;
    _navigateToHome();
  }

  void _onSkip() {
    Settings.i.hasSeenWelcome = true;
    _navigateToHome();
  }

  void _navigateToHome() {
    if (widget.onComplete != null) {
      widget.onComplete!();
      return;
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: AppMotion.sheetSpring,
        pageBuilder: (context, animation, secondaryAnimation) => const Shell(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)
                  .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _adjustGoal(int delta) {
    final next = (_dailyGoalMinutes + delta).clamp(5, 240);
    if (next != _dailyGoalMinutes) {
      AppMotion.hapticLight();
      setState(() {
        _dailyGoalMinutes = next;
      });
    }
  }

  void _toggleTopic(String topic) {
    AppMotion.hapticLight();
    setState(() {
      if (_selectedTopics.contains(topic)) {
        _selectedTopics.remove(topic);
      } else {
        _selectedTopics.add(topic);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: t.bg,
        body: Stack(
          children: [
            // Ambient blue glow at top
            const Positioned(
              top: -60,
              left: 0,
              right: 0,
              child: Center(
                child: AmbientGlow(size: 260),
              ),
            ),
            SafeArea(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(20, 24, 20, math.max(16, bottomPadding) + bottomInset + 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    Center(child: Container(width: 96, height: 96,
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), boxShadow: [
                        BoxShadow(color: t.accent.withValues(alpha: .25), blurRadius: 28),
                      ]),
                      child: ClipRRect(borderRadius: BorderRadius.circular(22),
                        child: Image.asset('assets/brand/app_icon.png', semanticLabel: 'BookTok app icon')))),
                    const SizedBox(height: 20),
                    // Headline
                    Text(
                      'Welcome to BookTok',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: t.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Tagline
                    Text(
                      'Read, listen and keep your streak.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: t.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 32),
                    // Card 1: Your name
                    _buildGlassCard(
                      context,
                      title: 'Your name',
                      child: TextField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        style: TextStyle(fontSize: 16, color: t.textPrimary),
                        cursorColor: t.accent,
                        decoration: InputDecoration(
                          hintText: 'Optional',
                          hintStyle: TextStyle(color: t.textTertiary, fontSize: 15),
                          filled: true,
                          fillColor: t.surfaceSolid,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Card 2: Daily goal
                    _buildGlassCard(
                      context,
                      title: 'Daily goal',
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Semantics(
                            label: 'Decrease daily goal',
                            button: true,
                            child: _buildStepperButton(
                              icon: LucideIcons.minus,
                              disabled: _dailyGoalMinutes <= 5,
                              onTap: () => _adjustGoal(-5),
                              t: t,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '$_dailyGoalMinutes',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  color: t.accent,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                              Text(
                                ' min',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w400,
                                  color: t.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          Semantics(
                            label: 'Increase daily goal',
                            button: true,
                            child: _buildStepperButton(
                              icon: LucideIcons.plus,
                              disabled: _dailyGoalMinutes >= 240,
                              onTap: () => _adjustGoal(5),
                              t: t,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Card 3: Podcast topics
                    _buildGlassCard(
                      context,
                      title: 'Podcast topics',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 10,
                        children: [
                          ..._defaultTopics.map((topic) => _buildTopicChip(topic, t)),
                          _buildMoreChip(t),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    // Primary Action: Get started
                    PrimaryButton(
                      'Get started',
                      expand: true,
                      onTap: _onGetStarted,
                    ),
                    const SizedBox(height: 8),
                    // Secondary Action: Skip
                    Center(
                      child: TextButton(
                        onPressed: _onSkip,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(88, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        ),
                        child: Text(
                          'Skip',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: t.accentText,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    final t = Tokens.of(context);
    return Container(
      decoration: BoxDecoration(
        color: t.glassCard,
        borderRadius: BorderRadius.circular(Tokens.radiusCard),
        
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: t.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildStepperButton({
    required IconData icon,
    required bool disabled,
    required VoidCallback onTap,
    required Tokens t,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: t.surfaceSolid,
            
          ),
          child: Center(
            child: Icon(
              icon,
              size: 20,
              color: disabled ? t.textTertiary.withValues(alpha: 0.3) : t.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopicChip(String topic, Tokens t) => AppChip(
    label: topic, selected: _selectedTopics.contains(topic), onSelected: (_) => _toggleTopic(topic));

  Widget _buildMoreChip(Tokens t) => TextButton(
    onPressed: () => showSheet(context, builder: (_) => TuneFeedSheet(
      selectedTopics: _selectedTopics.toList(),
      onApply: (topics) => setState(() { _selectedTopics..clear()..addAll(topics); }),
    )),
    child: Text('More...', style: TextStyle(color: t.accentText)),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_calculator/theme/app_theme.dart';
import 'package:mobile_calculator/widgets/neon_button.dart';
import 'package:mobile_calculator/widgets/glass_card.dart';
import 'package:mobile_calculator/services/math_engine.dart';
import 'package:mobile_calculator/screens/math/math_play_screen.dart';

class MathSetupScreen extends StatefulWidget {
  const MathSetupScreen({super.key});

  @override
  State<MathSetupScreen> createState() => _MathSetupScreenState();
}

class _MathSetupScreenState extends State<MathSetupScreen>
    with SingleTickerProviderStateMixin {
  // --- State ---
  PlayerLevel _level = PlayerLevel.kid;
  GameMode _mode = GameMode.blitz;
  final Set<String> _ops = {'add', 'sub'};
  AnswerMode _answerMode = AnswerMode.multiple;
  int _blitzSeconds = 5;
  int _marathonMinutes = 3;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  void _toggleOp(String op) {
    setState(() {
      if (_ops.contains(op)) {
        if (_ops.length > 1) _ops.remove(op);
      } else {
        _ops.add(op);
      }
    });
    HapticFeedback.selectionClick();
  }

  void _startGame() {
    final config = MathConfig(
      level: _level,
      mode: _mode,
      ops: Set<String>.from(_ops),
      answerMode: _answerMode,
      blitzSeconds: _blitzSeconds,
      marathonMinutes: _marathonMinutes,
    );
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            MathPlayScreen(config: config),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.05),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              )),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  Widget _sectionHeader(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14, top: 8),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w800,
          fontSize: 12,
          letterSpacing: 3.0,
          color: AppTheme.cyan,
        ),
      ),
    );
  }

  Widget _buildLevelSection() {
    const levels = [
      {
        'level': PlayerLevel.kid,
        'title': '🧒 Nhi đồng',
        'sub': 'Số 1–9 • Cộng, trừ đơn giản',
      },
      {
        'level': PlayerLevel.student,
        'title': '📚 Học sinh',
        'sub': 'Số 10–150 • Tất cả phép tính',
      },
      {
        'level': PlayerLevel.expert,
        'title': '🧠 Chuyên gia',
        'sub': 'Số 20–999 • Biểu thức phức tạp',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Trình độ'),
        ...levels.map((item) {
          final lvl = item['level'] as PlayerLevel;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ChoiceButton(
              title: item['title'] as String,
              subtitle: item['sub'] as String,
              isSelected: _level == lvl,
              activeColor: AppTheme.acid,
              onTap: () => setState(() => _level = lvl),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildModeSection() {
    const modes = [
      {
        'mode': GameMode.blitz,
        'title': '⚡ Blitz',
        'sub': '5 giây / câu • Nhanh tay nhanh trí',
      },
      {
        'mode': GameMode.marathon,
        'title': '🏃 Marathon',
        'sub': '2–5 phút • Bền bỉ chính xác',
      },
      {
        'mode': GameMode.endless,
        'title': '♾️ Vô tận',
        'sub': 'Không giới hạn • Luyện tập thoải mái',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Chế độ chơi'),
        ...modes.map((item) {
          final m = item['mode'] as GameMode;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ChoiceButton(
              title: item['title'] as String,
              subtitle: item['sub'] as String,
              isSelected: _mode == m,
              activeColor: AppTheme.pink,
              onTap: () => setState(() => _mode = m),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildOpsSection() {
    const ops = [
      {'key': 'add', 'label': '➕ Cộng'},
      {'key': 'sub', 'label': '➖ Trừ'},
      {'key': 'mul', 'label': '✖️ Nhân'},
      {'key': 'div', 'label': '➗ Chia'},
      {'key': 'square', 'label': '² Bình phương'},
      {'key': 'matrix', 'label': '🔢 Ma trận'},
      {'key': 'mixcalc', 'label': '🧮 Biểu thức mix'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Phép tính'),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 3.2,
          ),
          itemCount: ops.length,
          itemBuilder: (context, index) {
            final op = ops[index];
            return OpToggle(
              label: op['label']!,
              isSelected: _ops.contains(op['key']),
              onTap: () => _toggleOp(op['key']!),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSettingsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Cài đặt'),
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Answer Mode dropdown
              DropdownButtonFormField<AnswerMode>(
                value: _answerMode,
                decoration: AppTheme.dropdownDecoration(label: 'Kiểu trả lời'),
                dropdownColor: AppTheme.panel,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Colors.white,
                ),
                items: const [
                  DropdownMenuItem(
                    value: AnswerMode.multiple,
                    child: Text('🔘 Trắc nghiệm'),
                  ),
                  DropdownMenuItem(
                    value: AnswerMode.input,
                    child: Text('⌨️ Nhập đáp án'),
                  ),
                  DropdownMenuItem(
                    value: AnswerMode.truefalse,
                    child: Text('✅ Đúng / Sai'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _answerMode = val);
                    HapticFeedback.selectionClick();
                  }
                },
              ),
              const SizedBox(height: 16),

              // Blitz seconds (only visible in blitz mode)
              if (_mode == GameMode.blitz) ...[
                _buildSlider(
                  label: 'Thời gian / câu',
                  value: _blitzSeconds.toDouble(),
                  min: 3,
                  max: 15,
                  suffix: 's',
                  onChanged: (val) =>
                      setState(() => _blitzSeconds = val.round()),
                ),
              ],

              // Marathon duration (only visible in marathon mode)
              if (_mode == GameMode.marathon) ...[
                _buildSlider(
                  label: 'Thời gian thi đấu',
                  value: _marathonMinutes.toDouble(),
                  min: 1,
                  max: 10,
                  suffix: ' phút',
                  onChanged: (val) =>
                      setState(() => _marathonMinutes = val.round()),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required String suffix,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: Colors.white.withValues(alpha: 0.65),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: AppTheme.cyan.withValues(alpha: 0.12),
                border: Border.all(
                  color: AppTheme.cyan.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                '${value.round()}$suffix',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  color: AppTheme.cyan,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: AppTheme.cyan,
            inactiveTrackColor: Colors.white.withValues(alpha: 0.08),
            thumbColor: Colors.white,
            overlayColor: AppTheme.cyan.withValues(alpha: 0.18),
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: (max - min).round(),
            onChanged: (v) {
              HapticFeedback.selectionClick();
              onChanged(v);
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.void_,
      body: Container(
        decoration: AppTheme.backgroundDecoration(),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              children: [
                // App bar row
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.of(context).pop();
                        },
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: AppTheme.glassDecoration(
                            borderRadius: 16,
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text(
                          'TOÁN NHANH',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                            letterSpacing: 2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: AppTheme.cyan.withValues(alpha: 0.10),
                          border: Border.all(
                            color: AppTheme.cyan.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          '${_ops.length} phép',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: AppTheme.cyan,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Scrollable content
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        _buildLevelSection(),
                        const SizedBox(height: 24),
                        _buildModeSection(),
                        const SizedBox(height: 24),
                        _buildOpsSection(),
                        const SizedBox(height: 24),
                        _buildSettingsSection(),
                        const SizedBox(height: 32),

                        // Start button
                        NeonButton(
                          text: 'BẮT ĐẦU',
                          icon: Icons.play_arrow_rounded,
                          color: AppTheme.acid,
                          fontSize: 18,
                          onPressed: _startGame,
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

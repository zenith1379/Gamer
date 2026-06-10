import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_calculator/theme/app_theme.dart';
import 'package:mobile_calculator/widgets/glass_card.dart';
import 'package:mobile_calculator/widgets/neon_button.dart';
import 'package:mobile_calculator/widgets/stat_card.dart';
import 'package:mobile_calculator/services/audio_service.dart';

// ─── Data models ────────────────────────────────────────────────

class _TimeLimitOption {
  final String label;
  final int seconds; // 0 = infinite
  const _TimeLimitOption(this.label, this.seconds);
}

class _SpeedOption {
  final String label;
  final int ms;
  const _SpeedOption(this.label, this.ms);
}

enum _SpawnMode { random, edgeAlternate }

// ─── Main screen ────────────────────────────────────────────────

class TargetGameScreen extends StatefulWidget {
  const TargetGameScreen({super.key});

  @override
  State<TargetGameScreen> createState() => _TargetGameScreenState();
}

class _TargetGameScreenState extends State<TargetGameScreen>
    with TickerProviderStateMixin {
  // ── Setup state ──
  int _targetCount = 100;

  static const List<_TimeLimitOption> _timeLimits = [
    _TimeLimitOption('Vô tận', 0),
    _TimeLimitOption('30 giây', 30),
    _TimeLimitOption('45 giây', 45),
    _TimeLimitOption('60 giây', 60),
    _TimeLimitOption('90 giây', 90),
    _TimeLimitOption('180 giây', 180),
  ];
  _TimeLimitOption _selectedTime = _timeLimits[5]; // 180s default

  static const List<_SpeedOption> _speeds = [
    _SpeedOption('Chậm', 2200),
    _SpeedOption('Vừa', 1500),
    _SpeedOption('Nhanh', 950),
    _SpeedOption('Siêu tốc', 650),
  ];
  _SpeedOption _selectedSpeed = _speeds[1]; // Vừa default

  _SpawnMode _spawnMode = _SpawnMode.random;

  // ── Game state ──
  bool _isPlaying = false;
  int _score = 0;
  int _hits = 0;
  int _remainingMs = 0; // milliseconds remaining
  bool _isInfiniteTime = false;

  // ── Dot state ──
  double _dotX = 100;
  double _dotY = 200;
  double _dotSize = 32;
  Color _dotColor = AppTheme.cyan;
  bool _dotVisible = false;
  bool _lastEdgeLeft = false; // for edge-alternate mode

  // ── Timers ──
  Timer? _gameTimer;
  Timer? _dotExpireTimer;

  // ── Animation controllers ──
  late AnimationController _dotScaleController;
  late Animation<double> _dotScaleAnim;
  late AnimationController _dotFadeController;
  late Animation<double> _dotFadeAnim;

  // ── Constants ──
  static const List<Color> _neonPalette = [
    Color(0xFF00F5FF),
    Color(0xFF00D4FF),
    Color(0xFF14FFEC),
    Color(0xFFB6FF00),
    Color(0xFF36FF7A),
    Color(0xFFFF2BD6),
    Color(0xFF7CF9FF),
  ];

  final _rng = Random();
  final _audio = AudioService();

  @override
  void initState() {
    super.initState();
    _dotScaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _dotScaleAnim = CurvedAnimation(
      parent: _dotScaleController,
      curve: Curves.elasticOut,
    );

    _dotFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
      value: 1.0,
    );
    _dotFadeAnim = _dotFadeController;
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _dotExpireTimer?.cancel();
    _dotScaleController.dispose();
    _dotFadeController.dispose();
    super.dispose();
  }

  // ─── Game logic ───────────────────────────────────────────────

  void _startGame() {
    HapticFeedback.mediumImpact();
    setState(() {
      _isPlaying = true;
      _score = 0;
      _hits = 0;
      _isInfiniteTime = _selectedTime.seconds == 0;
      _remainingMs = _selectedTime.seconds * 1000;
      _lastEdgeLeft = false;
    });

    // Start countdown timer (100ms intervals)
    if (!_isInfiniteTime) {
      _gameTimer = Timer.periodic(const Duration(milliseconds: 100), (t) {
        setState(() {
          _remainingMs -= 100;
        });
        if (_remainingMs <= 0) {
          _endGame();
        }
      });
    }

    // Spawn first dot after a brief delay
    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted && _isPlaying) _spawnDot();
    });
  }

  void _spawnDot() {
    if (!mounted || !_isPlaying) return;

    final screenSize = MediaQuery.of(context).size;
    final topPad = MediaQuery.of(context).padding.top + 56; // HUD height
    final botPad = MediaQuery.of(context).padding.bottom + 16;

    final newSize = 16.0 + _rng.nextDouble() * 32.0; // 16-48
    double newX;
    double newY;

    final safeWidth = screenSize.width - newSize - 16;
    final safeHeight = screenSize.height - topPad - botPad - newSize;

    if (_spawnMode == _SpawnMode.edgeAlternate) {
      // Alternate between left 25% and right 25%
      final quarterW = safeWidth * 0.25;
      if (_lastEdgeLeft) {
        newX = safeWidth - quarterW + _rng.nextDouble() * quarterW + 8;
      } else {
        newX = _rng.nextDouble() * quarterW + 8;
      }
      _lastEdgeLeft = !_lastEdgeLeft;
      newY = topPad + _rng.nextDouble() * safeHeight;
    } else {
      newX = 8 + _rng.nextDouble() * safeWidth;
      newY = topPad + _rng.nextDouble() * safeHeight;
    }

    final newColor = _neonPalette[_rng.nextInt(_neonPalette.length)];

    setState(() {
      _dotX = newX;
      _dotY = newY;
      _dotSize = newSize;
      _dotColor = newColor;
      _dotVisible = true;
    });

    // Play scale-in animation
    _dotScaleController.reset();
    _dotScaleController.forward();
    _dotFadeController.value = 1.0;

    // Set expiration timer
    _dotExpireTimer?.cancel();
    _dotExpireTimer = Timer(
      Duration(milliseconds: _selectedSpeed.ms),
      _onDotExpired,
    );
  }

  void _onDotTapped() {
    if (!_isPlaying || !_dotVisible) return;

    _dotExpireTimer?.cancel();
    HapticFeedback.lightImpact();
    _audio.playGood();

    // Calculate score
    final sizeBonus = (900 / _dotSize).round();
    final timeLeftBonus =
        _isInfiniteTime ? 10 : ((_remainingMs / 1000) * 0.5).round();
    final earned = 65 + sizeBonus + timeLeftBonus;

    _hits++;
    _score += earned;

    // Play hit animation (scale-up + fade-out), then spawn next
    _dotScaleController.duration = const Duration(milliseconds: 120);
    _dotScaleController.forward(from: 0.8);
    _dotFadeController.animateTo(0.0, duration: const Duration(milliseconds: 120)).then((_) {
      _dotScaleController.duration = const Duration(milliseconds: 180);
      if (_hits >= _targetCount) {
        _endGame();
      } else {
        _spawnDot();
      }
    });

    setState(() {});
  }

  void _onDotExpired() {
    if (!_isPlaying) return;
    _audio.playBad();

    setState(() {
      _score = max(0, _score - 15);
      _dotVisible = false;
    });

    // Brief pause then respawn (same target, not counted as hit)
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted && _isPlaying) _spawnDot();
    });
  }

  void _endGame() {
    _gameTimer?.cancel();
    _dotExpireTimer?.cancel();

    setState(() {
      _isPlaying = false;
      _dotVisible = false;
    });

    // Show result dialog
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _showResultDialog();
    });
  }

  void _showResultDialog() {
    HapticFeedback.heavyImpact();
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 350),
      transitionBuilder: (ctx, a1, a2, child) {
        return Transform.scale(
          scale: Curves.elasticOut.transform(a1.value),
          child: Opacity(opacity: a1.value, child: child),
        );
      },
      pageBuilder: (ctx, _, __) {
        final accuracy =
            _targetCount > 0 ? (_hits / _targetCount * 100).toStringAsFixed(1) : '0';
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 340,
              padding: const EdgeInsets.all(28),
              decoration: AppTheme.glassDecoration(
                borderColor: AppTheme.cyan.withValues(alpha: 0.4),
                borderRadius: 28,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '🏆',
                    style: TextStyle(fontSize: 48),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'KẾT QUẢ',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                      color: Colors.white,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Score
                  Text(
                    '$_score',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w900,
                      fontSize: 52,
                      color: AppTheme.cyan,
                      letterSpacing: -1,
                    ),
                  ),
                  Text(
                    'ĐIỂM',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      letterSpacing: 3,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Stats row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _resultStat('Đã bấm', '$_hits', AppTheme.acid),
                      _resultStat('Tổng', '$_targetCount', AppTheme.amber),
                      _resultStat('Chính xác', '$accuracy%', AppTheme.pink),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Expanded(
                        child: NeonButton(
                          text: 'CHƠI LẠI',
                          color: AppTheme.acid,
                          icon: Icons.replay_rounded,
                          fontSize: 14,
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _startGame();
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: NeonButton(
                          text: 'THOÁT',
                          color: AppTheme.pink,
                          icon: Icons.close_rounded,
                          fontSize: 14,
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            setState(() {
                              _isPlaying = false;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _resultStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w900,
            fontSize: 22,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }

  // ─── Formatting helpers ───────────────────────────────────────

  String _formatTime(int ms) {
    if (_isInfiniteTime) return '∞';
    final totalSec = (ms / 1000).ceil();
    final m = totalSec ~/ 60;
    final s = totalSec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  // ─── Build ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.void_,
      body: _isPlaying ? _buildGameArena() : _buildSetup(),
    );
  }

  // ─── SETUP SCREEN ─────────────────────────────────────────────

  Widget _buildSetup() {
    return Container(
      decoration: AppTheme.backgroundDecoration(),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back button
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.of(context).pop();
                },
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: AppTheme.glassDecoration(borderRadius: 14),
                  child: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Colors.white, size: 20),
                ),
              ),
              const SizedBox(height: 20),

              // Main card
              GlassCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Text(
                      'MOUSE REFLEX GRID',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                        letterSpacing: 2.5,
                        color: AppTheme.cyan,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'BẤM Ô PHẢN XẠ',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w900,
                        fontSize: 28,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Bấm vào các ô màu xuất hiện ngẫu nhiên trên màn hình thật nhanh!',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.55),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // ── Target count slider ──
                    _sectionLabel('SỐ MỤC TIÊU'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: SliderTheme(
                            data: SliderThemeData(
                              activeTrackColor: AppTheme.cyan,
                              inactiveTrackColor:
                                  AppTheme.cyan.withValues(alpha: 0.15),
                              thumbColor: Colors.white,
                              overlayColor:
                                  AppTheme.cyan.withValues(alpha: 0.15),
                              trackHeight: 4,
                              thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 8),
                            ),
                            child: Slider(
                              value: _targetCount.toDouble(),
                              min: 5,
                              max: 200,
                              divisions: 39,
                              onChanged: (v) {
                                HapticFeedback.selectionClick();
                                setState(
                                    () => _targetCount = v.round());
                              },
                            ),
                          ),
                        ),
                        Container(
                          width: 56,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: AppTheme.cyan.withValues(alpha: 0.12),
                            border: Border.all(
                                color:
                                    AppTheme.cyan.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            '$_targetCount',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: AppTheme.cyan,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ── Time limit dropdown ──
                    _sectionLabel('GIỚI HẠN THỜI GIAN'),
                    const SizedBox(height: 8),
                    _buildDropdown<_TimeLimitOption>(
                      value: _selectedTime,
                      items: _timeLimits,
                      labelOf: (e) => e.label,
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedTime = v);
                      },
                    ),
                    const SizedBox(height: 24),

                    // ── Speed dropdown ──
                    _sectionLabel('TỐC ĐỘ XUẤT HIỆN'),
                    const SizedBox(height: 8),
                    _buildDropdown<_SpeedOption>(
                      value: _selectedSpeed,
                      items: _speeds,
                      labelOf: (e) => '${e.label} (${e.ms}ms)',
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedSpeed = v);
                      },
                    ),
                    const SizedBox(height: 24),

                    // ── Spawn mode dropdown ──
                    _sectionLabel('CHẾ ĐỘ XUẤT HIỆN'),
                    const SizedBox(height: 8),
                    _buildDropdown<_SpawnMode>(
                      value: _spawnMode,
                      items: _SpawnMode.values,
                      labelOf: (e) => e == _SpawnMode.random
                          ? 'Ngẫu nhiên khắp màn hình'
                          : 'Luân phiên hai rìa',
                      onChanged: (v) {
                        if (v != null) setState(() => _spawnMode = v);
                      },
                    ),
                    const SizedBox(height: 28),

                    // ── Stats row ──
                    Row(
                      children: [
                        Expanded(
                          child: MiniStatCard(
                            label: 'Điểm',
                            value: '$_score',
                            color: AppTheme.cyan,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: MiniStatCard(
                            label: 'Đã bấm',
                            value: '$_hits',
                            color: AppTheme.acid,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: MiniStatCard(
                            label: 'Còn',
                            value: '${_targetCount - _hits}',
                            color: AppTheme.amber,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // ── Start button ──
                    NeonButton(
                      text: 'BẮT ĐẦU GAME',
                      color: AppTheme.cyan,
                      icon: Icons.play_arrow_rounded,
                      onPressed: _startGame,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Inter',
        fontWeight: FontWeight.w800,
        fontSize: 11,
        letterSpacing: 2.5,
        color: Colors.white.withValues(alpha: 0.45),
      ),
    );
  }

  Widget _buildDropdown<T>({
    required T value,
    required List<T> items,
    required String Function(T) labelOf,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: Colors.white.withValues(alpha: 0.15)),
        color: Colors.black.withValues(alpha: 0.5),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          dropdownColor: const Color(0xFF0C0C14),
          borderRadius: BorderRadius.circular(16),
          icon: Icon(Icons.keyboard_arrow_down_rounded,
              color: Colors.white.withValues(alpha: 0.5)),
          style: const TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: Colors.white,
          ),
          items: items
              .map((e) => DropdownMenuItem<T>(
                    value: e,
                    child: Text(labelOf(e)),
                  ))
              .toList(),
          onChanged: (v) {
            HapticFeedback.selectionClick();
            onChanged(v);
          },
        ),
      ),
    );
  }

  // ─── GAME ARENA ───────────────────────────────────────────────

  Widget _buildGameArena() {
    final topPadding = MediaQuery.of(context).padding.top;

    return Stack(
      children: [
        // Black background
        Container(color: Colors.black),

        // ── Target dot ──
        if (_dotVisible)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 80),
            curve: Curves.easeOut,
            left: _dotX,
            top: _dotY,
            child: GestureDetector(
              onTap: _onDotTapped,
              behavior: HitTestBehavior.opaque,
              child: FadeTransition(
                opacity: _dotFadeAnim,
                child: ScaleTransition(
                  scale: _dotScaleAnim,
                  child: Container(
                    width: _dotSize,
                    height: _dotSize,
                    decoration: BoxDecoration(
                      color: _dotColor,
                      borderRadius: BorderRadius.circular(_dotSize * 0.3),
                      boxShadow: [
                        BoxShadow(
                          color: _dotColor.withValues(alpha: 0.7),
                          blurRadius: 20,
                          spreadRadius: 4,
                        ),
                        BoxShadow(
                          color: _dotColor.withValues(alpha: 0.35),
                          blurRadius: 40,
                          spreadRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

        // ── HUD overlay ──
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: EdgeInsets.only(
              top: topPadding + 8,
              left: 16,
              right: 16,
              bottom: 10,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.8),
                  Colors.black.withValues(alpha: 0.4),
                  Colors.transparent,
                ],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Back / quit button
                GestureDetector(
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    _endGame();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.white.withValues(alpha: 0.08),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.15)),
                    ),
                    child: const Icon(Icons.close_rounded,
                        color: Colors.white70, size: 20),
                  ),
                ),

                // Score
                Column(
                  children: [
                    Text(
                      '$_score',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w900,
                        fontSize: 24,
                        color: AppTheme.cyan,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      'ĐIỂM',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w800,
                        fontSize: 9,
                        letterSpacing: 2,
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ),

                // Hits / Total
                _hudChip(
                  Icons.touch_app_rounded,
                  '$_hits / $_targetCount',
                  AppTheme.acid,
                ),

                // Timer
                _hudChip(
                  Icons.timer_outlined,
                  _formatTime(_remainingMs),
                  _remainingMs <= 10000 && !_isInfiniteTime
                      ? AppTheme.pink
                      : AppTheme.amber,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _hudChip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w900,
              fontSize: 13,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

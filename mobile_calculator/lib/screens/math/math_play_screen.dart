import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_calculator/theme/app_theme.dart';
import 'package:mobile_calculator/widgets/glass_card.dart';
import 'package:mobile_calculator/widgets/neon_button.dart';
import 'package:mobile_calculator/widgets/stat_card.dart';
import 'package:mobile_calculator/services/math_engine.dart';
import 'package:mobile_calculator/services/audio_service.dart';

class MathPlayScreen extends StatefulWidget {
  final MathConfig config;

  const MathPlayScreen({super.key, required this.config});

  @override
  State<MathPlayScreen> createState() => _MathPlayScreenState();
}

class _MathPlayScreenState extends State<MathPlayScreen>
    with TickerProviderStateMixin {
  // --- Engine & Audio ---
  final MathEngine _engine = MathEngine();
  final AudioService _audio = AudioService();

  // --- Game state ---
  late MathQuestion _currentQuestion;
  int _score = 0;
  int _combo = 0;
  int _maxCombo = 0;
  int _correct = 0;
  int _wrong = 0;
  bool _isPaused = false;
  bool _gameOver = false;

  // --- Timer state ---
  Timer? _gameTimer;
  double _timeLeft = 0; // seconds remaining (blitz per-question, marathon total)
  double _timeMax = 0;
  double _elapsedSeconds = 0; // for endless mode count-up

  // --- Input state ---
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocus = FocusNode();
  List<TextEditingController>? _matrixControllers;
  List<FocusNode>? _matrixFocusNodes;

  // --- Feedback animation ---
  late AnimationController _feedbackController;
  late Animation<double> _feedbackAnimation;
  Color _feedbackColor = Colors.transparent;
  bool _showFeedback = false;

  // --- Question transition ---
  late AnimationController _questionAnimController;

  // --- Shake animation ---
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  // --- Tips ---
  bool _tipsExpanded = false;

  // --- Progress bar animation ---
  late AnimationController _progressController;

  @override
  void initState() {
    super.initState();

    _feedbackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _feedbackAnimation = CurvedAnimation(
      parent: _feedbackController,
      curve: Curves.easeOut,
    );
    _feedbackController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => _showFeedback = false);
        _feedbackController.reset();
      }
    });

    _questionAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );

    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );

    _initGame();
  }

  void _initGame() {
    _score = 0;
    _combo = 0;
    _maxCombo = 0;
    _correct = 0;
    _wrong = 0;
    _gameOver = false;
    _isPaused = false;
    _elapsedSeconds = 0;
    _tipsExpanded = false;

    switch (widget.config.mode) {
      case GameMode.blitz:
        _timeMax = widget.config.blitzSeconds.toDouble();
        _timeLeft = _timeMax;
        break;
      case GameMode.marathon:
        _timeMax = widget.config.marathonMinutes * 60.0;
        _timeLeft = _timeMax;
        break;
      case GameMode.endless:
        _timeMax = 0;
        _timeLeft = 0;
        break;
    }

    _nextQuestion();
    _startTimer();
  }

  void _startTimer() {
    _gameTimer?.cancel();
    const tick = Duration(milliseconds: 50);
    _gameTimer = Timer.periodic(tick, (timer) {
      if (_isPaused || _gameOver) return;

      setState(() {
        switch (widget.config.mode) {
          case GameMode.blitz:
            _timeLeft -= 0.05;
            if (_timeLeft <= 0) {
              _timeLeft = 0;
              _handleTimeout();
            }
            break;
          case GameMode.marathon:
            _timeLeft -= 0.05;
            if (_timeLeft <= 0) {
              _timeLeft = 0;
              _endGame();
            }
            break;
          case GameMode.endless:
            _elapsedSeconds += 0.05;
            break;
        }
      });
    });
  }

  void _handleTimeout() {
    // Blitz timeout = wrong answer
    _audio.playBad();
    setState(() {
      _wrong++;
      _combo = 0;
    });
    _triggerFeedback(false);
    Future.delayed(const Duration(milliseconds: 400), () {
      if (!_gameOver && mounted) _nextQuestion();
    });
  }

  void _nextQuestion() {
    if (_gameOver) return;
    _currentQuestion = _engine.generateQuestion(widget.config);
    _inputController.clear();
    _disposeMatrixControllers();

    if (_currentQuestion.isMatrix &&
        widget.config.answerMode == AnswerMode.input) {
      final count = _currentQuestion.answerRows * _currentQuestion.answerCols;
      _matrixControllers =
          List.generate(count, (_) => TextEditingController());
      _matrixFocusNodes = List.generate(count, (_) => FocusNode());
    }

    if (widget.config.mode == GameMode.blitz) {
      _timeLeft = widget.config.blitzSeconds.toDouble();
      _timeMax = _timeLeft;
    }

    _questionAnimController.forward(from: 0);
    if (mounted) setState(() {});
  }

  void _disposeMatrixControllers() {
    if (_matrixControllers != null) {
      for (final c in _matrixControllers!) {
        c.dispose();
      }
      _matrixControllers = null;
    }
    if (_matrixFocusNodes != null) {
      for (final f in _matrixFocusNodes!) {
        f.dispose();
      }
      _matrixFocusNodes = null;
    }
  }

  void _submitAnswer(dynamic userAnswer) {
    if (_gameOver || _isPaused) return;

    bool isRight = false;

    if (widget.config.answerMode == AnswerMode.truefalse) {
      // userAnswer is bool
      isRight = (userAnswer as bool) == _currentQuestion.truth;
    } else {
      isRight = _engine.isCorrect(userAnswer, _currentQuestion);
    }

    if (isRight) {
      _audio.playGood();
      setState(() {
        _combo++;
        if (_combo > _maxCombo) _maxCombo = _combo;
        _correct++;
        _score += _engine.calculateScore(
          _combo,
          widget.config.mode,
          widget.config.mode == GameMode.blitz ? _timeLeft : null,
        );
      });
      _triggerFeedback(true);
    } else {
      _audio.playBad();
      setState(() {
        _wrong++;
        _combo = 0;
      });
      _triggerFeedback(false);
    }

    Future.delayed(const Duration(milliseconds: 400), () {
      if (!_gameOver && mounted) _nextQuestion();
    });
  }

  void _submitInputAnswer() {
    if (_currentQuestion.isMatrix && _matrixControllers != null) {
      final values = <int>[];
      for (final c in _matrixControllers!) {
        final parsed = int.tryParse(c.text.trim());
        if (parsed == null) return; // don't submit if any cell is empty/invalid
        values.add(parsed);
      }
      _submitAnswer(values);
    } else {
      final text = _inputController.text.trim();
      if (text.isEmpty) return;
      final parsed = int.tryParse(text) ?? double.tryParse(text);
      if (parsed == null) return;
      _submitAnswer(parsed);
    }
  }

  void _triggerFeedback(bool isCorrect) {
    setState(() {
      _feedbackColor = isCorrect ? AppTheme.acid : AppTheme.pink;
      _showFeedback = true;
    });
    _feedbackController.forward(from: 0);
    if (!isCorrect) {
      _shakeController.forward(from: 0);
    }
  }

  void _togglePause() {
    HapticFeedback.mediumImpact();
    setState(() => _isPaused = !_isPaused);
  }

  void _endGame() {
    _gameTimer?.cancel();
    setState(() => _gameOver = true);
    HapticFeedback.heavyImpact();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _showResultDialog();
    });
  }

  void _quitGame() {
    HapticFeedback.mediumImpact();
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Thoát trận?',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        content: Text(
          'Tiến trình hiện tại sẽ mất.',
          style: TextStyle(
            fontFamily: 'Inter',
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Tiếp tục',
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
                color: AppTheme.cyan,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _endGame();
            },
            child: const Text(
              'Thoát',
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
                color: AppTheme.pink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showResultDialog() {
    final total = _correct + _wrong;
    final accuracy = total > 0 ? (_correct / total * 100).toStringAsFixed(1) : '0';

    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.88),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassCard(
          borderColor: AppTheme.cyan.withValues(alpha: 0.4),
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '🏆',
                style: TextStyle(fontSize: 48),
              ),
              const SizedBox(height: 8),
              const Text(
                'KẾT QUẢ',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                  letterSpacing: 3,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),

              // Score
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.cyan.withValues(alpha: 0.15),
                      AppTheme.pink.withValues(alpha: 0.1),
                    ],
                  ),
                  border: Border.all(
                    color: AppTheme.cyan.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  '$_score điểm',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w900,
                    fontSize: 32,
                    color: AppTheme.cyan,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Stats grid
              Row(
                children: [
                  Expanded(
                    child: _resultStatItem('Đúng', '$_correct', AppTheme.acid),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _resultStatItem('Sai', '$_wrong', AppTheme.pink),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _resultStatItem(
                        'Max Combo', '$_maxCombo', AppTheme.amber),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child:
                        _resultStatItem('Chính xác', '$accuracy%', AppTheme.cyan),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Buttons
              NeonButton(
                text: 'CHƠI LẠI',
                icon: Icons.refresh_rounded,
                color: AppTheme.acid,
                onPressed: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _initGame();
                  });
                },
              ),
              const SizedBox(height: 10),
              NeonButton(
                text: 'VỀ CẤU HÌNH',
                icon: Icons.settings_rounded,
                color: AppTheme.cyan,
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resultStatItem(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: color.withValues(alpha: 0.08),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w900,
              fontSize: 20,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // --- Timer display ---
  String _formatTime(double seconds) {
    final mins = (seconds / 60).floor();
    final secs = (seconds % 60).floor();
    final tenths = ((seconds % 1) * 10).floor();
    if (mins > 0) {
      return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    return '${secs.toString().padLeft(2, '0')}.${tenths}';
  }

  double get _timerProgress {
    if (widget.config.mode == GameMode.endless) return 1.0;
    if (_timeMax <= 0) return 0;
    return (_timeLeft / _timeMax).clamp(0.0, 1.0);
  }

  Color get _timerColor {
    if (widget.config.mode == GameMode.endless) return AppTheme.cyan;
    if (_timerProgress > 0.5) return AppTheme.acid;
    if (_timerProgress > 0.25) return AppTheme.amber;
    return AppTheme.pink;
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _feedbackController.dispose();
    _questionAnimController.dispose();
    _shakeController.dispose();
    _progressController.dispose();
    _inputController.dispose();
    _inputFocus.dispose();
    _disposeMatrixControllers();
    super.dispose();
  }

  // ===================== BUILD =====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.void_,
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: AppTheme.backgroundDecoration(),
        child: SafeArea(
          child: _isPaused ? _buildPauseOverlay() : _buildGameUI(),
        ),
      ),
    );
  }

  Widget _buildPauseOverlay() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.pause_circle_filled_rounded,
              size: 80, color: AppTheme.cyan),
          const SizedBox(height: 20),
          const Text(
            'TẠM DỪNG',
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w900,
              fontSize: 28,
              letterSpacing: 4,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 40),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 60),
            child: NeonButton(
              text: 'TIẾP TỤC',
              icon: Icons.play_arrow_rounded,
              color: AppTheme.acid,
              onPressed: _togglePause,
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 60),
            child: NeonButton(
              text: 'THOÁT',
              icon: Icons.exit_to_app_rounded,
              color: AppTheme.pink,
              onPressed: () {
                _isPaused = false;
                _endGame();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameUI() {
    return Column(
      children: [
        // Top bar with pause/quit
        _buildTopBar(),

        // Stats row
        _buildStatsRow(),
        const SizedBox(height: 8),

        // Timer bar
        _buildTimerBar(),
        const SizedBox(height: 4),

        // Main content (question + answer area)
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                const SizedBox(height: 12),
                _buildQuestionArea(),
                const SizedBox(height: 16),
                _buildAnswerArea(),
                const SizedBox(height: 12),
                _buildTipsSection(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: _togglePause,
            child: Container(
              width: 44,
              height: 44,
              decoration:
                  AppTheme.glassDecoration(borderRadius: 14),
              child: const Icon(Icons.pause_rounded,
                  color: Colors.white, size: 20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _gameModeLabel(),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: Colors.white,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  _levelLabel(),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.45),
                  ),
                ),
              ],
            ),
          ),
          // Timer display
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: _timerColor.withValues(alpha: 0.12),
              border:
                  Border.all(color: _timerColor.withValues(alpha: 0.35)),
            ),
            child: Text(
              widget.config.mode == GameMode.endless
                  ? _formatTime(_elapsedSeconds)
                  : _formatTime(_timeLeft),
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w900,
                fontSize: 16,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: _timerColor,
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _quitGame,
            child: Container(
              width: 44,
              height: 44,
              decoration:
                  AppTheme.glassDecoration(borderRadius: 14),
              child: const Icon(Icons.close_rounded,
                  color: AppTheme.pink, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  String _gameModeLabel() {
    switch (widget.config.mode) {
      case GameMode.blitz:
        return '⚡ BLITZ';
      case GameMode.marathon:
        return '🏃 MARATHON';
      case GameMode.endless:
        return '♾️ VÔ TẬN';
    }
  }

  String _levelLabel() {
    switch (widget.config.level) {
      case PlayerLevel.kid:
        return 'Nhi đồng';
      case PlayerLevel.student:
        return 'Học sinh';
      case PlayerLevel.expert:
        return 'Chuyên gia';
    }
  }

  Widget _buildStatsRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: MiniStatCard(
              label: 'ĐIỂM',
              value: '$_score',
              color: AppTheme.cyan,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: MiniStatCard(
              label: 'COMBO',
              value: '${_combo}x',
              color: AppTheme.amber,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: MiniStatCard(
              label: 'ĐÚNG',
              value: '$_correct',
              color: AppTheme.acid,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: MiniStatCard(
              label: 'SAI',
              value: '$_wrong',
              color: AppTheme.pink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerBar() {
    if (widget.config.mode == GameMode.endless) {
      return const SizedBox(height: 4);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 5,
          child: Stack(
            children: [
              // Background
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              // Progress
              FractionallySizedBox(
                widthFactor: _timerProgress,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: LinearGradient(
                      colors: [
                        _timerColor,
                        _timerColor.withValues(alpha: 0.6),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _timerColor.withValues(alpha: 0.5),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionArea() {
    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
        final shakeOffset =
            sin(_shakeAnimation.value * pi * 4) * 8 * (1 - _shakeAnimation.value);
        return Transform.translate(
          offset: Offset(shakeOffset, 0),
          child: child,
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: _showFeedback
                ? _feedbackColor.withValues(alpha: 0.6)
                : AppTheme.line,
            width: _showFeedback ? 2 : 1,
          ),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _showFeedback
                  ? _feedbackColor.withValues(alpha: 0.08)
                  : const Color(0xFF0C0C12).withValues(alpha: 0.86),
              const Color(0xFF05050B).withValues(alpha: 0.76),
            ],
          ),
          boxShadow: _showFeedback
              ? [
                  BoxShadow(
                    color: _feedbackColor.withValues(alpha: 0.25),
                    blurRadius: 30,
                    spreadRadius: -2,
                  ),
                ]
              : null,
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.9, end: 1.0).animate(animation),
                child: child,
              ),
            );
          },
          child: _buildQuestionContent(),
        ),
      ),
    );
  }

  Widget _buildQuestionContent() {
    if (_currentQuestion.isMatrix && _currentQuestion.html != null) {
      return _buildMatrixDisplay();
    }

    // Standard question display
    Widget questionWidget = Column(
      key: ValueKey<String>(_currentQuestion.label + _correct.toString() + _wrong.toString()),
      children: [
        // Op badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: AppTheme.cyan.withValues(alpha: 0.12),
          ),
          child: Text(
            _opLabel(_currentQuestion.op),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
              fontSize: 11,
              color: AppTheme.cyan,
              letterSpacing: 1,
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Question text
        Text(
          _currentQuestion.label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w900,
            fontSize: _currentQuestion.label.length > 20 ? 28 : 36,
            color: Colors.white,
            letterSpacing: 1,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '= ?',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
            fontSize: 22,
            color: Colors.white.withValues(alpha: 0.35),
          ),
        ),
        // Proposal label for true/false
        if (widget.config.answerMode == AnswerMode.truefalse &&
            _currentQuestion.proposalLabel != null) ...[
          const SizedBox(height: 14),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: AppTheme.amber.withValues(alpha: 0.12),
              border:
                  Border.all(color: AppTheme.amber.withValues(alpha: 0.3)),
            ),
            child: Text(
              'Đề xuất: ${_currentQuestion.proposalLabel}',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: AppTheme.amber,
              ),
            ),
          ),
        ],
      ],
    );

    return questionWidget;
  }

  Widget _buildMatrixDisplay() {
    // Parse the html field to display matrices
    final html = _currentQuestion.html!;
    // Format: [row1; row2] × [row1; row2]
    final parts = html.split(' × ');
    if (parts.length != 2) {
      return Text(
        _currentQuestion.label,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w900,
          fontSize: 20,
          color: Colors.white,
        ),
      );
    }

    return Column(
      key: ValueKey<String>('matrix_${_correct}_$_wrong'),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: AppTheme.pink.withValues(alpha: 0.12),
          ),
          child: const Text(
            'MA TRẬN',
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
              fontSize: 11,
              color: AppTheme.pink,
              letterSpacing: 1,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildMatrixWidget(parts[0]),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                '×',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w900,
                  fontSize: 24,
                  color: AppTheme.pink,
                ),
              ),
            ),
            _buildMatrixWidget(parts[1]),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '= ?',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: Colors.white.withValues(alpha: 0.35),
          ),
        ),
      ],
    );
  }

  Widget _buildMatrixWidget(String matrixStr) {
    // Parse "[1 2; 3 4]" format
    final cleaned = matrixStr.replaceAll('[', '').replaceAll(']', '').trim();
    final rows = cleaned.split('; ');
    final grid = rows.map((row) => row.trim().split(' ')).toList();

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
        ),
        color: Colors.white.withValues(alpha: 0.03),
      ),
      child: Column(
        children: grid.map((row) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: row.map((cell) {
              return Container(
                width: 36,
                height: 32,
                alignment: Alignment.center,
                child: Text(
                  cell,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: Colors.white,
                  ),
                ),
              );
            }).toList(),
          );
        }).toList(),
      ),
    );
  }

  String _opLabel(String op) {
    switch (op) {
      case 'add':
        return 'CỘNG';
      case 'sub':
        return 'TRỪ';
      case 'mul':
        return 'NHÂN';
      case 'div':
        return 'CHIA';
      case 'square':
        return 'BÌNH PHƯƠNG';
      case 'matrix':
        return 'MA TRẬN';
      case 'mixcalc':
        return 'BIỂU THỨC';
      default:
        return op.toUpperCase();
    }
  }

  // --- Answer area ---

  Widget _buildAnswerArea() {
    switch (widget.config.answerMode) {
      case AnswerMode.multiple:
        return _buildMultipleChoice();
      case AnswerMode.input:
        return _buildInputAnswer();
      case AnswerMode.truefalse:
        return _buildTrueFalse();
    }
  }

  Widget _buildMultipleChoice() {
    final options = _currentQuestion.distractors;
    if (options == null || options.isEmpty) {
      return const SizedBox.shrink();
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.2,
      ),
      itemCount: options.length,
      itemBuilder: (context, index) {
        final option = options[index];
        String displayText;
        if (option is List) {
          // Matrix answer display
          displayText = option.join(', ');
        } else {
          displayText = option.toString();
        }

        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            _submitAnswer(option);
          },
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppTheme.cyan.withValues(alpha: 0.3),
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.cyan.withValues(alpha: 0.08),
                  AppTheme.pink.withValues(alpha: 0.04),
                ],
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              displayText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w900,
                fontSize: displayText.length > 6 ? 18 : 24,
                color: Colors.white,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildInputAnswer() {
    if (_currentQuestion.isMatrix && _matrixControllers != null) {
      return _buildMatrixInput();
    }

    return Column(
      children: [
        TextField(
          controller: _inputController,
          focusNode: _inputFocus,
          keyboardType: const TextInputType.numberWithOptions(
            signed: true,
            decimal: true,
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w900,
            fontSize: 28,
            color: Colors.white,
          ),
          decoration: AppTheme.inputDecoration(hintText: 'Nhập đáp án...'),
          onSubmitted: (_) => _submitInputAnswer(),
        ),
        const SizedBox(height: 14),
        NeonButton(
          text: 'XÁC NHẬN',
          icon: Icons.check_rounded,
          color: AppTheme.acid,
          onPressed: _submitInputAnswer,
        ),
      ],
    );
  }

  Widget _buildMatrixInput() {
    final rows = _currentQuestion.answerRows;
    final cols = _currentQuestion.answerCols;

    return Column(
      children: [
        Text(
          'Nhập ma trận kết quả ${rows}×$cols',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: Colors.white.withValues(alpha: 0.5),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppTheme.cyan.withValues(alpha: 0.2),
            ),
            color: Colors.black.withValues(alpha: 0.3),
          ),
          child: Column(
            children: List.generate(rows, (r) {
              return Padding(
                padding: EdgeInsets.only(bottom: r < rows - 1 ? 8 : 0),
                child: Row(
                  children: List.generate(cols, (c) {
                    final idx = r * cols + c;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: c > 0 ? 8 : 0),
                        child: TextField(
                          controller: _matrixControllers![idx],
                          focusNode: _matrixFocusNodes![idx],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            color: Colors.white,
                          ),
                          decoration: InputDecoration(
                            hintText: '?',
                            hintStyle: TextStyle(
                              color: Colors.white.withValues(alpha: 0.15),
                              fontWeight: FontWeight.w700,
                            ),
                            filled: true,
                            fillColor: Colors.black.withValues(alpha: 0.5),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: AppTheme.cyan.withValues(alpha: 0.2),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: AppTheme.cyan.withValues(alpha: 0.2),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppTheme.acid,
                                width: 1.5,
                              ),
                            ),
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onSubmitted: (_) {
                            // Move to next field or submit
                            if (idx < _matrixFocusNodes!.length - 1) {
                              _matrixFocusNodes![idx + 1].requestFocus();
                            } else {
                              _submitInputAnswer();
                            }
                          },
                        ),
                      ),
                    );
                  }),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 14),
        NeonButton(
          text: 'XÁC NHẬN',
          icon: Icons.check_rounded,
          color: AppTheme.acid,
          onPressed: _submitInputAnswer,
        ),
      ],
    );
  }

  Widget _buildTrueFalse() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              _submitAnswer(true);
            },
            child: Container(
              height: 72,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: AppTheme.acid.withValues(alpha: 0.45)),
                gradient: LinearGradient(
                  colors: [
                    AppTheme.acid.withValues(alpha: 0.12),
                    AppTheme.acid.withValues(alpha: 0.04),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.acid.withValues(alpha: 0.15),
                    blurRadius: 16,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Text(
                '✅ ĐÚNG',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              _submitAnswer(false);
            },
            child: Container(
              height: 72,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: AppTheme.pink.withValues(alpha: 0.45)),
                gradient: LinearGradient(
                  colors: [
                    AppTheme.pink.withValues(alpha: 0.12),
                    AppTheme.pink.withValues(alpha: 0.04),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.pink.withValues(alpha: 0.15),
                    blurRadius: 16,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Text(
                '❌ SAI',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --- Tips Section ---
  Widget _buildTipsSection() {
    final tip = MathEngine.formulaTips[_currentQuestion.op];
    if (tip == null) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _tipsExpanded = !_tipsExpanded);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _tipsExpanded
                ? AppTheme.amber.withValues(alpha: 0.4)
                : Colors.white.withValues(alpha: 0.08),
          ),
          color: _tipsExpanded
              ? AppTheme.amber.withValues(alpha: 0.06)
              : Colors.white.withValues(alpha: 0.02),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _tipsExpanded
                      ? Icons.lightbulb_rounded
                      : Icons.lightbulb_outline_rounded,
                  size: 18,
                  color: _tipsExpanded
                      ? AppTheme.amber
                      : Colors.white.withValues(alpha: 0.35),
                ),
                const SizedBox(width: 8),
                Text(
                  'Mẹo tính nhanh',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: _tipsExpanded
                        ? AppTheme.amber
                        : Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                const Spacer(),
                Icon(
                  _tipsExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ],
            ),
            if (_tipsExpanded) ...[
              const SizedBox(height: 12),
              Text(
                tip,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.65),
                  height: 1.6,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A convenience widget identical to AnimatedBuilder in Flutter 3.x+
/// Wraps an animation with a builder.
class AnimatedBuilder extends StatelessWidget {
  final Animation<double> animation;
  final Widget Function(BuildContext, Widget?) builder;
  final Widget? child;

  const AnimatedBuilder({
    super.key,
    required this.animation,
    required this.builder,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder_(
      animation: animation,
      builder: builder,
      child: child,
    );
  }
}

class AnimatedBuilder_ extends AnimatedWidget {
  final Widget Function(BuildContext, Widget?) builder;
  final Widget? child;

  const AnimatedBuilder_({
    super.key,
    required super.listenable,
    required this.builder,
    this.child,
  });

  Animation<double> get animation => listenable as Animation<double>;

  @override
  Widget build(BuildContext context) {
    return builder(context, child);
  }
}

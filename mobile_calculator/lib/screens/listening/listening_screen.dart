import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'package:mobile_calculator/theme/app_theme.dart';
import 'package:mobile_calculator/widgets/glass_card.dart';
import 'package:mobile_calculator/widgets/neon_button.dart';
import 'package:mobile_calculator/services/audio_service.dart';

// ---------------------------------------------------------------------------
// Data model for a generated cloze exercise
// ---------------------------------------------------------------------------
class _ClozeData {
  final String displayText; // text with _____(n) placeholders
  final List<String> blankedWords; // the correct answers in order
  _ClozeData({required this.displayText, required this.blankedWords});
}

// ---------------------------------------------------------------------------
// Difficulty enum
// ---------------------------------------------------------------------------
enum _Difficulty { easy, medium, hard }

// ---------------------------------------------------------------------------
// Main screen
// ---------------------------------------------------------------------------
class ListeningScreen extends StatefulWidget {
  const ListeningScreen({super.key});

  @override
  State<ListeningScreen> createState() => _ListeningScreenState();
}

class _ListeningScreenState extends State<ListeningScreen> {
  // ---- Audio player (just_audio) ----
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isAudioLoaded = false;
  String? _audioFileName;
  Duration _audioDuration = Duration.zero;
  Duration _audioPosition = Duration.zero;
  bool _isPlaying = false;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration?>? _durationSub;

  // ---- TTS ----
  final FlutterTts _tts = FlutterTts();

  // ---- STT ----
  final SpeechToText _stt = SpeechToText();
  bool _isListening = false;
  bool _sttAvailable = false;

  // ---- Transcript ----
  final TextEditingController _transcriptCtrl = TextEditingController();

  // ---- Cloze ----
  _ClozeData? _clozeData;
  _Difficulty _difficulty = _Difficulty.medium;

  // ---- Answer / scoring ----
  final TextEditingController _answerCtrl = TextEditingController();
  String? _feedbackText;
  Color _feedbackColor = AppTheme.cyan;

  // ---- Vietnamese diacritics regex (for TTS language detection) ----
  final RegExp _vnRegex = RegExp(
    r'[àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ]',
    caseSensitive: false,
  );

  @override
  void initState() {
    super.initState();
    _initStt();
    _setupAudioListeners();
  }

  void _setupAudioListeners() {
    _positionSub = _audioPlayer.positionStream.listen((pos) {
      if (mounted) setState(() => _audioPosition = pos);
    });
    _durationSub = _audioPlayer.durationStream.listen((dur) {
      if (dur != null && mounted) setState(() => _audioDuration = dur);
    });
    _stateSub = _audioPlayer.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() {
        _isPlaying = state.playing;
        if (state.processingState == ProcessingState.completed) {
          _isPlaying = false;
          _audioPlayer.seek(Duration.zero);
          _audioPlayer.pause();
        }
      });
    });
  }

  Future<void> _initStt() async {
    _sttAvailable = await _stt.initialize(
      onStatus: (status) {
        if (mounted) {
          setState(() {
            _isListening = status == 'listening';
          });
        }
      },
      onError: (error) {
        if (mounted) setState(() => _isListening = false);
      },
    );
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _stateSub?.cancel();
    _durationSub?.cancel();
    _audioPlayer.dispose();
    _tts.stop();
    _stt.stop();
    _transcriptCtrl.dispose();
    _answerCtrl.dispose();
    super.dispose();
  }

  // ========================== AUDIO ==========================

  Future<void> _pickAudioFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: false,
    );
    if (result != null && result.files.single.path != null) {
      final path = result.files.single.path!;
      try {
        await _audioPlayer.setFilePath(path);
        setState(() {
          _isAudioLoaded = true;
          _audioFileName = result.files.single.name;
        });
        HapticFeedback.mediumImpact();
      } catch (e) {
        _showSnack('Không thể mở file audio');
      }
    }
  }

  void _togglePlayPause() {
    if (!_isAudioLoaded) return;
    HapticFeedback.lightImpact();
    if (_isPlaying) {
      _audioPlayer.pause();
    } else {
      _audioPlayer.play();
    }
  }

  // ========================== TTS ==========================

  Future<void> _speakTranscript() async {
    final text = _transcriptCtrl.text.trim();
    if (text.isEmpty) {
      _showSnack('Chưa có transcript để đọc');
      return;
    }
    HapticFeedback.lightImpact();
    final isVn = _vnRegex.hasMatch(text);
    await _tts.setLanguage(isVn ? 'vi-VN' : 'en-US');
    await _tts.setPitch(1.0);
    await _tts.setSpeechRate(0.45);
    await _tts.speak(text);
  }

  // ========================== Transcript from file ==========================

  Future<void> _toggleStt() async {
    HapticFeedback.lightImpact();
    _showSnack('Hãy tạo file .srt bằng Subtitle Edit/Whisper rồi nhập transcript từ file.');
  }

  // ========================== CLOZE GENERATION ==========================

  void _generateCloze() {
    final text = _transcriptCtrl.text.trim();
    if (text.isEmpty) {
      _showSnack('Hãy nhập hoặc dán transcript trước');
      return;
    }
    HapticFeedback.mediumImpact();

    // Extract unique words ≥ 3 characters (letters only)
    final wordRegex = RegExp(r"[a-zA-ZÀ-ỹ']+");
    final allMatches = wordRegex.allMatches(text);
    final seen = <String>{};
    final uniqueWords = <String>[];
    for (final m in allMatches) {
      final w = m.group(0)!;
      if (w.length >= 3 && seen.add(w.toLowerCase())) {
        uniqueWords.add(w);
      }
    }

    if (uniqueWords.length < 4) {
      _showSnack('Transcript quá ngắn để tạo bài điền từ');
      return;
    }

    // Sort by difficulty strategy
    switch (_difficulty) {
      case _Difficulty.easy:
        uniqueWords.sort((a, b) => a.length.compareTo(b.length));
        break;
      case _Difficulty.hard:
        uniqueWords.sort((a, b) => b.length.compareTo(a.length));
        break;
      case _Difficulty.medium:
        uniqueWords.sort(
          (a, b) =>
              (a.length - 7).abs().compareTo((b.length - 7).abs()),
        );
        break;
    }

    // Pick 4-8 words
    final count = min(max(4, uniqueWords.length ~/ 4), 8);
    final picked = uniqueWords.sublist(0, min(count, uniqueWords.length));

    // Build display text by replacing first occurrence of each picked word
    String display = text;
    final blankedWords = <String>[];
    int idx = 1;
    for (final word in picked) {
      // Use regex to match the exact word (whole-word boundary)
      final pattern = RegExp(
        r'(?<![a-zA-ZÀ-ỹ])' + RegExp.escape(word) + r"(?![a-zA-ZÀ-ỹ'])",
      );
      final match = pattern.firstMatch(display);
      if (match != null) {
        blankedWords.add(word);
        display =
            display.substring(0, match.start) +
            '_____($idx)' +
            display.substring(match.end);
        idx++;
      }
    }

    if (blankedWords.isEmpty) {
      _showSnack('Không thể tạo bài điền từ');
      return;
    }

    setState(() {
      _clozeData = _ClozeData(
        displayText: display,
        blankedWords: blankedWords,
      );
      _answerCtrl.clear();
      _feedbackText = null;
    });

    AudioService().playGood();
  }

  // ========================== CHECK ANSWERS ==========================

  void _checkAnswers() {
    if (_clozeData == null) return;
    HapticFeedback.mediumImpact();

    final userInput = _answerCtrl.text.trim();
    if (userInput.isEmpty) {
      _showSnack('Hãy nhập đáp án');
      return;
    }

    final userAnswers =
        userInput.split(RegExp(r'[,，]')).map((s) => s.trim()).toList();
    final correct = _clozeData!.blankedWords;
    int score = 0;
    for (int i = 0; i < correct.length; i++) {
      if (i < userAnswers.length &&
          userAnswers[i].toLowerCase() == correct[i].toLowerCase()) {
        score++;
      }
    }

    final total = correct.length;
    final ratio = score / total;

    Color color;
    if (ratio >= 1.0) {
      color = AppTheme.acid;
      AudioService().playGood();
    } else if (ratio >= 0.5) {
      color = AppTheme.amber;
      AudioService().playTap();
    } else {
      color = AppTheme.pink;
      AudioService().playBad();
    }

    setState(() {
      _feedbackText =
          'Đúng $score/$total. Đáp án: ${correct.join(', ')}';
      _feedbackColor = color;
    });
  }

  // ========================== HELPERS ==========================

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: AppTheme.panel,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ========================== BUILD ==========================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.void_,
      body: Container(
        decoration: AppTheme.backgroundDecoration(),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 24),
                _buildAudioSection(),
                const SizedBox(height: 16),
                _buildSpeechSection(),
                const SizedBox(height: 16),
                _buildTranscriptSection(),
                if (_clozeData != null) ...[
                  const SizedBox(height: 16),
                  _buildClozeSection(),
                  const SizedBox(height: 16),
                  _buildAnswerSection(),
                ],
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // -------------------- Section 1: Header --------------------

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'IELTS LISTENING LAB',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w800,
            fontSize: 11,
            letterSpacing: 2.5,
            color: AppTheme.pink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Luyện nghe điền từ',
          style: const TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w900,
            fontSize: 28,
            color: Colors.white,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }

  // -------------------- Section 2: Audio Controls --------------------

  Widget _buildAudioSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row
          Row(
            children: [
              Icon(Icons.headphones_rounded, color: AppTheme.cyan, size: 20),
              const SizedBox(width: 8),
              Text(
                'Audio Player',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // File picker button
          GestureDetector(
            onTap: _pickAudioFile,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.cyan.withValues(alpha: 0.3),
                ),
                color: Colors.black.withValues(alpha: 0.4),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.folder_open_rounded,
                    color: AppTheme.cyan,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _audioFileName ?? 'Chọn file audio...',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color:
                            _audioFileName != null
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.35),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.upload_file_rounded,
                    color: AppTheme.cyan.withValues(alpha: 0.5),
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Play / pause + time
          Row(
            children: [
              // Play/pause button
              GestureDetector(
                onTap: _togglePlayPause,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.cyan.withValues(alpha: 0.25),
                        AppTheme.pink.withValues(alpha: 0.15),
                      ],
                    ),
                    border: Border.all(
                      color: AppTheme.cyan.withValues(alpha: 0.5),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.cyan.withValues(alpha: 0.2),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                  child: Icon(
                    _isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Seek slider + time
              Expanded(
                child: Column(
                  children: [
                    SliderTheme(
                      data: SliderThemeData(
                        activeTrackColor: AppTheme.cyan,
                        inactiveTrackColor:
                            Colors.white.withValues(alpha: 0.12),
                        thumbColor: AppTheme.cyan,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 14,
                        ),
                        trackHeight: 3,
                      ),
                      child: Slider(
                        value: _audioDuration.inMilliseconds > 0
                            ? _audioPosition.inMilliseconds
                                .clamp(0, _audioDuration.inMilliseconds)
                                .toDouble()
                            : 0,
                        max: _audioDuration.inMilliseconds > 0
                            ? _audioDuration.inMilliseconds.toDouble()
                            : 1,
                        onChanged: (val) {
                          _audioPlayer.seek(
                            Duration(milliseconds: val.toInt()),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(_audioPosition),
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.5),
                            ),
                          ),
                          Text(
                            _formatDuration(_audioDuration),
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.5),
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
          const SizedBox(height: 16),

          // Difficulty dropdown
          _buildDifficultyDropdown(),
        ],
      ),
    );
  }

  Widget _buildDifficultyDropdown() {
    return DropdownButtonFormField<_Difficulty>(
      value: _difficulty,
      decoration: AppTheme.dropdownDecoration(label: 'Độ khó từ vựng'),
      dropdownColor: AppTheme.panel,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontWeight: FontWeight.w700,
        fontSize: 14,
        color: Colors.white,
      ),
      icon: Icon(
        Icons.expand_more_rounded,
        color: AppTheme.cyan.withValues(alpha: 0.7),
      ),
      items: const [
        DropdownMenuItem(value: _Difficulty.easy, child: Text('Dễ')),
        DropdownMenuItem(
          value: _Difficulty.medium,
          child: Text('Trung bình'),
        ),
        DropdownMenuItem(value: _Difficulty.hard, child: Text('Khó')),
      ],
      onChanged: (val) {
        if (val != null) {
          HapticFeedback.selectionClick();
          setState(() => _difficulty = val);
        }
      },
    );
  }

  // -------------------- Section 3: Speech Controls --------------------

  Widget _buildSpeechSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.record_voice_over_rounded, color: AppTheme.pink, size: 20),
              const SizedBox(width: 8),
              Text(
                'Công cụ giọng nói',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              // TTS button
              Expanded(
                child: _buildSmallButton(
                  icon: Icons.volume_up_rounded,
                  label: 'TTS đọc transcript',
                  color: AppTheme.cyan,
                  onTap: _speakTranscript,
                ),
              ),
              const SizedBox(width: 12),
              // Transcript file workflow button
              Expanded(
                child: _buildSmallButton(
                  icon: Icons.subtitles_rounded,
                  label: 'Transcript từ file',
                  color: AppTheme.pink,
                  onTap: _toggleStt,
                ),
              ),
            ],
          ),
          // Listening indicator
          if (_isListening) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: AppTheme.acid.withValues(alpha: 0.08),
                border: Border.all(
                  color: AppTheme.acid.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.acid,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Đang nhận diện giọng nói...',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: AppTheme.acid,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSmallButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withValues(alpha: isActive ? 0.7 : 0.35),
          ),
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: isActive ? 0.18 : 0.08),
              Colors.transparent,
            ],
          ),
          boxShadow:
              isActive
                  ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.25),
                      blurRadius: 16,
                    ),
                  ]
                  : null,
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
                fontSize: 11,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------- Section 4: Transcript --------------------

  Widget _buildTranscriptSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.description_rounded, color: AppTheme.amber, size: 20),
              const SizedBox(width: 8),
              Text(
                'Transcript',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _transcriptCtrl,
            maxLines: 8,
            minLines: 5,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
              fontSize: 14,
              color: Colors.white,
              height: 1.7,
            ),
            decoration: AppTheme.inputDecoration(
              hintText: 'Dán transcript vào đây hoặc dùng STT...',
            ).copyWith(
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
          const SizedBox(height: 16),
          NeonButton(
            text: 'TẠO BÀI ĐIỀN TỪ',
            icon: Icons.auto_fix_high_rounded,
            color: AppTheme.pink,
            onPressed: _generateCloze,
          ),
        ],
      ),
    );
  }

  // -------------------- Section 5: Cloze Exercise --------------------

  Widget _buildClozeSection() {
    if (_clozeData == null) return const SizedBox.shrink();

    return GlassCard(
      borderColor: AppTheme.cyan.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.quiz_rounded, color: AppTheme.cyan, size: 20),
              const SizedBox(width: 8),
              Text(
                'Bài điền từ',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: AppTheme.cyan.withValues(alpha: 0.15),
                  border: Border.all(
                    color: AppTheme.cyan.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  '${_clozeData!.blankedWords.length} từ',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    color: AppTheme.cyan,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildClozeRichText(),
        ],
      ),
    );
  }

  Widget _buildClozeRichText() {
    final text = _clozeData!.displayText;
    // Split text around _____(n) patterns
    final regex = RegExp(r'_____\((\d+)\)');
    final spans = <InlineSpan>[];
    int lastEnd = 0;

    for (final match in regex.allMatches(text)) {
      // Text before the gap
      if (match.start > lastEnd) {
        spans.add(
          TextSpan(
            text: text.substring(lastEnd, match.start),
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.85),
              height: 1.8,
            ),
          ),
        );
      }
      // The gap itself
      final gapNum = match.group(1)!;
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: AppTheme.cyan.withValues(alpha: 0.12),
              border: Border.all(
                color: AppTheme.cyan.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              '___($gapNum)',
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: AppTheme.cyan,
                letterSpacing: 1,
              ),
            ),
          ),
        ),
      );
      lastEnd = match.end;
    }

    // Remaining text after last gap
    if (lastEnd < text.length) {
      spans.add(
        TextSpan(
          text: text.substring(lastEnd),
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w500,
            fontSize: 14,
            color: Colors.white.withValues(alpha: 0.85),
            height: 1.8,
          ),
        ),
      );
    }

    return RichText(text: TextSpan(children: spans));
  }

  // -------------------- Section 6: Answer Input --------------------

  Widget _buildAnswerSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.edit_note_rounded, color: AppTheme.acid, size: 20),
              const SizedBox(width: 8),
              Text(
                'Trả lời',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _answerCtrl,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Colors.white,
            ),
            decoration: AppTheme.inputDecoration(
              hintText: 'Nhập các từ bị ẩn, cách nhau bằng dấu phẩy',
            ),
          ),
          const SizedBox(height: 16),
          NeonButton(
            text: 'KIỂM TRA',
            icon: Icons.check_circle_outline_rounded,
            color: AppTheme.acid,
            onPressed: _checkAnswers,
          ),
          if (_feedbackText != null) ...[
            const SizedBox(height: 16),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: _feedbackColor.withValues(alpha: 0.1),
                border: Border.all(
                  color: _feedbackColor.withValues(alpha: 0.4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: _feedbackColor.withValues(alpha: 0.15),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Text(
                _feedbackText!,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: _feedbackColor,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

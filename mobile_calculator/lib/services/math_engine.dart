import 'dart:math';

// === MODELS ===

class MathQuestion {
  final String op;
  final String label;
  final String? html;
  final dynamic answer; // int, double, or List<int> for matrix
  final bool isMatrix;
  final int answerRows;
  final int answerCols;
  final bool? truth; // for true/false mode
  final String? proposalLabel;
  final List<dynamic>? distractors; // for multiple choice

  MathQuestion({
    required this.op,
    required this.label,
    this.html,
    required this.answer,
    this.isMatrix = false,
    this.answerRows = 1,
    this.answerCols = 1,
    this.truth,
    this.proposalLabel,
    this.distractors,
  });
}

enum PlayerLevel { kid, student, expert }
enum GameMode { blitz, marathon, endless }
enum AnswerMode { multiple, input, truefalse }

class MathConfig {
  PlayerLevel level;
  GameMode mode;
  Set<String> ops;
  AnswerMode answerMode;
  int blitzSeconds;
  int marathonMinutes;
  int? customMin;
  int? customMax;
  int operandCount; // 0 = mix (3 or 4)
  String matrixShape;
  int matrixMax;

  MathConfig({
    this.level = PlayerLevel.kid,
    this.mode = GameMode.blitz,
    Set<String>? ops,
    this.answerMode = AnswerMode.multiple,
    this.blitzSeconds = 5,
    this.marathonMinutes = 3,
    this.customMin,
    this.customMax,
    this.operandCount = 0,
    this.matrixShape = '2x2',
    this.matrixMax = 9,
  }) : ops = ops ?? {'add', 'sub'};
}

// === MATH ENGINE ===

class MathEngine {
  final Random _rng = Random();

  int _rand(int min, int max) {
    if (min >= max) return min;
    return min + _rng.nextInt(max - min + 1);
  }

  T _pick<T>(List<T> list) => list[_rng.nextInt(list.length)];

  double _round1(double v) => (v * 10).roundToDouble() / 10;

  // Number range based on level
  Map<String, int> _numberRange(MathConfig config) {
    if (config.customMin != null && config.customMax != null &&
        config.customMax! >= config.customMin!) {
      return {'min': config.customMin!, 'max': config.customMax!};
    }
    switch (config.level) {
      case PlayerLevel.kid:
        return {'min': 1, 'max': 9};
      case PlayerLevel.student:
        return {'min': 10, 'max': 150};
      case PlayerLevel.expert:
        return {'min': 20, 'max': 999};
    }
  }

  int _getOperandCount(MathConfig config) {
    if (config.operandCount == 0) return _pick([3, 4]);
    return config.operandCount;
  }

  int _randomOperand(int min, int max, bool allowDecimal) {
    return _rand(min, max);
  }

  int _mixedNumberCap(PlayerLevel level) {
    switch (level) {
      case PlayerLevel.kid: return 9;
      case PlayerLevel.student: return 24;
      case PlayerLevel.expert: return 48;
    }
  }

  // Matrix operations
  Map<String, int> _matrixShapeParse(String shape) {
    switch (shape) {
      case '2x3x3x2': return {'aRows': 2, 'aCols': 3, 'bRows': 3, 'bCols': 2};
      case '3x2x2x3': return {'aRows': 3, 'aCols': 2, 'bRows': 2, 'bCols': 3};
      case '3x3':     return {'aRows': 3, 'aCols': 3, 'bRows': 3, 'bCols': 3};
      default:        return {'aRows': 2, 'aCols': 2, 'bRows': 2, 'bCols': 2};
    }
  }

  List<int> _makeMatrix(int rows, int cols, int cap) {
    return List.generate(rows * cols, (_) => _rand(1, cap));
  }

  List<int> _multiplyMatrices(List<int> a, List<int> b, Map<String, int> shape) {
    final aRows = shape['aRows']!;
    final aCols = shape['aCols']!;
    final bCols = shape['bCols']!;
    final result = <int>[];
    for (int r = 0; r < aRows; r++) {
      for (int c = 0; c < bCols; c++) {
        int sum = 0;
        for (int k = 0; k < aCols; k++) {
          sum += a[r * aCols + k] * b[k * bCols + c];
        }
        result.add(sum);
      }
    }
    return result;
  }

  // Mixed expression builder
  MathQuestion _buildMixedExpression(int count, PlayerLevel level) {
    final cap = _mixedNumberCap(level);
    int n() => _rand(2, cap);
    int small() => _rand(2, min(12, cap));

    if (count == 3) {
      final pattern = _rand(0, 4);
      switch (pattern) {
        case 0:
          final a = n(), b = n(), c = small();
          return MathQuestion(op: 'mixcalc', label: '($a + $b) × $c', answer: (a + b) * c);
        case 1:
          final a = small(), b = n(), c = n();
          return MathQuestion(op: 'mixcalc', label: '$a × ($b + $c)', answer: a * (b + c));
        case 2:
          final b = small(), c = small(), answer = _rand(2, cap);
          final a = answer * c - b;
          return MathQuestion(op: 'mixcalc', label: '($a + $b) ÷ $c', answer: answer);
        case 3:
          final a = n(), b = small(), c = small();
          return MathQuestion(op: 'mixcalc', label: '$a + $b × $c', answer: a + b * c);
        default:
          final a = _rand(3, min(18, cap)), b = _rand(1, min(9, cap)), c = small();
          return MathQuestion(op: 'mixcalc', label: '($a - $b)² + $c', answer: (a - b) * (a - b) + c);
      }
    } else {
      final pattern = _rand(0, 4);
      switch (pattern) {
        case 0:
          final a = n(), b = n(), c = n(), d = small();
          return MathQuestion(op: 'mixcalc', label: '($a + $b) × ($c - $d)', answer: (a + b) * (c - d));
        case 1:
          final a = small(), b = n(), d = small(), quotient = _rand(2, cap);
          final c = quotient * d;
          return MathQuestion(op: 'mixcalc', label: '$a × $b + $c ÷ $d', answer: a * b + quotient);
        case 2:
          final a = n(), b = n(), c = small(), d = small();
          return MathQuestion(op: 'mixcalc', label: '($a + $b - $c) × $d', answer: (a + b - c) * d);
        case 3:
          final a = small(), b = n(), c = small(), d = n();
          return MathQuestion(op: 'mixcalc', label: '$a × ($b + $c) - $d', answer: a * (b + c) - d);
        default:
          final a = _rand(3, min(14, cap)), b = _rand(2, min(9, cap)), c = small(), d = small();
          return MathQuestion(op: 'mixcalc', label: '($a + $b)² - $c × $d', answer: (a + b) * (a + b) - c * d);
      }
    }
  }

  // Distractor generation for multiple choice
  List<dynamic> generateDistractors(dynamic truth, bool isMatrix, int rows, int cols) {
    final options = <dynamic>[truth];

    if (isMatrix) {
      final truthList = truth as List<int>;
      while (options.length < 4) {
        final clone = List<int>.from(truthList);
        final idx = _rand(0, clone.length - 1);
        clone[idx] += _pick([-2, -1, 1, 2]);
        final exists = options.any((o) {
          if (o is List<int>) {
            if (o.length != clone.length) return false;
            for (int i = 0; i < o.length; i++) {
              if (o[i] != clone[i]) return false;
            }
            return true;
          }
          return false;
        });
        if (!exists) options.add(clone);
      }
    } else {
      final truthNum = (truth is int) ? truth : (truth as num).toInt();
      int attempts = 0;
      while (options.length < 4 && attempts < 50) {
        attempts++;
        final type = _rand(1, 4);
        int val;
        if (type == 1) {
          val = truthNum + _pick([-2, -1, 1, 2]);
        } else if (type == 2) {
          val = truthNum + _pick([-20, -10, 10, 20]);
        } else if (type == 3) {
          val = truthNum + _pick([-100, 100, -9, 9]);
        } else {
          val = -truthNum;
        }
        if (val != truthNum && !options.contains(val)) {
          options.add(val);
        }
      }
      while (options.length < 4) {
        int val = truthNum + _rand(-10, 10);
        if (!options.contains(val) && val != truthNum) options.add(val);
      }
    }
    options.shuffle(_rng);
    return options;
  }

  // True/false proposal
  Map<String, dynamic> _makeProposal(dynamic answer, bool isMatrix) {
    final shouldBeTrue = _rng.nextBool();
    if (shouldBeTrue) return {'proposal': answer, 'truth': true};

    if (isMatrix) {
      final proposal = List<int>.from(answer as List<int>);
      final index = _rand(0, proposal.length - 1);
      proposal[index] += _pick([-3, -2, -1, 1, 2, 3]);
      return {'proposal': proposal, 'truth': false};
    }

    final delta = _pick([-9, -5, -3, -2, -1, 1, 2, 3, 5, 9]);
    final numAnswer = answer is int ? answer : (answer as num).toInt();
    return {'proposal': numAnswer + delta, 'truth': false};
  }

  // === MAIN QUESTION GENERATOR ===

  MathQuestion generateQuestion(MathConfig config) {
    final ops = config.ops.toList();
    if (ops.isEmpty) ops.add('add');
    final op = _pick(ops);
    final range = _numberRange(config);
    final rMin = range['min']!;
    final rMax = range['max']!;
    final count = _getOperandCount(config);

    String label = '';
    dynamic answer;
    bool isMatrix = false;
    int answerRows = 1, answerCols = 1;
    List<int>? matrixA, matrixB;
    Map<String, int>? shape;

    switch (op) {
      case 'add':
        final nums = List.generate(count, (_) => _randomOperand(rMin, rMax, config.level == PlayerLevel.expert));
        answer = nums.reduce((sum, n) => sum + n);
        label = nums.join(' + ');
        break;

      case 'sub':
        final nums = List.generate(count, (_) => _rand(rMin, rMax));
        if (config.level != PlayerLevel.expert) nums.sort((a, b) => b - a);
        answer = nums.skip(1).fold(nums[0], (int result, n) => result - n);
        label = nums.join(' - ');
        break;

      case 'mul':
        final mulMax = config.level == PlayerLevel.kid ? 9
            : config.level == PlayerLevel.student ? (count > 2 ? 12 : 25) : (count > 2 ? 16 : 99);
        final nums = List.generate(count, (i) {
          final low = config.level == PlayerLevel.kid ? 1 : i == 0 ? 6 : 2;
          return _rand(low, mulMax);
        });
        answer = nums.reduce((product, n) => product * n);
        label = nums.join(' × ');
        break;

      case 'div':
        final divisorMax = config.level == PlayerLevel.kid ? 9
            : config.level == PlayerLevel.expert ? 12 : 10;
        final divisors = List.generate(count - 1, (_) =>
            _rand(config.level == PlayerLevel.kid ? 1 : 2, divisorMax));
        answer = _rand(config.level == PlayerLevel.expert ? 4 : 1, config.level == PlayerLevel.kid ? 9 : 40);
        final dividend = divisors.fold(answer as int, (int product, n) => product * n);
        label = [dividend, ...divisors].join(' ÷ ');
        break;

      case 'square':
        final a = _rand(
          config.level == PlayerLevel.kid ? 2 : 11,
          config.level == PlayerLevel.expert ? 35 : 25,
        );
        answer = a * a;
        label = '$a²';
        break;

      case 'mixcalc':
        return _buildMixedExpression(count, config.level);

      case 'matrix':
        isMatrix = true;
        shape = _matrixShapeParse(config.matrixShape);
        final cap = max(2, min(20, config.matrixMax));
        matrixA = _makeMatrix(shape['aRows']!, shape['aCols']!, cap);
        matrixB = _makeMatrix(shape['bRows']!, shape['bCols']!, cap);
        answer = _multiplyMatrices(matrixA, matrixB, shape);
        answerRows = shape['aRows']!;
        answerCols = shape['bCols']!;
        label = 'Ma trận ${shape['aRows']}×${shape['aCols']} × ${shape['bRows']}×${shape['bCols']}';
        break;
    }

    // Handle true/false mode
    if (config.answerMode == AnswerMode.truefalse) {
      final trial = _makeProposal(answer, isMatrix);
      return MathQuestion(
        op: op,
        label: label,
        answer: answer,
        isMatrix: isMatrix,
        answerRows: answerRows,
        answerCols: answerCols,
        truth: trial['truth'] as bool,
        proposalLabel: isMatrix
            ? 'Ma trận đề xuất'
            : '${trial['proposal']}',
      );
    }

    // Handle multiple choice mode
    List<dynamic>? distractors;
    if (config.answerMode == AnswerMode.multiple) {
      distractors = generateDistractors(answer, isMatrix, answerRows, answerCols);
    }

    return MathQuestion(
      op: op,
      label: label,
      answer: answer,
      isMatrix: isMatrix,
      answerRows: answerRows,
      answerCols: answerCols,
      distractors: distractors,
      html: matrixA != null ? _matrixDisplayLabel(matrixA, matrixB!, shape!) : null,
    );
  }

  String _matrixDisplayLabel(List<int> a, List<int> b, Map<String, int> shape) {
    String format(List<int> m, int rows, int cols) {
      final lines = <String>[];
      for (int r = 0; r < rows; r++) {
        lines.add(m.sublist(r * cols, (r + 1) * cols).join(' '));
      }
      return '[${ lines.join('; ') }]';
    }
    return '${format(a, shape['aRows']!, shape['aCols']!)} × ${format(b, shape['bRows']!, shape['bCols']!)}';
  }

  // Validate answer
  bool isCorrect(dynamic userAnswer, MathQuestion question) {
    if (question.isMatrix) {
      if (userAnswer is! List) return false;
      final expected = question.answer as List<int>;
      if (userAnswer.length != expected.length) return false;
      for (int i = 0; i < expected.length; i++) {
        if ((userAnswer[i] as num).toInt() != expected[i]) return false;
      }
      return true;
    }
    final expected = question.answer is int ? question.answer : (question.answer as num);
    final user = userAnswer is int ? userAnswer : (userAnswer as num);
    return (user - expected).abs() < 0.001;
  }

  // Score calculation
  int calculateScore(int combo, GameMode mode, double? timeLeft) {
    int speedBonus = 0;
    if (mode == GameMode.blitz && timeLeft != null && timeLeft.isFinite) {
      speedBonus = (timeLeft * 8).ceil();
    }
    return 100 + speedBonus + (combo > 0 ? (combo - 1) * 15 : 0);
  }

  // Formula tips
  static const Map<String, String> formulaTips = {
    'add': '💡 Cộng bắc cầu: Đẩy một số lên mốc tròn, bù lại phần đã lấy.\nVí dụ: 78 + 49 = 77 + 50 = 127',
    'sub': '💡 Trừ mốc rồi bù: Trừ số tròn gần, rồi cộng phần dư.\nVí dụ: 143 - 98 = 143 - 100 + 2 = 45',
    'mul': '💡 Nhân phân phối: Tách thừa số thành tổng/hiệu.\nVí dụ: 24 × 17 = 24 × (10+7) = 240+168 = 408',
    'div': '💡 Chia nhanh: Tách mẫu thành tích.\nVí dụ: 360 / 12 = /3 rồi /4 = 30',
    'square': '💡 Bình phương gần mốc: Dùng (a+b)² = a²+2ab+b².\nVí dụ: 52² = 50²+200+4 = 2704',
    'matrix': '💡 Ma trận: Mỗi ô = tổng tích hàng × cột.\nc12 = a11×b12 + a12×b22',
    'mixcalc': '💡 Ưu tiên nhân chia trước, cộng trừ sau.\nDùng ngoặc để nhóm phép tính.',
  };
}

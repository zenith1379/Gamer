import 'package:flutter/material.dart';
import 'package:mobile_calculator/theme/app_theme.dart';
import 'package:mobile_calculator/screens/math/math_setup_screen.dart';
import 'package:mobile_calculator/screens/target/target_game_screen.dart';
import 'package:mobile_calculator/screens/listening/listening_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    MathSetupScreen(),
    TargetGameScreen(),
    ListeningScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.6, -0.76),
            radius: 0.8,
            colors: [
              Color(0x2400F5FF),
              Colors.transparent,
            ],
          ),
        ),
        child: Stack(
          children: [
            // Secondary radial gradient (pink)
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.7, -0.64),
                    radius: 0.6,
                    colors: [
                      Color(0x22FF2BD6),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Grid overlay pattern
            Positioned.fill(
              child: CustomPaint(
                painter: _GridPainter(),
              ),
            ),
            // Actual content
            IndexedStack(
              index: _currentIndex,
              children: _screens,
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Colors.white.withValues(alpha: 0.08),
              width: 1,
            ),
          ),
        ),
        child: ClipRect(
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() => _currentIndex = index);
            },
            items: [
              _buildNavItem(
                icon: Icons.calculate_rounded,
                activeIcon: Icons.calculate_rounded,
                label: 'Tính nhanh',
                isActive: _currentIndex == 0,
              ),
              _buildNavItem(
                icon: Icons.touch_app_outlined,
                activeIcon: Icons.touch_app_rounded,
                label: 'Bấm ô',
                isActive: _currentIndex == 1,
              ),
              _buildNavItem(
                icon: Icons.headphones_outlined,
                activeIcon: Icons.headphones_rounded,
                label: 'Luyện nghe',
                isActive: _currentIndex == 2,
              ),
            ],
          ),
        ),
      ),
    );
  }

  BottomNavigationBarItem _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isActive,
  }) {
    return BottomNavigationBarItem(
      icon: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 3,
            width: isActive ? 24 : 0,
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: AppTheme.cyan,
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: AppTheme.cyan.withValues(alpha: 0.5),
                        blurRadius: 8,
                      ),
                    ]
                  : null,
            ),
          ),
          Icon(icon),
        ],
      ),
      activeIcon: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 3,
            width: 24,
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: AppTheme.cyan,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.cyan.withValues(alpha: 0.5),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
          Icon(activeIcon),
        ],
      ),
      label: label,
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.025)
      ..strokeWidth = 0.5;

    const spacing = 44.0;

    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'login_screen.dart';
import 'dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _titleFade;
  late Animation<Offset> _titleSlide;
  late Animation<double> _arabicFade;
  late Animation<double> _dividerScale;
  Timer? _navigationTimer;
  bool _fontsReady = false;

  static const Color _bgColor = Color(0xFFD9C3A8);
  static const Color _primaryBrown = Color(0xFF4D2B16);
  static const Color _accentGold = Color(0xFF8C4517);
  static const Color _mutedText = Color(0xFF5A3B26);

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _titleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );

    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.60, curve: Curves.easeOutCubic),
      ),
    );

    _dividerScale = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 0.75, curve: Curves.easeOutCubic),
    );

    _arabicFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.45, 1.0, curve: Curves.easeIn),
    );

    _initFontsAndStart();
  }

  Future<void> _initFontsAndStart() async {
    try {
      await GoogleFonts.pendingFonts([
        GoogleFonts.poppins(fontWeight: FontWeight.w800),
        GoogleFonts.greatVibes(fontWeight: FontWeight.w400),
      ]);
    } catch (_) {
      // Proceed even if offline and font falls back
    }

    if (!mounted) return;
    setState(() => _fontsReady = true);
    _controller.forward();
    _navigationTimer = Timer(const Duration(seconds: 5), _navigateNext);
  }

  void _navigateNext() {
    if (!mounted) return;
    final user = FirebaseAuth.instance.currentUser;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 650),
        pageBuilder: (_, __, ___) =>
        user != null ? const DashboardScreen() : const LoginScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.1),
            radius: 1.15,
            colors: [
              Color(0xFFE3D0B8), // Warm light sand center
              Color(0xFFD9C3A8), // Exact beige tone
              Color(0xFFCBB192), // Soft darker edge
            ],
          ),
        ),
        child: !_fontsReady
            ? const SizedBox.shrink()
            : SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: 28.0, vertical: 28.0),
            child: Column(
              children: [
                const Spacer(flex: 3),

                // Clean Metallic "Quran" + Script "Reflection Journey"
                FadeTransition(
                  opacity: _titleFade,
                  child: SlideTransition(
                    position: _titleSlide,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            // Subtle depth layer (no glowing beam underneath)
                            Text(
                              'Quran',
                              style: GoogleFonts.poppins(
                                fontSize: 74,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                                height: 1.0,
                                color: const Color(0xFF5A2E0F),
                                shadows: const [
                                  Shadow(
                                    color: Color(0xFF4A250C),
                                    offset: Offset(0, 4),
                                    blurRadius: 2,
                                  ),
                                ],
                              ),
                            ),

                            // Metallic Copper-Gold Gradient Face
                            ShaderMask(
                              blendMode: BlendMode.srcIn,
                              shaderCallback: (bounds) =>
                                  const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFFE7A264), // Bright top highlight
                                      Color(0xFFC97332), // Rich copper mid
                                      Color(0xFF8C4517), // Deep bronze shade
                                      Color(0xFFD68545), // Reflected rim light
                                    ],
                                    stops: [0.0, 0.42, 0.78, 1.0],
                                  ).createShader(bounds),
                              child: Text(
                                'Quran',
                                style: GoogleFonts.poppins(
                                  fontSize: 74,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                  height: 1.0,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Reflection Journey',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.greatVibes(
                            fontSize: 44,
                            fontWeight: FontWeight.w400,
                            color: _primaryBrown,
                            letterSpacing: 0.5,
                            shadows: const [
                              Shadow(
                                color: Color(0x33000000),
                                offset: Offset(0, 2),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                // Ornamental Golden Divider
                ScaleTransition(
                  scale: _dividerScale,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 48,
                        height: 1.2,
                        color: _accentGold.withValues(alpha: 0.55),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(
                          Icons.auto_awesome,
                          size: 14,
                          color: _accentGold,
                        ),
                      ),
                      Container(
                        width: 48,
                        height: 1.2,
                        color: _accentGold.withValues(alpha: 0.55),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // Arabic Title & Greeting Underneath
                FadeTransition(
                  opacity: _arabicFade,
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ',
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          height: 1.5,
                          color: _primaryBrown,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'أَهْلًا وَسَهْلًا مَرْحَبًا',
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                          color: _mutedText,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 3),

                // Subtle 5-Second Progress Bar at Bottom
                FadeTransition(
                  opacity: _arabicFade,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 140,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0.0, end: 1.0),
                            duration: const Duration(seconds: 5),
                            builder: (context, value, _) {
                              return LinearProgressIndicator(
                                value: value,
                                minHeight: 2.5,
                                backgroundColor:
                                _primaryBrown.withValues(alpha: 0.16),
                                valueColor:
                                const AlwaysStoppedAnimation<Color>(
                                  _accentGold,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'ILM • AMAL • IMAAN • DAWAH',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2.6,
                          color: _mutedText.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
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

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback? onFinished;

  const SplashScreen({
    super.key,
    this.onFinished,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _logoController;
  late final AnimationController _taglineController;
  late final AnimationController _transitionController;

  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _wordmarkOpacity;
  late final Animation<double> _taglineOpacity;

  late final Animation<double> _zoomScale;
  late final Animation<double> _textExitOpacity;
  late final Animation<double> _whiteBackgroundOpacity;

  @override
  void initState() {
    super.initState();

    // Logo and wordmark entrance.
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    // Tagline entrance.
    _taglineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    // Splash-to-onboarding transition.
    _transitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    // Smooth logo fade-in.
    _logoOpacity = CurvedAnimation(
      parent: _logoController,
      curve: const Interval(
        0.0,
        0.65,
        curve: Curves.easeOut,
      ),
    );

    // Subtle logo scale-up.
    _logoScale = Tween<double>(
      begin: 0.88,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(
          0.0,
          0.85,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    // Wordmark appears smoothly after the logo begins.
    _wordmarkOpacity = CurvedAnimation(
      parent: _logoController,
      curve: const Interval(
        0.25,
        0.85,
        curve: Curves.easeOutCubic,
      ),
    );

    // Tagline entrance.
    _taglineOpacity = CurvedAnimation(
      parent: _taglineController,
      curve: const Interval(
        0.0,
        0.85,
        curve: Curves.easeOutCubic,
      ),
    );

    // Smooth expansion of the actual tools emblem.
    _zoomScale = Tween<double>(
      begin: 1.0,
      end: 18.0,
    ).animate(
      CurvedAnimation(
        parent: _transitionController,
        curve: Curves.easeInOutCubic,
      ),
    );

    // Fade the text away as the logo expands.
    _textExitOpacity = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(
      CurvedAnimation(
        parent: _transitionController,
        curve: const Interval(
          0.0,
          0.35,
          curve: Curves.easeInOut,
        ),
      ),
    );

    // Ivory background appears towards the end.
    _whiteBackgroundOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _transitionController,
        curve: const Interval(
          0.58,
          1.0,
          curve: Curves.easeInOut,
        ),
      ),
    );

    _startAnimation();
  }

  Future<void> _startAnimation() async {
    await _logoController.forward();

    if (!mounted) return;

    await _taglineController.forward();

    if (!mounted) return;

    await Future.delayed(
      const Duration(milliseconds: 900),
    );

    if (!mounted) return;

    await startTransition();
  }

  Future<void> startTransition() async {
    if (_transitionController.isAnimating ||
        _transitionController.isCompleted) {
      return;
    }

    await _transitionController.forward();

    if (!mounted) return;

    widget.onFinished?.call();
  }

  @override
  void dispose() {
    _logoController.dispose();
    _taglineController.dispose();
    _transitionController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deepEmerald,
      body: SizedBox.expand(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Ivory background transition.
            AnimatedBuilder(
              animation: _whiteBackgroundOpacity,
              builder: (context, child) {
                return Opacity(
                  opacity: _whiteBackgroundOpacity.value,
                  child: child,
                );
              },
              child: const ColoredBox(
                color: Color(0xFFF6F8F7),
                child: SizedBox.expand(),
              ),
            ),

            // Main splash content.
            Center(
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  _logoController,
                  _taglineController,
                  _transitionController,
                ]),
                builder: (context, child) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Animated Fixly tools emblem.
                      Opacity(
                        opacity: _logoOpacity.value,
                        child: Transform.scale(
                          scale: _logoScale.value *
                              _zoomScale.value,
                          child: Image.asset(
                            'assets/images/fixly_tools_white.png',
                            width: 150,
                            height: 150,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Fixly wordmark.
                      Opacity(
                        opacity: _wordmarkOpacity.value *
                            _textExitOpacity.value,
                        child: const Text(
                          'Fixly',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),

                      const SizedBox(height: 3),

                      // Champagne-gold tagline.
                      Opacity(
                        opacity: _taglineOpacity.value *
                            _textExitOpacity.value,
                        child: const Text(
                          'Every Repair. One Place.',
                          style: TextStyle(
                            color: AppColors.champagneGold,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

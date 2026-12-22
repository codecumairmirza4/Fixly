
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback? onFinished;

  const OnboardingScreen({super.key, this.onFinished});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const String _onboardingKey = 'hasSeenOnboarding';

  final PageController _pageController = PageController();

  int _currentPage = 0;
  int _previousPage = 0;
  bool _isFinishing = false;

  final List<_OnboardingData> _pages = const [
    _OnboardingData(
      title: 'Welcome to Fixly',
      subtitle: 'Trusted Professionals. Easy Booking.',
      description:
          'Find skilled professionals, compare quotations and get your everyday repair needs sorted.',
      asset: 'assets/images/onboarding/onboarding_welcome.png',
      icon: Icons.handyman_rounded,
      category: 'YOUR EVERYDAY SERVICE PARTNER',
    ),
    _OnboardingData(
      title: 'Service Booking Made Easy',
      subtitle: 'Sign Up with Ease. Schedule with Confidence.',
      description:
          'Create your account, request a service and schedule appointments at a time that works for you.',
      asset: 'assets/images/onboarding/onboarding_booking.png',
      icon: Icons.calendar_month_rounded,
      category: 'SIMPLE & CONVENIENT',
    ),
    _OnboardingData(
      title: 'Automotive Services',
      subtitle: 'Your Car, Our Care.',
      description:
          'From routine maintenance to mechanical and electrical repairs, find the right automotive professional.',
      asset: 'assets/images/onboarding/onboarding_automotive.png',
      icon: Icons.car_repair_rounded,
      category: 'AUTOMOTIVE CARE',
    ),
    _OnboardingData(
      title: 'Appliances & Electronics',
      subtitle: 'Everything Back in Working Order.',
      description:
          'Find experts for refrigerators, washing machines, air conditioners, smartphones, laptops and more.',
      asset: 'assets/images/onboarding/onboarding_electronics.png',
      icon: Icons.devices_other_rounded,
      category: 'REPAIR & MAINTENANCE',
    ),
    _OnboardingData(
      title: 'Household Services',
      subtitle: 'Your Home, Taken Care Of.',
      description:
          'Book cleaning, plumbing, electrical work, carpentry and everyday home maintenance services.',
      asset: 'assets/images/onboarding/onboarding_household.png',
      icon: Icons.home_repair_service_rounded,
      category: 'COMPLETE HOME SOLUTIONS',
    ),
    _OnboardingData(
      title: 'Your Fixly Journey Begins Here',
      subtitle: 'One App. Countless Solutions.',
      description:
          'Discover services, connect with professionals and get things done. Your next solution starts with Fixly.',
      asset: 'assets/images/onboarding/onboarding_get_started.png',
      icon: Icons.rocket_launch_rounded,
      category: 'LET’S GET STARTED',
    ),
  ];

  void _onPageChanged(int index) {
    if (!mounted) return;

    setState(() {
      _previousPage = _currentPage;
      _currentPage = index;
    });
  }

  Future<void> _nextPage() async {
    if (_isFinishing) return;

    if (_currentPage < _pages.length - 1) {
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      );
    } else {
      await _finishOnboarding();
    }
  }

  Future<void> _skipOnboarding() async {
    await _finishOnboarding();
  }

  Future<void> _finishOnboarding() async {
    if (_isFinishing) return;

    setState(() {
      _isFinishing = true;
    });

    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_onboardingKey, true);

      if (!mounted) return;

      if (widget.onFinished != null) {
        widget.onFinished!();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Onboarding completed. Authentication is coming next!',
            ),
          ),
        );

        setState(() {
          _isFinishing = false;
        });
      }
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isFinishing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Something went wrong. Please try again.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final isLastPage = _currentPage == _pages.length - 1;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              // Top navigation.
              SizedBox(
                height: 56,
                child: Row(
                  children: [
                    const Spacer(),
                    if (!isLastPage)
                      TextButton(
                        onPressed:
                            _isFinishing ? null : _skipOnboarding,
                        child: Text(
                          'Skip',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: const Color(0xFF014103),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Onboarding pages.
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _pages.length,
                  onPageChanged: _onPageChanged,
                  itemBuilder: (context, index) {
                    return _OnboardingSlide(
                      data: _pages[index],
                      isFinalPage: index == _pages.length - 1,
                    );
                  },
                ),
              ),

              // Connected animated page indicator.
              Padding(
                padding: const EdgeInsets.only(
                  top: 12,
                  bottom: 25,
                ),
                child: _ConnectedPageIndicator(
                  pageCount: _pages.length,
                  previousPage: _previousPage,
                  currentPage: _currentPage,
                ),
              ),

              // Bottom navigation button.
              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton(
                  onPressed: _isFinishing ? null : _nextPage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    disabledBackgroundColor:
                        colors.primary.withValues(alpha: 0.6),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),
                  child: _isFinishing
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: isLastPage
                                ? const Color(0xFFD6B779)
                                : Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isLastPage ? 'Get Started' : 'Continue',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                                color: isLastPage
                                    ? const Color.fromARGB(255, 255, 255, 255)
                                    : colors.onPrimary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 20,
                              color: isLastPage
                                  ? const Color.fromARGB(255, 255, 255, 255)
                                  : colors.onPrimary,
                            ),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// ONBOARDING DATA
// -----------------------------------------------------------------------------

class _OnboardingData {
  final String title;
  final String subtitle;
  final String description;
  final String asset;
  final IconData icon;
  final String category;

  const _OnboardingData({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.asset,
    required this.icon,
    required this.category,
  });
}

// -----------------------------------------------------------------------------
// ONBOARDING SLIDE
// -----------------------------------------------------------------------------


class _OnboardingSlide extends StatelessWidget {
  final _OnboardingData data;
  final bool isFinalPage;

  const _OnboardingSlide({
    required this.data,
    required this.isFinalPage,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final imageHeight =
            (constraints.maxHeight * 0.44).clamp(180.0, 310.0);

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox( 
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 440,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 16),

                      // Main illustration.
                      _OnboardingIllustration(
                        data: data,
                        height: imageHeight,
                        isFinalPage: isFinalPage,
                      ),

                      const SizedBox(height: 26),

                      // Category label.
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(
                            alpha: 0.08,
                          ),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          data.category,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.15,
                            fontSize: 10.5,
                          ),
                        ),
                      ),

                      const SizedBox(height: 17),

                      // Main heading.
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        child: Text(
                          data.title,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            color: colors.onSurface,
                            letterSpacing: -0.8,
                            height: 1.18,
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Subtitle.
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        child: Text(
                          data.subtitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.15,
                            height: 1.4,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Description.
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                        ),
                        child: Text(
                          data.description,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 14,
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w400,
                            height: 1.65,
                            letterSpacing: 0.05,
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// ILLUSTRATION
// -----------------------------------------------------------------------------

class _OnboardingIllustration extends StatelessWidget {
  final _OnboardingData data;
  final double height;
  final bool isFinalPage;

  const _OnboardingIllustration({
    required this.data,
    required this.height,
    required this.isFinalPage,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 4,
          ),
          child: Image.asset(
            data.asset,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return _IllustrationPlaceholder(
                icon: data.icon,
                isFinalPage: isFinalPage,
              );
            },
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// ILLUSTRATION FALLBACK
// -----------------------------------------------------------------------------

class _IllustrationPlaceholder extends StatelessWidget {
  final IconData icon;
  final bool isFinalPage;

  const _IllustrationPlaceholder({
    required this.icon,
    required this.isFinalPage,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 135,
            height: 135,
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(42),
              boxShadow: [
                BoxShadow(
                  color: colors.primary.withValues(alpha: 0.20),
                  blurRadius: 28,
                  offset: const Offset(0, 13),
                ),
              ],
            ),
            child: Icon(
              icon,
              size: 72,
              color: colors.onPrimary,
            ),
          ),
          if (isFinalPage) ...[
            const SizedBox(height: 16),
            const Text(
              'FIXLY',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: 4,
                color: Color(0xFFD6B779),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// CONNECTED INDICATOR WITH MOVING GOLD HIGHLIGHT
// -----------------------------------------------------------------------------

class _ConnectedPageIndicator extends StatelessWidget {
  final int pageCount;
  final int previousPage;
  final int currentPage;

  const _ConnectedPageIndicator({
    required this.pageCount,
    required this.previousPage,
    required this.currentPage,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      height: 28,
      width: double.infinity,
      child: TweenAnimationBuilder<double>(
        key: ValueKey('$previousPage-$currentPage'),
        tween: Tween<double>(
          begin: previousPage.toDouble(),
          end: currentPage.toDouble(),
        ),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
        builder: (context, progress, child) {
          return CustomPaint(
            painter: _ConnectedIndicatorPainter(
              pageCount: pageCount,
              progress: progress,
              primaryColor: colors.primary,
              inactiveColor: colors.onSurfaceVariant.withValues(
                alpha: 0.22,
              ),
              goldColor: const Color(0xFFD6B779),
            ),
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// CONNECTED INDICATOR PAINTER
// -----------------------------------------------------------------------------

class _ConnectedIndicatorPainter extends CustomPainter {
  final int pageCount;
  final double progress;
  final Color primaryColor;
  final Color inactiveColor;
  final Color goldColor;

  _ConnectedIndicatorPainter({
    required this.pageCount,
    required this.progress,
    required this.primaryColor,
    required this.inactiveColor,
    required this.goldColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (pageCount < 2) return;

    const horizontalPadding = 12.0;
    final centerY = size.height / 2;

    final spacing =
        (size.width - horizontalPadding * 2) / (pageCount - 1);

    final points = List.generate(
      pageCount,
      (index) => Offset(
        horizontalPadding + spacing * index,
        centerY,
      ),
    );

    // Background connecting line.
    final backgroundPaint = Paint()
      ..color = inactiveColor
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      points.first,
      points.last,
      backgroundPaint,
    );

    // Completed emerald progress line.
    final clampedProgress = progress.clamp(
      0.0,
      (pageCount - 1).toDouble(),
    );

    final lowerIndex = clampedProgress.floor();

    final upperIndex = (lowerIndex + 1)
        .clamp(0, pageCount - 1)
        .toInt();

    final fraction = clampedProgress - lowerIndex;

    final activePosition = Offset.lerp(
      points[lowerIndex],
      points[upperIndex],
      fraction,
    )!;

    final progressPaint = Paint()
      ..color = primaryColor
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      points.first,
      activePosition,
      progressPaint,
    );

    // Page nodes.
    for (int i = 0; i < pageCount; i++) {
      final isCompleted = i <= clampedProgress.floor();
      final isActive = (i - clampedProgress).abs() < 0.02;

      if (isActive) {
        final goldRingPaint = Paint()
          ..color = goldColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5;

        canvas.drawCircle(
          points[i],
          9,
          goldRingPaint,
        );
      }

      final nodePaint = Paint()
        ..color = isCompleted ? primaryColor : inactiveColor
        ..style = PaintingStyle.fill;

      canvas.drawCircle(
        points[i],
        isActive ? 5.5 : 4.5,
        nodePaint,
      );
    }

    // Moving champagne-gold highlight.
    final highlightPaint = Paint()
      ..color = goldColor
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      activePosition,
      3.2,
      highlightPaint,
    );
  }

  @override
  bool shouldRepaint(
    covariant _ConnectedIndicatorPainter oldDelegate,
  ) {
    return oldDelegate.progress != progress ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.inactiveColor != inactiveColor ||
        oldDelegate.goldColor != goldColor;
  }
}

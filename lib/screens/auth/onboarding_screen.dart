import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme/colors.dart';
import '../../config/routes/app_routes.dart';
import '../../providers/auth_provider.dart';
import '../../core/utils/helpers.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_text_field.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final int _totalPages = 5; // 4 intro pages + 1 setup page
  bool _isLoading = false;

  // Profile setup controllers
  final _mainGoalController = TextEditingController();
  final _professionController = TextEditingController();
  int _selectedTimeIndex = 1; // Default to 1 hour

  final List<int> _timeOptions = [30, 60, 120, 180];
  final List<String> _timeLabels = ['30 min', '1 hour', '2 hours', '3+ hours'];

  @override
  void dispose() {
    _pageController.dispose();
    _mainGoalController.dispose();
    _professionController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void _skipToSetup() {
    _pageController.animateToPage(
      _totalPages - 1,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _completeOnboarding() async {
    if (_mainGoalController.text.isEmpty) {
      Helpers.showSnackBar(context, 'Please enter your main goal', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final success = await authProvider.completeOnboarding(
        mainGoal: _mainGoalController.text.trim(),
        profession: _professionController.text.trim(),
        availableTimePerDay: _timeOptions[_selectedTimeIndex],
      );

      if (!mounted) return;

      if (success) {
        AppRoutes.navigateAndClear(context, AppRoutes.main);
      } else {
        setState(() => _isLoading = false);
        Helpers.showSnackBar(
          context,
          authProvider.errorMessage ?? 'Failed to complete setup',
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      Helpers.showSnackBar(context, 'Error: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            if (_currentPage < _totalPages - 1)
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextButton(
                    onPressed: _skipToSetup,
                    child: const Text('Skip'),
                  ),
                ),
              )
            else
              const SizedBox(height: 56),

            // Page content
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                children: [
                  _buildIntroPage(
                    icon: Icons.upload_file,
                    title: 'Upload Your Knowledge',
                    description: 'Upload documents, notes, and materials to build your personal knowledge base',
                    color: AppColors.primary,
                  ),
                  _buildIntroPage(
                    icon: Icons.flag,
                    title: 'Set Your Goals',
                    description: 'Tell us what you want to achieve and we\'ll create a personalized roadmap',
                    color: AppColors.secondary,
                  ),
                  _buildIntroPage(
                    icon: Icons.calendar_today,
                    title: 'Daily Guidance',
                    description: 'Get daily tasks and actionable steps to make progress every day',
                    color: AppColors.success,
                  ),
                  _buildIntroPage(
                    icon: Icons.chat_bubble,
                    title: 'Your AI Assistant',
                    description: 'Chat with AI that understands your context and helps you succeed',
                    color: AppColors.accent,
                  ),
                  _buildSetupPage(isDark),
                ],
              ),
            ),

            // Page indicator and navigation
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Page indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _totalPages,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: _currentPage == index ? 24 : 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? AppColors.primary
                              : AppColors.primary.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Navigation buttons
                  if (_currentPage < _totalPages - 1)
                    CustomButton(
                      text: 'Next',
                      onPressed: _nextPage,
                      suffixIcon: Icons.arrow_forward,
                    )
                  else
                    CustomButton(
                      text: 'Get Started',
                      onPressed: _isLoading ? null : _completeOnboarding,
                      isLoading: _isLoading,
                      icon: Icons.rocket_launch,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIntroPage({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 60,
              color: color,
            ),
          ),
          const SizedBox(height: 48),
          Text(
            title,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            description,
            style: TextStyle(
              fontSize: 16,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSetupPage(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 20),

          // Title
          Text(
            'Let\'s Get to Know You',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Help us personalize your experience',
            style: TextStyle(
              fontSize: 16,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 32),

          // Main goal
          CustomTextField(
            label: 'What\'s your main goal?',
            hint: 'e.g., Become a data scientist in 12 months',
            controller: _mainGoalController,
            maxLines: 3,
            prefixIcon: Icons.flag,
          ),

          const SizedBox(height: 24),

          // Profession
          CustomTextField(
            label: 'What\'s your profession?',
            hint: 'e.g., Software Developer, Student, Designer',
            controller: _professionController,
            prefixIcon: Icons.work_outline,
          ),

          const SizedBox(height: 24),

          // Available time
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'How much time can you dedicate daily?',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              ),
            ),
          ),
          const SizedBox(height: 12),

          Row(
            children: List.generate(
              _timeOptions.length,
              (index) => Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedTimeIndex = index;
                    });
                  },
                  child: Container(
                    margin: EdgeInsets.only(
                      right: index < _timeOptions.length - 1 ? 8 : 0,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: _selectedTimeIndex == index
                          ? AppColors.primary
                          : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _selectedTimeIndex == index
                            ? AppColors.primary
                            : (isDark ? AppColors.borderDark : AppColors.borderLight),
                      ),
                    ),
                    child: Text(
                      _timeLabels[index],
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: _selectedTimeIndex == index
                            ? Colors.white
                            : (isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimaryLight),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/responsive/responsive_helper.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/flame_logo.dart';
import '../onboarding_controller.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: ResponsiveContainer(
        child: SafeArea(
          child: Column(
            children: [
              // Top Brand Header & Skip Pill
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 18, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const FlameLogo(
                      style: LogoStyle.fullClean,
                      size: 32,
                    ),
                    Obx(() {
                      final isLast =
                          controller.currentPage.value == controller.slides.length - 1;
                      if (isLast) return const SizedBox(width: 60, height: 34);
                      return TextButton(
                        onPressed: controller.completeOnboarding,
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.tintBlue,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          minimumSize: const Size(0, 34),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: Text(
                          'Skip',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.primaryBlue,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),

              // Swipeable PageView with 3 Welcome Slides
              Expanded(
                child: PageView.builder(
                  controller: controller.pageController,
                  onPageChanged: controller.onPageChanged,
                  itemCount: controller.slides.length,
                  itemBuilder: (context, index) {
                    final slide = controller.slides[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 6.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // 3D Fintech Illustration
                          Expanded(
                            flex: 6,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(28),
                                ),
                                child: Image.asset(
                                  slide.imagePath,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      _buildFallbackIllustration(index),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 8),

                          // Feature Badge Pill
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.tintBlue,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              slide.badge,
                              style: AppTypography.micro.copyWith(
                                color: AppColors.primaryBlue,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                                fontSize: 10.5,
                              ),
                            ),
                          ),

                          const SizedBox(height: 14),

                          // Headline with Orange Gradient Highlight
                          RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              style: AppTypography.display.copyWith(
                                color: AppColors.navyText,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                height: 1.22,
                              ),
                              children: [
                                TextSpan(text: slide.titlePrefix),
                                WidgetSpan(
                                  child: ShaderMask(
                                    shaderCallback: (bounds) =>
                                        AppColors.orangeGradient.createShader(bounds),
                                    child: Text(
                                      slide.titleHighlight,
                                      style: AppTypography.display.copyWith(
                                        fontSize: 25,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        height: 1.22,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Subtitle
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              slide.subtitle,
                              textAlign: TextAlign.center,
                              style: AppTypography.body.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 13.5,
                                height: 1.48,
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // Smooth Page Indicator & Action Button
              Padding(
                padding: const EdgeInsets.fromLTRB(24.0, 8.0, 24.0, 18.0),
                child: Column(
                  children: [
                    SmoothPageIndicator(
                      controller: controller.pageController,
                      count: controller.slides.length,
                      effect: const ExpandingDotsEffect(
                        activeDotColor: AppColors.accentOrange,
                        dotColor: Color(0xFFD6E3F8),
                        dotHeight: 8,
                        dotWidth: 8,
                        expansionFactor: 3.5,
                        spacing: 6,
                      ),
                    ),

                    const SizedBox(height: 20),

                    Obx(() {
                      final isLastPage =
                          controller.currentPage.value == controller.slides.length - 1;
                      return AppButton(
                        text: isLastPage ? 'Get Started  →' : 'Continue  →',
                        type: isLastPage ? ButtonType.orangePrimary : ButtonType.blueSecondary,
                        height: 54,
                        onPressed: controller.nextPage,
                      );
                    }),

                    const SizedBox(height: 10),

                    GestureDetector(
                      onTap: controller.completeOnboarding,
                      child: RichText(
                        text: TextSpan(
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                          ),
                          children: [
                            const TextSpan(text: 'Already have an account? '),
                            TextSpan(
                              text: 'Sign In',
                              style: AppTypography.caption.copyWith(
                                color: AppColors.primaryBlue,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackIllustration(int index) {
    final icons = [
      Icons.shield_outlined,
      Icons.receipt_long_rounded,
      Icons.credit_card_rounded,
    ];
    return Container(
      width: 260,
      height: 260,
      decoration: const BoxDecoration(
        color: AppColors.tintBlue,
        shape: BoxShape.circle,
        boxShadow: [AppColors.softBlueShadow],
      ),
      child: Center(
        child: Icon(
          icons[index % icons.length],
          size: 110,
          color: AppColors.primaryBlue,
        ),
      ),
    );
  }
}

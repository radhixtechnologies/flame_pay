import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/services/storage_service.dart';
import '../../app/routes/app_routes.dart';

class OnboardingItem {
  final String badge;
  final String titlePrefix;
  final String titleHighlight;
  final String subtitle;
  final String imagePath;

  const OnboardingItem({
    required this.badge,
    required this.titlePrefix,
    required this.titleHighlight,
    required this.subtitle,
    required this.imagePath,
  });
}

class OnboardingController extends GetxController {
  final pageController = PageController();
  final currentPage = 0.obs;

  final storage = Get.find<StorageService>();

  final List<OnboardingItem> slides = const [
    OnboardingItem(
      badge: 'WELCOME TO FLAMEPAY',
      titlePrefix: 'Smart Payments\n',
      titleHighlight: 'In One Super App',
      subtitle:
          'Recharge, pay utility bills, check CIBIL score, buy insurance & apply for credit cards — fast, secure & simple.',
      imagePath: 'assets/images/onboarding_welcome.jpg',
    ),
    OnboardingItem(
      badge: 'INSTANT UPI & BILLS',
      titlePrefix: 'Quick Recharges &\n',
      titleHighlight: 'Zero-Hassle Bills',
      subtitle:
          'Pay Mobile, DTH, Electricity, Gas & Broadband in seconds via Wallet or Cashfree UPI with instant confirmation.',
      imagePath: 'assets/images/onboarding_bills.jpg',
    ),
    OnboardingItem(
      badge: 'CARDS, LOANS & CIBIL',
      titlePrefix: 'Credit Cards, Loans\n',
      titleHighlight: '& Free CIBIL Score',
      subtitle:
          'Track your live TransUnion CIBIL score, compare top credit cards, and unlock instant loan & insurance offers.',
      imagePath: 'assets/images/onboarding_loans.jpg',
    ),
  ];

  void onPageChanged(int index) {
    currentPage.value = index;
  }

  void nextPage() {
    if (currentPage.value < slides.length - 1) {
      pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      completeOnboarding();
    }
  }

  Future<void> completeOnboarding() async {
    await storage.setSeenOnboarding(true);
    Get.offAllNamed(AppRoutes.login);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}

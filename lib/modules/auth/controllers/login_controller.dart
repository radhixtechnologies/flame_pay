import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../data/models/user_model.dart';
import '../../../core/utils/app_snackbar.dart';

class LoginController extends GetxController {
  final AuthRepository _repo = Get.find<AuthRepository>();
  final StorageService _storage = Get.find<StorageService>();

  final loginFormKey = GlobalKey<FormState>();
  final phoneController = TextEditingController();
  final nameController = TextEditingController();
  final isSendingOtp = false.obs;
  final isSocialLoading = false.obs;
  final isNewUser = false.obs;
  final canBiometricLogin = false.obs;
  static bool _googleInitialized = false;
  static const String _webClientId =
      '360829967664-aa7iovlfk0deuvmana09k8co5gj2robn.apps.googleusercontent.com';

  @override
  void onInit() {
    super.onInit();
    canBiometricLogin.value = _storage.isBiometricEnabled();
  }

  Future<void> loginWithBiometrics() async {
    try {
      final biometric = Get.find<BiometricService>();
      final ok = await biometric.authenticate(
        reason: 'Authenticate with fingerprint or Face ID to login to FlamePay',
      );
      if (ok) {
        final userData = _storage.getUserData();
        if (userData != null) {
          final user = UserModel.fromJson(userData);
          Get.find<AuthService>().setUser(user);
        }
        Get.offAllNamed(AppRoutes.home);
        AppSnackbar.showSuccess('Biometric authentication verified');
      }
    } catch (_) {}
  }

  void toggleNewUser(bool val) {
    isNewUser.value = val;
  }

  Future<void> sendOtp() async {
    if (!loginFormKey.currentState!.validate()) return;
    if (isSendingOtp.value) return;

    isSendingOtp.value = true;
    try {
      final phone = phoneController.text.trim();
      final name = nameController.text.trim();
      final res = await _repo.sendOtp(phone);
      if (res.success) {
        if (res.message.isNotEmpty) {
          AppSnackbar.showSuccess(res.message);
        }
        Get.toNamed(AppRoutes.otp, arguments: {
          'phone': phone,
          if (name.isNotEmpty) 'name': name,
          'isNewUser': isNewUser.value,
        });
      } else {
        AppSnackbar.showError(res.message, title: 'API Error');
      }
    } catch (e) {
      AppSnackbar.showError(e, title: 'API Error');
    } finally {
      isSendingOtp.value = false;
    }
  }

  Future<void> loginWithGoogle() async {
    if (isSocialLoading.value) return;
    isSocialLoading.value = true;
    try {
      UserCredential userCred;
      if (kIsWeb) {
        userCred = await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
      } else {
        if (!_googleInitialized) {
          await GoogleSignIn.instance.initialize(serverClientId: _webClientId);
          _googleInitialized = true;
        }
        final googleUser = await GoogleSignIn.instance.authenticate();
        final googleAuth = googleUser.authentication;
        if (googleAuth.idToken == null || googleAuth.idToken!.isEmpty) {
          AppSnackbar.showError('Google Sign-In did not return an ID token.');
          return;
        }
        final credential = GoogleAuthProvider.credential(idToken: googleAuth.idToken);
        userCred = await FirebaseAuth.instance.signInWithCredential(credential);
      }

      await _completeFirebaseSocialLogin(
        provider: 'google',
        firebaseUser: userCred.user,
      );
    } catch (e) {
      final msg = e.toString();
      if (!msg.toLowerCase().contains('canceled') && !msg.toLowerCase().contains('cancelled')) {
        AppSnackbar.showError('Google Sign-In failed: $msg');
      }
    } finally {
      isSocialLoading.value = false;
    }
  }

  Future<void> loginWithApple() async {
    if (isSocialLoading.value) return;
    isSocialLoading.value = true;
    try {
      UserCredential userCred;
      String? fallbackName;

      if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS)) {
        final rawNonce = _generateNonce();
        final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();
        final appleCredential = await SignInWithApple.getAppleIDCredential(
          scopes: [
            AppleIDAuthorizationScopes.email,
            AppleIDAuthorizationScopes.fullName,
          ],
          nonce: hashedNonce,
        );
        final oauthCred = OAuthProvider('apple.com').credential(
          idToken: appleCredential.identityToken,
          rawNonce: rawNonce,
          accessToken: appleCredential.authorizationCode,
        );
        userCred = await FirebaseAuth.instance.signInWithCredential(oauthCred);
        final fullName = [
          appleCredential.givenName ?? '',
          appleCredential.familyName ?? '',
        ].where((s) => s.trim().isNotEmpty).join(' ').trim();
        if (fullName.isNotEmpty) fallbackName = fullName;
      } else {
        final appleProvider = AppleAuthProvider()
          ..addScope('email')
          ..addScope('name');
        userCred = await FirebaseAuth.instance.signInWithProvider(appleProvider);
      }

      await _completeFirebaseSocialLogin(
        provider: 'apple',
        firebaseUser: userCred.user,
        fallbackName: fallbackName,
      );
    } catch (e) {
      final msg = e.toString();
      if (!msg.toLowerCase().contains('canceled') && !msg.toLowerCase().contains('cancelled')) {
        AppSnackbar.showError('Apple Sign-In failed: $msg');
      }
    } finally {
      isSocialLoading.value = false;
    }
  }

  Future<void> _completeFirebaseSocialLogin({
    required String provider,
    required User? firebaseUser,
    String? fallbackName,
  }) async {
    if (firebaseUser == null) {
      AppSnackbar.showError('Firebase authentication returned empty user.');
      return;
    }
    final firebaseIdToken = await firebaseUser.getIdToken() ?? '';
    final resolvedName = (firebaseUser.displayName?.trim().isNotEmpty == true)
        ? firebaseUser.displayName!.trim()
        : (fallbackName ?? '');

    final res = await _repo.socialLogin(
      provider: provider,
      idToken: firebaseIdToken,
      email: firebaseUser.email,
      name: resolvedName,
      firebaseUid: firebaseUser.uid,
      photoUrl: firebaseUser.photoURL,
    );

    if (res.success && res.data != null) {
      await _storage.setAuthToken(res.data!.token);
      await _storage.setRefreshToken(res.data!.refreshToken);
      if (res.data!.user != null) {
        Get.find<AuthService>().setUser(res.data!.user!);
      }
      if (Get.isRegistered<NotificationService>()) {
        await Get.find<NotificationService>().refreshAndSyncToken();
      }
      AppSnackbar.showSuccess(
        res.message.isNotEmpty ? res.message : 'Signed in successfully',
      );
      final hasMpin = await _storage.getMpin();
      if (hasMpin == null || hasMpin.isEmpty) {
        Get.offAllNamed(AppRoutes.mpinSetup);
      } else {
        Get.offAllNamed(AppRoutes.home);
      }
    } else {
      AppSnackbar.showError(res.message, title: 'Login Error');
    }
  }

  String _generateNonce([int length = 32]) {
    const charset = '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(length, (_) => charset[random.nextInt(charset.length)]).join();
  }
}

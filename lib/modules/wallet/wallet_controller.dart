import 'package:flutter/material.dart';
import 'package:flutter_cashfree_pg_sdk/api/cferrorresponse/cferrorresponse.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/services/auth_service.dart';
import '../../core/utils/validators.dart';
import '../../data/repositories/wallet_repository.dart';
import '../../data/models/transaction_model.dart';
import '../../shared/widgets/state_view.dart';
import '../home/home_controller.dart';

class WalletController extends GetxController with WidgetsBindingObserver {
  final WalletRepository _repo = Get.find<WalletRepository>();
  Map<String, dynamic>? _pendingCashfreeTopup;

  final Rx<ViewState> viewState = ViewState.loading.obs;
  final RxDouble balance = 2580.00.obs;
  final RxDouble monthlyLimit = 50000.00.obs;
  final RxDouble spentThisMonth = 4280.00.obs;

  final RxList<TransactionModel> transactions = <TransactionModel>[].obs;

  // Add Money Form
  final addAmountController = TextEditingController(text: '500');
  final utrController = TextEditingController();
  final RxMap<String, dynamic> bankDetails = <String, dynamic>{}.obs;
  final RxInt selectedQuickAmount = 500.obs;
  final RxString selectedPaymentMethod = 'UPI (Google Pay / PhonePe)'.obs;
  final RxBool isAddingMoney = false.obs;

  final List<int> quickAmounts = const [100, 500, 1000, 2000];
  final List<String> paymentMethods = const [
    'UPI (Google Pay / PhonePe)',
    'Debit / Credit Card',
    'Net Banking',
  ];

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    fetchWalletData();
    fetchBankDetails();
  }

  Future<void> fetchWalletData() async {
    viewState.value = ViewState.loading;
    try {
      final res = await _repo.getWalletDetails();
      if (res.success && res.data != null) {
        balance.value = res.data!.balance;
        monthlyLimit.value = res.data!.monthlyLimit;
        spentThisMonth.value = res.data!.spentThisMonth;
      }

      final txnRes = await _repo.getWalletTransactions();
      if (txnRes.success && txnRes.data != null) {
        final auth = Get.isRegistered<AuthService>() ? Get.find<AuthService>() : null; final user = auth?.currentUser.value; final currentId = user?.id; final currentPhoneClean = user?.phone.replaceAll(RegExp(r'[^0-9]'), '') ?? ''; final filtered = txnRes.data!.where((t) { if (currentId != null && t.userId != null && t.userId == currentId) return true; if (currentPhoneClean.length >= 10 && t.mobile != null) { final tMob = t.mobile!.replaceAll(RegExp(r'[^0-9]'), ''); if (tMob.length >= 10 && (tMob.endsWith(currentPhoneClean.substring(currentPhoneClean.length - 10)) || currentPhoneClean.endsWith(tMob.substring(tMob.length - 10)))) return true; } return false; }).toList(); transactions.assignAll(filtered);
      }

      viewState.value = transactions.isEmpty ? ViewState.empty : ViewState.success;
    } catch (_) {
      viewState.value = ViewState.success;
    }
  }

  void selectQuickAmount(int amount) {
    selectedQuickAmount.value = amount;
    addAmountController.text = amount.toString();
  }

  Future<void> addMoney() async {
    final amtText = addAmountController.text.trim();
    final validationError = Validators.validateAmount(amtText, min: 10, max: 50000);
    if (validationError != null) {
      Get.snackbar('Validation', validationError, backgroundColor: Colors.orange.shade100);
      return;
    }

    final amt = double.parse(amtText);
    isAddingMoney.value = true;
    try {
      final res = await _repo.addMoney(
        amount: amt,
        paymentMethod: selectedPaymentMethod.value,
      );

      if (res.success) {
        balance.value += amt;
        // Update home dashboard balance too
        if (Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().walletBalance.value = balance.value;
        }

        // Add new top-up record
        transactions.insert(
          0,
          TransactionModel(
            id: 'TXN${DateTime.now().millisecondsSinceEpoch}',
            title: 'Wallet Top-up',
            subtitle: '${selectedPaymentMethod.value} • Just now',
            amount: amt,
            timestamp: DateTime.now(),
            status: 'success',
            category: 'wallet',
          ),
        );

        Get.back();
        Get.snackbar(
          'Money Added!',
          '₹${amt.toStringAsFixed(0)} added to your FlamePay Wallet.',
          backgroundColor: Colors.green.shade100,
          duration: const Duration(seconds: 3),
        );
      } else {
        Get.snackbar('Error', res.message, backgroundColor: Colors.red.shade100);
      }
    } catch (e) {
      Get.snackbar('Error', e.toString(), backgroundColor: Colors.red.shade100);
    } finally {
      isAddingMoney.value = false;
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    addAmountController.dispose();
    utrController.dispose();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed && _pendingCashfreeTopup != null) {
      final ctx = _pendingCashfreeTopup!;
      _pendingCashfreeTopup = null;
      Future.delayed(const Duration(milliseconds: 500), () {
        _verifyCashfreeTopup(
          orderId: ctx['orderId'] as String,
          amount: ctx['amount'] as double,
        );
      });
    }
  }

  Future<void> payWithCashfree() async {
    final amtText = addAmountController.text.trim();
    final validationError = Validators.validateAmount(amtText, min: 10, max: 50000);
    if (validationError != null) {
      Get.snackbar('Validation', validationError, backgroundColor: Colors.orange.shade100);
      return;
    }

    final amt = double.parse(amtText);
    final auth = Get.isRegistered<AuthService>() ? Get.find<AuthService>() : null;
    final phone = auth?.currentUser.value?.phone;

    isAddingMoney.value = true;
    try {
      final orderRes = await _repo.createCashfreeTopupOrder(amount: amt, mobile: phone);
      if (!orderRes.success || orderRes.data == null) {
        Get.snackbar(
          'Payment Initiation Failed',
          orderRes.message.isNotEmpty ? orderRes.message : 'Could not initiate Cashfree payment',
          backgroundColor: Colors.red.shade100,
        );
        return;
      }

      final orderData = orderRes.data!;
      final orderId = (orderData['orderId'] ?? '').toString();
      final paymentSessionId = (orderData['paymentSessionId'] ?? '').toString();
      final checkoutUrl = (orderData['checkoutUrl'] ?? '').toString();
      final envString = (orderData['environment'] ?? 'PROD').toString().toUpperCase();

      if (orderId.isEmpty || paymentSessionId.isEmpty) {
        Get.snackbar('Error', 'Invalid Cashfree order generated', backgroundColor: Colors.red.shade100);
        return;
      }

      final cfGateway = CFPaymentGatewayService();
      cfGateway.setCallback(
        (String verifiedOrderId) {
          _verifyCashfreeTopup(
            orderId: verifiedOrderId.isNotEmpty ? verifiedOrderId : orderId,
            amount: amt,
          );
        },
        (CFErrorResponse error, String failedOrderId) {
          final code = error.getCode() ?? '';
          final msg = error.getMessage() ?? '';
          debugPrint('[Cashfree Wallet SDK Error]: code=$code, msg=$msg');

          if (code == 'installer_package_not_approved' ||
              msg.contains('not a trusted source') ||
              code.contains('installer')) {
            _openCashfreeWebCheckout(checkoutUrl: checkoutUrl, orderId: orderId, amount: amt);
          } else {
            Get.snackbar(
              'Payment Notice',
              msg.isNotEmpty ? msg : 'Payment was cancelled.',
              backgroundColor: Colors.orange.shade100,
            );
          }
        },
      );

      try {
        final cfSession = CFSessionBuilder()
            .setEnvironment(envString == 'PROD' ? CFEnvironment.PRODUCTION : CFEnvironment.SANDBOX)
            .setOrderId(orderId)
            .setPaymentSessionId(paymentSessionId)
            .build();

        final cfPayment = CFWebCheckoutPaymentBuilder()
            .setSession(cfSession)
            .build();

        cfGateway.doPayment(cfPayment);
      } catch (sdkError) {
        await _openCashfreeWebCheckout(checkoutUrl: checkoutUrl, orderId: orderId, amount: amt);
      }
    } catch (e) {
      Get.snackbar('Error', e.toString(), backgroundColor: Colors.red.shade100);
    } finally {
      isAddingMoney.value = false;
    }
  }

  Future<void> _openCashfreeWebCheckout({
    required String checkoutUrl,
    required String orderId,
    required double amount,
  }) async {
    if (checkoutUrl.isEmpty) {
      Get.snackbar('Error', 'Unable to open Cashfree checkout URL.', backgroundColor: Colors.red.shade100);
      return;
    }
    try {
      _pendingCashfreeTopup = {'orderId': orderId, 'amount': amount};
      final uri = Uri.parse(checkoutUrl);
      bool launched = false;
      try {
        launched = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      } catch (_) {}
      if (!launched) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      _pendingCashfreeTopup = null;
      debugPrint('[Cashfree Wallet Web Checkout Error]: $e');
    }
  }

  void _verifyCashfreeTopup({required String orderId, required double amount}) {
    Get.showOverlay(
      asyncFunction: () async {
        try {
          final res = await _repo.verifyCashfreeTopup(orderId: orderId, amount: amount);
          if (res.success && res.data != null) {
            final serverBalance = (res.data!['newBalance'] as num?)?.toDouble();
            balance.value = serverBalance ?? (balance.value + amount);
            if (Get.isRegistered<HomeController>()) {
              final home = Get.find<HomeController>();
              home.walletBalance.value = balance.value;
              home.fetchDashboardData();
            }
            await fetchWalletData();
            Get.back();
            Get.snackbar(
              'Wallet Credited!',
              '₹${amount.toStringAsFixed(0)} added to your FlamePay Wallet via Cashfree.',
              backgroundColor: Colors.green.shade100,
              duration: const Duration(seconds: 4),
            );
          } else {
            Get.snackbar(
              'Payment Status',
              res.message.isNotEmpty ? res.message : 'Payment verification pending.',
              backgroundColor: Colors.orange.shade100,
              duration: const Duration(seconds: 4),
            );
          }
        } catch (e) {
          final errStr = e.toString().replaceAll('Exception: ', '');
          Get.snackbar(
            'Payment Notice',
            errStr.contains('not completed')
                ? 'Payment is not completed yet. Please complete the payment on Cashfree.'
                : errStr,
            backgroundColor: Colors.orange.shade100,
            duration: const Duration(seconds: 4),
          );
        }
      },
      loadingWidget: const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Verifying Cashfree Payment...', style: TextStyle(fontWeight: FontWeight.bold)),
                SizedBox(height: 6),
                Text('Crediting money to your FlamePay Wallet...', style: TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> fetchBankDetails() async {
    try {
      final res = await _repo.getBankDetails();
      if (res.success && res.data != null) {
        bankDetails.assignAll(res.data!);
      }
    } catch (_) {}
  }

  Future<void> openUpiIntent() async {
    final amtText = addAmountController.text.trim();
    final validationError = Validators.validateAmount(amtText, min: 10, max: 50000);
    if (validationError != null) {
      Get.snackbar('Validation', validationError, backgroundColor: Colors.orange.shade100);
      return;
    }

    final upiId = bankDetails['upiId']?.toString() ?? '32823806111@sbi';
    final name = bankDetails['bankingName']?.toString() ?? 'FlamePay Admin';
    final upiUri = Uri.parse(
      'upi://pay?pa=$upiId&pn=${Uri.encodeComponent(name)}&am=$amtText&cu=INR&tn=${Uri.encodeComponent("FlamePay Wallet Topup")}'
    );

    try {
      final launched = await launchUrl(upiUri, mode: LaunchMode.externalApplication);
      if (!launched) {
        Get.snackbar(
          'UPI App',
          'Please select an installed UPI app (GPay/PhonePe/Paytm) or copy UPI ID ($upiId) below.',
          backgroundColor: Colors.blue.shade100,
          duration: const Duration(seconds: 4),
        );
      }
    } catch (_) {
      Get.snackbar(
        'UPI Notice',
        'Could not launch UPI app automatically. You can copy the UPI ID ($upiId) and transfer directly.',
        backgroundColor: Colors.orange.shade100,
        duration: const Duration(seconds: 4),
      );
    }
  }

  Future<void> submitTopupRequest() async {
    final amtText = addAmountController.text.trim();
    final validationError = Validators.validateAmount(amtText, min: 10, max: 50000);
    if (validationError != null) {
      Get.snackbar('Validation', validationError, backgroundColor: Colors.orange.shade100);
      return;
    }

    final utr = utrController.text.trim();
    if (utr.isEmpty || utr.length < 8) {
      Get.snackbar('Validation', 'Please enter valid 12-digit UTR / Reference number after payment', backgroundColor: Colors.orange.shade100);
      return;
    }

    final amt = double.parse(amtText);
    isAddingMoney.value = true;
    try {
      final res = await _repo.requestTopup(
        amount: amt,
        utrNumber: utr,
        paymentMethod: selectedPaymentMethod.value,
      );

      if (res.success) {
        utrController.clear();
        Get.defaultDialog(
          title: 'Deposit Request Submitted',
          titleStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
          content: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                const Icon(Icons.check_circle_outline, color: Colors.green, size: 54),
                const SizedBox(height: 12),
                Text(
                  'Deposit of ₹${amt.toStringAsFixed(0)} is submitted for Admin verification.\n\nOnce verified in SBI account (32823806111), your wallet will be credited.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
          textConfirm: 'OK',
          confirmTextColor: Colors.white,
          buttonColor: Colors.green,
          onConfirm: () {
            Get.back();
            fetchWalletData();
          },
        );
      } else {
        Get.snackbar('Error', res.message, backgroundColor: Colors.red.shade100);
      }
    } catch (e) {
      Get.snackbar('Error', e.toString(), backgroundColor: Colors.red.shade100);
    } finally {
      isAddingMoney.value = false;
    }
  }
}

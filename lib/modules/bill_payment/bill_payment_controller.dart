import 'package:flutter/material.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/api/cferrorresponse/cferrorresponse.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/services/auth_service.dart';
import '../../data/models/operator_model.dart';
import '../../data/models/bill_fetch_model.dart';
import '../../data/mock/mock_recharge_data.dart';
import '../../data/repositories/recharge_repository.dart';
import '../../data/repositories/wallet_repository.dart';
import '../../shared/widgets/payment_success_view.dart';
import '../home/home_controller.dart';

class BillPaymentController extends GetxController with WidgetsBindingObserver {
  final RechargeRepository _repo = Get.find<RechargeRepository>();
  WalletRepository get _walletRepo =>
      Get.isRegistered<WalletRepository>() ? Get.find<WalletRepository>() : Get.put(WalletRepository());
  Map<String, dynamic>? _pendingCashfreeBill;

  final consumerNumberController = TextEditingController();
  final registeredMobileController = TextEditingController();
  final promoCodeController = TextEditingController();
  final customAmountController = TextEditingController();
  final RxDouble customAmount = 0.0.obs;

  final RxString selectedCategory = 'electricity'.obs;
  final Rx<OperatorModel> selectedBiller = MockRechargeData.billers.first.obs;
  final RxMap<String, List<OperatorModel>> liveBillersByCategory = <String, List<OperatorModel>>{}.obs;
  final RxBool isLoadingBillers = false.obs;

  final Rx<BillFetchModel?> fetchedBill = Rx<BillFetchModel?>(null);
  final RxBool isFetchingBill = false.obs;
  final RxBool isPayingBill = false.obs;

  final RxString selectedPaymentMode = 'FlamePay Wallet'.obs;
  final RxString appliedPromo = ''.obs;
  final RxDouble discountAmount = 0.0.obs;

  final List<Map<String, dynamic>> categories = [
    {'id': 'electricity', 'name': 'Electricity', 'icon': Icons.bolt_rounded},
    {'id': 'mobile_postpaid', 'name': 'Postpaid Mobile', 'icon': Icons.phone_android_rounded},
    {'id': 'loan_emi', 'name': 'Loan / EMI', 'icon': Icons.account_balance_rounded},
    {'id': 'insurance_premium', 'name': 'Insurance', 'icon': Icons.health_and_safety_rounded},
    {'id': 'gas_cylinder', 'name': 'Gas Cylinder', 'icon': Icons.propane_tank_rounded},
    {'id': 'municipal_tax', 'name': 'Municipal Tax', 'icon': Icons.account_balance_rounded},
    {'id': 'cable_tv', 'name': 'Cable TV', 'icon': Icons.tv_rounded},
    {'id': 'water', 'name': 'Water', 'icon': Icons.water_drop_rounded},
    {'id': 'gas', 'name': 'Piped Gas', 'icon': Icons.local_fire_department_rounded},
    {'id': 'broadband', 'name': 'Broadband', 'icon': Icons.wifi_rounded},
  ];

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    final args = Get.arguments;
    if (args is Map && args['category'] != null) {
      String cat = args['category'].toString();
      if (cat == 'emi') cat = 'loan_emi';
      if (cat == 'gas_bill') cat = 'gas';
      if (cat == 'water_bill') cat = 'water';
      if (cat == 'broadband_bill') cat = 'broadband';
      if (cat == 'electricity_bill') cat = 'electricity';
      selectedCategory.value = cat;
    }
    updateBillerForCategory();
    fetchLiveBillers(selectedCategory.value);
  }

  void onSelectCategory(String catId) {
    selectedCategory.value = catId;
    updateBillerForCategory();
    fetchedBill.value = null;
    fetchLiveBillers(catId);
  }

  Future<void> fetchLiveBillers(String catId) async {
    isLoadingBillers.value = true;
    try {
      final res = await _repo.getBillOperators(catId);
      if (res.success && res.data != null && res.data!.isNotEmpty) {
        liveBillersByCategory[catId] = res.data!;
        if (selectedCategory.value == catId) {
          final currentId = selectedBiller.value.id;
          final stillExists = res.data!.any((b) => b.id == currentId);
          if (!stillExists) {
            selectedBiller.value = res.data!.first;
          }
        }
      }
    } catch (_) {
    } finally {
      isLoadingBillers.value = false;
    }
  }

  void updateBillerForCategory() {
    final list = billersForCategory;
    if (list.isNotEmpty) {
      selectedBiller.value = list.first;
    }
  }

  List<OperatorModel> get billersForCategory {
    final cat = selectedCategory.value;
    final live = liveBillersByCategory[cat];
    if (live != null && live.isNotEmpty) {
      return live;
    }
    return MockRechargeData.billers.where((b) {
      if (cat == 'loan_emi' || cat == 'emi') {
        return b.type == 'loan_emi' || b.type == 'emi';
      }
      return b.type == cat;
    }).toList();
  }

  String get consumerFieldLabel {
    switch (selectedCategory.value) {
      case 'mobile_postpaid':
        return 'Postpaid Mobile Number';
      case 'loan_emi':
      case 'emi':
        return 'Loan Account Number';
      case 'insurance_premium':
        return 'Policy Number';
      case 'gas_cylinder':
        return 'LPG ID / Consumer Number';
      case 'municipal_tax':
        return 'Property Assessment / Khata Number';
      case 'cable_tv':
        return 'Smart Card / Set-Top Box ID';
      case 'water':
        return 'Water Consumer ID / K-Number';
      case 'gas':
        return 'BP Number / Consumer Number';
      case 'broadband':
        return 'Broadband Account / User ID';
      default:
        return 'Consumer Number / CA Number';
    }
  }

  String get consumerFieldHint {
    switch (selectedCategory.value) {
      case 'mobile_postpaid':
        return 'Enter 10-digit Postpaid Mobile Number';
      case 'loan_emi':
      case 'emi':
        return 'Enter Loan Account / Agreement ID';
      case 'insurance_premium':
        return 'Enter Policy Number (e.g. 098765432)';
      case 'gas_cylinder':
        return 'Enter 17-digit LPG ID or Consumer No.';
      case 'municipal_tax':
        return 'Enter Property Assessment Number';
      case 'cable_tv':
        return 'Enter Set-Top Box Smart Card Number';
      case 'water':
        return 'Enter Water Connection Number';
      case 'gas':
        return 'Enter Piped Gas Consumer Number';
      case 'broadband':
        return 'Enter Broadband Account Number';
      default:
        return 'Enter 10-digit Consumer Number';
    }
  }

  String get billerSelectorTitle {
    switch (selectedCategory.value) {
      case 'mobile_postpaid':
        return 'Select Postpaid Operator';
      case 'loan_emi':
      case 'emi':
        return 'Select Loan Provider / Bank';
      case 'insurance_premium':
        return 'Select Insurance Company';
      case 'gas_cylinder':
        return 'Select Gas Cylinder Provider';
      case 'municipal_tax':
        return 'Select Municipal Corporation';
      case 'cable_tv':
        return 'Select Cable TV Operator';
      case 'water':
        return 'Select Water Board';
      case 'gas':
        return 'Select Piped Gas Supplier';
      case 'broadband':
        return 'Select Broadband Provider';
      default:
        return 'Select Electricity Board / Biller';
    }
  }

  Future<void> fetchBill() async {
    final consumerNum = consumerNumberController.text.trim();
    if (consumerNum.isEmpty) {
      Get.snackbar('Validation', 'Please enter $consumerFieldLabel', backgroundColor: Colors.orange.shade100);
      return;
    }

    isFetchingBill.value = true;
    try {
      final mobileDigits = registeredMobileController.text.replaceAll(RegExp(r'[^0-9]'), '');
      final customMobile = (selectedCategory.value == 'loan_emi' || selectedCategory.value == 'emi') && mobileDigits.length >= 10
          ? mobileDigits.substring(mobileDigits.length - 10)
          : null;
      final res = await _repo.fetchBill(
        selectedBiller.value.id,
        consumerNum,
        mobile: customMobile,
      );
      if (res.success && res.data != null) {
        customAmountController.clear();
        customAmount.value = 0.0;
        fetchedBill.value = res.data;
      } else {
        Get.snackbar('Error', res.message, backgroundColor: Colors.red.shade100);
      }
    } catch (e) {
      Get.snackbar('Error', e.toString(), backgroundColor: Colors.red.shade100);
    } finally {
      isFetchingBill.value = false;
    }
  }

  void applyPromo(String code) {
    if (code.toUpperCase() == 'POW50') {
      appliedPromo.value = 'POW50';
      discountAmount.value = 50.0;
      Get.snackbar('Success', 'Promo POW50 applied! ₹50 Discount', backgroundColor: Colors.green.shade100);
    } else {
      Get.snackbar('Invalid Promo', 'Please enter a valid coupon code', backgroundColor: Colors.orange.shade100);
    }
  }

  void removePromo() {
    appliedPromo.value = '';
    discountAmount.value = 0.0;
  }

  double get finalPayableAmount {
    if (fetchedBill.value == null) return 0.0;
    final baseAmt = fetchedBill.value!.billAmount > 0
        ? fetchedBill.value!.billAmount
        : customAmount.value;
    final total = baseAmt - discountAmount.value;
    return total > 0 ? total : 0.0;
  }

  double get currentWalletBalance {
    if (Get.isRegistered<HomeController>()) {
      return Get.find<HomeController>().walletBalance.value;
    }
    if (Get.isRegistered<AuthService>()) {
      return Get.find<AuthService>().currentUser.value?.walletBalance ?? 0.0;
    }
    return 0.0;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed && _pendingCashfreeBill != null) {
      final ctx = _pendingCashfreeBill!;
      _pendingCashfreeBill = null;
      Future.delayed(const Duration(milliseconds: 500), () {
        _verifyCashfreeAndPayBill(
          orderId: ctx['orderId'] as String,
          amount: ctx['amount'] as double,
        );
      });
    }
  }

  Future<void> payBill() async {
    if (fetchedBill.value == null) return;
    if (finalPayableAmount < 10) {
      Get.snackbar('Amount Required', 'Please enter a valid bill amount (minimum ₹10)', backgroundColor: Colors.orange.shade100);
      return;
    }

    if (selectedPaymentMode.value == 'Cashfree UPI') {
      await _payBillWithCashfree(finalPayableAmount);
      return;
    }

    await _executeBillPayment();
  }

  Future<void> _payBillWithCashfree(double amt) async {
    final auth = Get.isRegistered<AuthService>() ? Get.find<AuthService>() : null;
    final phone = auth?.currentUser.value?.phone;

    isPayingBill.value = true;
    try {
      final orderRes = await _walletRepo.createCashfreeTopupOrder(amount: amt, mobile: phone);
      if (!orderRes.success || orderRes.data == null) {
        Get.snackbar(
          'Payment Initiation Failed',
          orderRes.message.isNotEmpty ? orderRes.message : 'Could not initiate Cashfree UPI payment',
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
          _verifyCashfreeAndPayBill(
            orderId: verifiedOrderId.isNotEmpty ? verifiedOrderId : orderId,
            amount: amt,
          );
        },
        (CFErrorResponse error, String failedOrderId) {
          final code = error.getCode() ?? '';
          final msg = error.getMessage() ?? '';
          if (code == 'installer_package_not_approved' ||
              msg.contains('not a trusted source') ||
              code.contains('installer')) {
            _openCashfreeWebCheckout(checkoutUrl: checkoutUrl, orderId: orderId, amount: amt);
          } else {
            Get.snackbar(
              'Payment Notice',
              msg.isNotEmpty ? msg : 'UPI payment was cancelled.',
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
        final cfPayment = CFWebCheckoutPaymentBuilder().setSession(cfSession).build();
        cfGateway.doPayment(cfPayment);
      } catch (_) {
        await _openCashfreeWebCheckout(checkoutUrl: checkoutUrl, orderId: orderId, amount: amt);
      }
    } catch (e) {
      Get.snackbar('Error', e.toString(), backgroundColor: Colors.red.shade100);
    } finally {
      isPayingBill.value = false;
    }
  }

  Future<void> _openCashfreeWebCheckout({
    required String checkoutUrl,
    required String orderId,
    required double amount,
  }) async {
    if (checkoutUrl.isEmpty) {
      Get.snackbar('Error', 'Unable to open Cashfree UPI checkout URL.', backgroundColor: Colors.red.shade100);
      return;
    }
    try {
      _pendingCashfreeBill = {'orderId': orderId, 'amount': amount};
      final uri = Uri.parse(checkoutUrl);
      bool launched = false;
      try {
        launched = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      } catch (_) {}
      if (!launched) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      _pendingCashfreeBill = null;
    }
  }

  Future<void> _verifyCashfreeAndPayBill({required String orderId, required double amount}) async {
    isPayingBill.value = true;
    try {
      final res = await _walletRepo.verifyCashfreeTopup(orderId: orderId, amount: amount);
      if (res.success && res.data != null) {
        final serverBalance = (res.data!['newBalance'] as num?)?.toDouble();
        if (serverBalance != null && Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().walletBalance.value = serverBalance;
        }
        await _executeBillPayment();
      } else {
        Get.snackbar(
          'Payment Verification Failed',
          res.message.isNotEmpty ? res.message : 'Cashfree payment is not completed yet.',
          backgroundColor: Colors.orange.shade100,
        );
      }
    } catch (e) {
      Get.snackbar('Error', e.toString(), backgroundColor: Colors.red.shade100);
    } finally {
      isPayingBill.value = false;
    }
  }

  Future<void> _executeBillPayment() async {
    isPayingBill.value = true;
    try {
      final res = await _repo.processBillPayment(
        billerId: selectedBiller.value.name,
        consumerNumber: consumerNumberController.text.trim(),
        amount: finalPayableAmount,
        paymentMode: 'FlamePay Wallet',
        promoCode: appliedPromo.value.isNotEmpty ? appliedPromo.value : null,
      );

      if (res.success && res.data != null) {
        if (Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().fetchDashboardData();
        }
        Get.off(() => PaymentSuccessView(result: res.data!));
      } else {
        Get.snackbar('Error', res.message, backgroundColor: Colors.red.shade100);
      }
    } catch (e) {
      Get.snackbar('Error', e.toString(), backgroundColor: Colors.red.shade100);
    } finally {
      isPayingBill.value = false;
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    consumerNumberController.dispose();
    registeredMobileController.dispose();
    promoCodeController.dispose();
    customAmountController.dispose();
    super.onClose();
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/network/api_client.dart';
import '../../data/models/payment_result_model.dart';
import '../../shared/widgets/confirm_bottom_sheet.dart';
import '../../shared/widgets/payment_success_view.dart';
import '../home/home_controller.dart';

class FastagBankItem {
  final String id;
  final String shortName;
  final String fullName;
  final String cyrusOp;
  final Color badgeColor;
  final String badgeText;

  const FastagBankItem({
    required this.id,
    required this.shortName,
    required this.fullName,
    required this.cyrusOp,
    required this.badgeColor,
    required this.badgeText,
  });
}

class FastagController extends GetxController {
  final ApiClient _api = ApiClient.instance;

  final vehicleController = TextEditingController();
  final amountController = TextEditingController();

  final RxBool isFetching = false.obs;
  final RxBool isRecharging = false.obs;
  final RxBool hasFetchedTag = false.obs;
  final Rx<FastagBankItem?> selectedBank = Rx<FastagBankItem?>(null);

  // Fetched tag details
  final RxString ownerName = 'Vehicle Owner'.obs;
  final RxDouble tagBalance = 0.0.obs;
  final RxDouble maxRecharge = 10000.0.obs;
  final RxString tagStatus = 'Active'.obs;
  final RxDouble enteredAmount = 0.0.obs;

  final List<int> quickAmounts = const [200, 500, 1000];

  final List<FastagBankItem> popularBanks = const [
    FastagBankItem(
      id: 'idfc_fastag',
      shortName: 'IDFC First\nBank',
      fullName: 'IDFC First Bank FASTag',
      cyrusOp: 'IDFCFAST',
      badgeColor: Color(0xFF9E1B32),
      badgeText: 'IDFC',
    ),
    FastagBankItem(
      id: 'icici_fastag',
      shortName: 'ICICI Bank',
      fullName: 'ICICI Bank FASTag',
      cyrusOp: 'ICICIFAST',
      badgeColor: Color(0xFFE06319),
      badgeText: 'ICICI',
    ),
    FastagBankItem(
      id: 'hdfc_fastag',
      shortName: 'HDFC Bank',
      fullName: 'HDFC Bank FASTag',
      cyrusOp: 'HDFCFAST',
      badgeColor: Color(0xFF004C8F),
      badgeText: 'HDFC',
    ),
    FastagBankItem(
      id: 'bajaj_fastag',
      shortName: 'Bajaj Pay',
      fullName: 'Bajaj Pay FASTag',
      cyrusOp: 'BAJAJFAST',
      badgeColor: Color(0xFF0066B2),
      badgeText: 'B',
    ),
    FastagBankItem(
      id: 'sbi_fastag',
      shortName: 'SBI - State\nBank of India',
      fullName: 'SBI - State Bank of India FASTag',
      cyrusOp: 'SBIFAST',
      badgeColor: Color(0xFF1F9CE2),
      badgeText: 'SBI',
    ),
    FastagBankItem(
      id: 'airtel_fastag',
      shortName: 'Airtel\nPayments...',
      fullName: 'Airtel Payments Bank FASTag',
      cyrusOp: 'AIRTELFAST',
      badgeColor: Color(0xFFE40000),
      badgeText: 'airtel',
    ),
    FastagBankItem(
      id: 'axis_fastag',
      shortName: 'Axis Bank',
      fullName: 'Axis Bank FASTag',
      cyrusOp: 'AXISFAST',
      badgeColor: Color(0xFF97144D),
      badgeText: 'AXIS',
    ),
  ];

  final List<FastagBankItem> extraBanks = const [
    FastagBankItem(
      id: 'kotak_fastag',
      shortName: 'Kotak\nMahindra',
      fullName: 'Kotak Mahindra Bank FASTag',
      cyrusOp: 'KOTAKFAST',
      badgeColor: Color(0xFFED1C24),
      badgeText: 'KOTAK',
    ),
    FastagBankItem(
      id: 'indusind_fastag',
      shortName: 'IndusInd\nBank',
      fullName: 'IndusInd Bank FASTag',
      cyrusOp: 'INDUSFAST',
      badgeColor: Color(0xFF8C1D40),
      badgeText: 'INDUS',
    ),
    FastagBankItem(
      id: 'paytm_fastag',
      shortName: 'Paytm\nBank',
      fullName: 'Paytm Payments Bank FASTag',
      cyrusOp: 'PAYTMFAST',
      badgeColor: Color(0xFF00BAF2),
      badgeText: 'Paytm',
    ),
    FastagBankItem(
      id: 'nhai_fastag',
      shortName: 'IHMCL /\nNHAI',
      fullName: 'IHMCL / NHAI FASTag',
      cyrusOp: 'NHAIFAST',
      badgeColor: Color(0xFF1E3A8A),
      badgeText: 'NHAI',
    ),
  ];

  @override
  void onInit() {
    super.onInit();
    amountController.addListener(() {
      enteredAmount.value = double.tryParse(amountController.text.trim()) ?? 0.0;
    });
  }

  @override
  void onClose() {
    vehicleController.dispose();
    amountController.dispose();
    super.onClose();
  }

  void selectBank(FastagBankItem bank) {
    selectedBank.value = bank;
  }

  void selectQuickAmount(int amt) {
    amountController.text = amt.toString();
    enteredAmount.value = amt.toDouble();
  }

  void resetToBankSelection() {
    hasFetchedTag.value = false;
    amountController.clear();
    enteredAmount.value = 0.0;
  }

  Future<void> fetchTagDetails() async {
    final vehicle = vehicleController.text.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (vehicle.length < 6) {
      Get.snackbar(
        'Invalid Vehicle Number',
        'Please enter a valid Vehicle Registration Number (e.g. DL1RTC3277)',
        backgroundColor: Colors.orange.shade100,
      );
      return;
    }

    final bank = selectedBank.value ?? popularBanks[5]; // Default Airtel Payments Bank if auto-detect
    selectedBank.value = bank;

    isFetching.value = true;
    try {
      final res = await _api.post<Map<String, dynamic>>(
        '/fastag/fetch',
        data: {
          'vehicleNumber': vehicle,
          'bankId': bank.id,
          'operator': bank.cyrusOp,
        },
        fromJson: (json) => Map<String, dynamic>.from(json as Map),
      );

      if (res.success && res.data != null) {
        final d = res.data!;
        ownerName.value = (d['ownerName'] ?? 'Vehicle Owner').toString();
        tagBalance.value = (d['balance'] as num?)?.toDouble() ?? 0.0;
        maxRecharge.value = (d['maxRecharge'] as num?)?.toDouble() ?? 10000.0;
        tagStatus.value = (d['tagStatus'] ?? 'Active').toString();
        vehicleController.text = vehicle;
        hasFetchedTag.value = true;
      } else {
        Get.snackbar(
          'FASTag Notice',
          res.message.isNotEmpty ? res.message : 'Could not fetch FASTag details.',
          backgroundColor: Colors.orange.shade100,
        );
      }
    } catch (e) {
      Get.snackbar('Error', 'Unable to fetch FASTag details: $e', backgroundColor: Colors.red.shade100);
    } finally {
      isFetching.value = false;
    }
  }

  void confirmRecharge() {
    final amt = double.tryParse(amountController.text.trim()) ?? 0.0;
    if (amt < 100) {
      Get.snackbar('Minimum Amount', 'Minimum amount allowed is ₹100', backgroundColor: Colors.orange.shade100);
      return;
    }

    final bank = selectedBank.value ?? popularBanks[5];
    final vehicle = vehicleController.text.trim().toUpperCase();
    final walletBal = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>().walletBalance.value
        : 0.0;

    Get.bottomSheet(
      ConfirmBottomSheet(
        title: 'Confirm FASTag Recharge',
        amount: amt,
        walletBalance: walletBal,
        details: {
          'Vehicle Number': vehicle,
          'FASTag Bank': bank.fullName,
          'Owner Name': ownerName.value,
        },
        onConfirmPayment: (mode) {
          Get.back();
          _executeFastagRecharge(
            vehicle: vehicle,
            bank: bank,
            amount: amt,
            paymentMode: mode,
          );
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  Future<void> _executeFastagRecharge({
    required String vehicle,
    required FastagBankItem bank,
    required double amount,
    required String paymentMode,
  }) async {
    isRecharging.value = true;
    try {
      final res = await _api.post<PaymentResultModel>(
        '/fastag/recharge',
        data: {
          'vehicleNumber': vehicle,
          'bankId': bank.id,
          'bankName': bank.fullName,
          'amount': amount,
          'paymentMode': paymentMode,
        },
        fromJson: (json) => PaymentResultModel.fromJson(Map<String, dynamic>.from(json as Map)),
      );

      if (res.success && res.data != null) {
        if (Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().fetchDashboardData();
        }
        Get.off(() => PaymentSuccessView(result: res.data!));
      } else {
        Get.snackbar(
          'Recharge Failed',
          res.message.isNotEmpty ? res.message : 'FASTag recharge failed.',
          backgroundColor: Colors.red.shade100,
        );
      }
    } catch (e) {
      Get.snackbar('Error', e.toString(), backgroundColor: Colors.red.shade100);
    } finally {
      isRecharging.value = false;
    }
  }
}

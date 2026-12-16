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
  final RxBool hasWalletBalance = true.obs;
  final RxDouble dueAmount = 0.0.obs;
  final RxDouble maxRecharge = 10000.0.obs;
  final RxString tagStatus = 'Active'.obs;
  final RxBool isVerifiedTag = false.obs;
  final RxString fetchMessage = ''.obs;
  final RxDouble enteredAmount = 0.0.obs;

  final List<int> quickAmounts = const [200, 500, 1000];

  final List<FastagBankItem> popularBanks = const [
    FastagBankItem(
      id: 'idfc_fastag',
      shortName: 'IDFC First\nBank',
      fullName: 'IDFC FIRST Bank - FasTag',
      cyrusOp: 'IFB-F',
      badgeColor: Color(0xFF9E1B32),
      badgeText: 'IDFC',
    ),
    FastagBankItem(
      id: 'icici_fastag',
      shortName: 'ICICI Bank',
      fullName: 'ICICI Bank Fastag',
      cyrusOp: 'IND11008',
      badgeColor: Color(0xFFE06319),
      badgeText: 'ICICI',
    ),
    FastagBankItem(
      id: 'hdfc_fastag',
      shortName: 'HDFC Bank',
      fullName: 'HDFC Bank - Fastag',
      cyrusOp: 'HB-F',
      badgeColor: Color(0xFF004C8F),
      badgeText: 'HDFC',
    ),
    FastagBankItem(
      id: 'kotak_fastag',
      shortName: 'Kotak\nMahindra',
      fullName: 'Kotak Mahindra Bank - Fastag',
      cyrusOp: 'KMB-F',
      badgeColor: Color(0xFFED1C24),
      badgeText: 'KOTAK',
    ),
    FastagBankItem(
      id: 'bob_fastag',
      shortName: 'Bank of\nBaroda',
      fullName: 'Bank of Baroda - Fastag',
      cyrusOp: 'BOBFSTG',
      badgeColor: Color(0xFFF26522),
      badgeText: 'BOB',
    ),
    FastagBankItem(
      id: 'airtel_fastag',
      shortName: 'Airtel\nPayments...',
      fullName: 'Airtel Payments Bank NETC FASTag',
      cyrusOp: 'APBFT',
      badgeColor: Color(0xFFE40000),
      badgeText: 'airtel',
    ),
    FastagBankItem(
      id: 'axis_fastag',
      shortName: 'Axis Bank',
      fullName: 'Axis Bank FASTag',
      cyrusOp: 'AXISFT',
      badgeColor: Color(0xFF97144D),
      badgeText: 'AXIS',
    ),
  ];

  final List<FastagBankItem> extraBanks = const [
    FastagBankItem(
      id: 'indusind_fastag',
      shortName: 'IndusInd\nBank',
      fullName: 'IndusInd Bank FASTag',
      cyrusOp: 'INDUSFT',
      badgeColor: Color(0xFF8C1D40),
      badgeText: 'INDUS',
    ),
    FastagBankItem(
      id: 'paytm_fastag',
      shortName: 'Paytm\nBank',
      fullName: 'Paytm Payments Bank FASTag',
      cyrusOp: 'PAYTMFT',
      badgeColor: Color(0xFF00BAF2),
      badgeText: 'Paytm',
    ),
    FastagBankItem(
      id: 'ihmcl_fastag',
      shortName: 'IHMCL /\nNHAI',
      fullName: 'Indian Highways Management Company',
      cyrusOp: 'AFT',
      badgeColor: Color(0xFF1E3A8A),
      badgeText: 'IHMCL',
    ),
    FastagBankItem(
      id: 'equitas_fastag',
      shortName: 'Equitas\nBank',
      fullName: 'Equitas FASTag Recharge',
      cyrusOp: 'EFR',
      badgeColor: Color(0xFF0D47A1),
      badgeText: 'EFR',
    ),
    FastagBankItem(
      id: 'federal_fastag',
      shortName: 'Federal\nBank',
      fullName: 'Federal Bank - FASTag',
      cyrusOp: 'IND11007',
      badgeColor: Color(0xFF004B87),
      badgeText: 'FED',
    ),
    FastagBankItem(
      id: 'idbi_fastag',
      shortName: 'IDBI Bank',
      fullName: 'IDBI Bank Fastag',
      cyrusOp: 'IDBIFT',
      badgeColor: Color(0xFF007A5E),
      badgeText: 'IDBI',
    ),
    FastagBankItem(
      id: 'iob_fastag',
      shortName: 'IOB Bank',
      fullName: 'IOB Fastag',
      cyrusOp: 'IOBFT',
      badgeColor: Color(0xFF005B96),
      badgeText: 'IOB',
    ),
    FastagBankItem(
      id: 'uco_fastag',
      shortName: 'UCO Bank',
      fullName: 'UCO Bank Fastag',
      cyrusOp: 'UCOBFT',
      badgeColor: Color(0xFF0284C7),
      badgeText: 'UCO',
    ),
    FastagBankItem(
      id: 'karnataka_fastag',
      shortName: 'Karnataka\nBank',
      fullName: 'Karnataka Bank Fastag',
      cyrusOp: 'IND10937',
      badgeColor: Color(0xFF7C2D12),
      badgeText: 'KBL',
    ),
    FastagBankItem(
      id: 'sbi_fastag',
      shortName: 'SBI\nFASTag',
      fullName: 'State Bank of India - NETC FASTag',
      cyrusOp: 'IND11011',
      badgeColor: Color(0xFF1D4ED8),
      badgeText: 'SBI',
    ),
    FastagBankItem(
      id: 'jk_fastag',
      shortName: 'J&K Bank',
      fullName: 'Jammu and Kashmir Bank Fastag',
      cyrusOp: 'JaKBF',
      badgeColor: Color(0xFF047857),
      badgeText: 'JKB',
    ),
    FastagBankItem(
      id: 'canara_fastag',
      shortName: 'Canara\nBank',
      fullName: 'Canara Bank Fastag',
      cyrusOp: 'IND11400',
      badgeColor: Color(0xFF0369A1),
      badgeText: 'CNRB',
    ),
    FastagBankItem(
      id: 'au_fastag',
      shortName: 'AU Bank',
      fullName: 'AU Bank Fastag',
      cyrusOp: 'IND11421',
      badgeColor: Color(0xFF7E22CE),
      badgeText: 'AU',
    ),
    FastagBankItem(
      id: 'yes_fastag',
      shortName: 'Yes Bank',
      fullName: 'Yes Bank FASTag',
      cyrusOp: 'IND12340',
      badgeColor: Color(0xFF1E3A8A),
      badgeText: 'YES',
    ),
    FastagBankItem(
      id: 'bajaj_fastag',
      shortName: 'Bajaj Pay',
      fullName: 'Bajaj Pay FASTag',
      cyrusOp: 'IND12276',
      badgeColor: Color(0xFF0284C7),
      badgeText: 'BAJAJ',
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

    final bank = selectedBank.value;

    isFetching.value = true;
    try {
      final res = await _api.post<Map<String, dynamic>>(
        '/fastag/fetch',
        data: {
          'vehicleNumber': vehicle,
          if (bank != null) 'bankId': bank.id,
          if (bank != null) 'operator': bank.cyrusOp,
          if (bank == null) 'autoDetect': true,
        },
        fromJson: (json) => Map<String, dynamic>.from(json as Map),
      );

      if (res.success && res.data != null) {
        final d = res.data!;
        final returnedOp = (d['cyrusOp'] ?? '').toString();
        final returnedBankId = (d['bankId'] ?? '').toString();
        final allBanks = [...popularBanks, ...extraBanks];
        final matchedBank = allBanks.firstWhereOrNull(
          (b) => b.cyrusOp == returnedOp || b.id == returnedBankId,
        );
        if (matchedBank != null) {
          selectedBank.value = matchedBank;
        } else {
          final resolvedName = (d['bankName'] ?? 'FASTag Bank').toString();
          selectedBank.value = FastagBankItem(
            id: returnedBankId.isNotEmpty ? returnedBankId : 'fastag_bank',
            shortName: resolvedName,
            fullName: resolvedName,
            cyrusOp: returnedOp.isNotEmpty ? returnedOp : 'APBFT',
            badgeColor: const Color(0xFF1D4ED8),
            badgeText: resolvedName.split(' ').first.toUpperCase(),
          );
        }
        ownerName.value = (d['ownerName'] ?? 'Vehicle Owner').toString();
        tagBalance.value = (d['balance'] as num?)?.toDouble() ?? 0.0;
        hasWalletBalance.value = d['hasWalletBalance'] == true;
        dueAmount.value = (d['dueAmount'] as num?)?.toDouble() ?? 0.0;
        maxRecharge.value = (d['maxRecharge'] as num?)?.toDouble() ?? 10000.0;
        tagStatus.value = (d['tagStatus'] ?? 'Active').toString();
        isVerifiedTag.value = d['isVerified'] == true;
        fetchMessage.value = (d['fetchMessage'] ?? '').toString();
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
        onConfirmPayment: (mode) async {
          await _executeFastagRecharge(
            vehicle: vehicle,
            bank: bank,
            amount: amt,
            paymentMode: mode,
          );
        },
      ),
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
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
          'operator': bank.cyrusOp,
          'amount': amount,
          'paymentMode': paymentMode,
        },
        fromJson: (json) => PaymentResultModel.fromJson(Map<String, dynamic>.from(json as Map)),
      );

      if (res.success && res.data != null) {
        if (Get.isBottomSheetOpen ?? false) Get.back();
        if (Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().fetchDashboardData();
        }
        Get.off(() => PaymentSuccessView(result: res.data!));
      } else {
        if (Get.isBottomSheetOpen ?? false) Get.back();
        Get.snackbar(
          'Recharge Failed',
          res.message.isNotEmpty ? res.message : 'FASTag recharge failed.',
          backgroundColor: Colors.red.shade100,
        );
      }
    } catch (e) {
      if (Get.isBottomSheetOpen ?? false) Get.back();
      Get.snackbar('Error', e.toString(), backgroundColor: Colors.red.shade100);
    } finally {
      isRecharging.value = false;
    }
  }
}

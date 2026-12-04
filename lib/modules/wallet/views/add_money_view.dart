import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/blue_header_scaffold.dart';
import '../../../shared/widgets/app_button.dart';
import '../wallet_controller.dart';

class AddMoneyView extends GetView<WalletController> {
  const AddMoneyView({super.key});

  void _copy(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    Get.snackbar(
      'Copied to Clipboard',
      '$label: $text',
      backgroundColor: Colors.green.shade100,
      colorText: Colors.green.shade900,
      duration: const Duration(seconds: 2),
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlueHeaderScaffold(
      title: 'Add Money to Wallet',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter Amount to Add',
              style: AppTypography.title.copyWith(color: AppColors.navyText),
            ),
            const SizedBox(height: 10),

            // Big Amount Input Box
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primaryBlue, width: 2),
                boxShadow: const [AppColors.cardShadow],
              ),
              child: Row(
                children: [
                  Text(
                    '₹',
                    style: AppTypography.display.copyWith(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: controller.addAmountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: AppTypography.display.copyWith(
                        color: AppColors.navyText,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: const InputDecoration(
                        hintText: '0',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Quick Chips (+₹100, +₹500, +₹1,000, +₹2,000)
            Wrap(
              spacing: 8,
              children: controller.quickAmounts.map((amt) {
                return Obx(() {
                  final isSelected = controller.selectedQuickAmount.value == amt;
                  return ChoiceChip(
                    label: Text('+ ₹$amt'),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) controller.selectQuickAmount(amt);
                    },
                    selectedColor: AppColors.primaryBlue,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.navyText,
                      fontWeight: FontWeight.w600,
                    ),
                    backgroundColor: AppColors.tintBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  );
                });
              }).toList(),
            ),

            const SizedBox(height: 20),

            // Primary Cashfree UPI Wallet Top-up Button
            Obx(() => AppButton(
                  text: 'Add Money via Cashfree UPI (Instant Credit)',
                  type: ButtonType.orangePrimary,
                  height: 54,
                  isLoading: controller.isAddingMoney.value,
                  onPressed: controller.payWithCashfree,
                )),

            const SizedBox(height: 8),
            const Center(
              child: Text(
                '100% Secure • Instant verification & credit via Cashfree Gateway',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),

            const SizedBox(height: 20),

            // Optional Manual Bank / UTR Deposit Fallback
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                leading: const Icon(Icons.account_balance, color: AppColors.primaryBlue),
                title: Text(
                  'Manual Bank / UPI Transfer (UTR Approval)',
                  style: AppTypography.bodyBold.copyWith(color: AppColors.navyText, fontSize: 14),
                ),
                subtitle: const Text(
                  'Use only if paying via NEFT/IMPS or direct SBI transfer',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
                children: [
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: controller.openUpiIntent,
                    icon: const Icon(Icons.touch_app_rounded, color: Colors.white, size: 20),
                    label: const Text(
                      'Open UPI App Directly (SBI UPI)',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      minimumSize: const Size(double.infinity, 46),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Obx(() {
                    final b = controller.bankDetails;
                    final bName = b['bankingName']?.toString() ?? 'FlamePay Payments';
                    final bank = b['bankName']?.toString() ?? 'State Bank of India (SBI)';
                    final acc = b['accountNumber']?.toString() ?? '32823806111';
                    final ifsc = b['ifsc']?.toString() ?? 'SBIN0013209';
                    final upi = b['upiId']?.toString() ?? '32823806111@sbi';

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.blue.shade900, const Color(0xFF1E3A8A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDetailRow('Beneficiary Name', bName, false),
                          const SizedBox(height: 8),
                          _buildDetailRow('Bank Name', bank, false),
                          const SizedBox(height: 8),
                          _buildDetailRow('Account Number', acc, true),
                          const SizedBox(height: 8),
                          _buildDetailRow('IFSC Code', ifsc, true),
                          const SizedBox(height: 8),
                          _buildDetailRow('UPI ID', upi, true),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.tintBlue.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: TextField(
                      controller: controller.utrController,
                      keyboardType: TextInputType.text,
                      decoration: const InputDecoration(
                        hintText: 'Enter 12-Digit UTR / Reference No.',
                        hintStyle: TextStyle(color: Colors.grey, fontSize: 13),
                        border: InputBorder.none,
                        prefixIcon: Icon(Icons.receipt_long, color: AppColors.primaryBlue),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Obx(() => AppButton(
                        text: 'Submit UTR for Admin Approval',
                        type: ButtonType.primary,
                        height: 48,
                        isLoading: controller.isAddingMoney.value,
                        onPressed: controller.submitTopupRequest,
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, bool copyable) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(color: Colors.blue.shade200, fontSize: 11),
            ),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        if (copyable)
          IconButton(
            icon: const Icon(Icons.copy, color: Colors.amber, size: 18),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: () => _copy(value, label),
            tooltip: 'Copy $label',
          ),
      ],
    );
  }
}

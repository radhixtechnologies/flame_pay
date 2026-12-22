import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/blue_header_scaffold.dart';
import '../../../shared/widgets/bill_details_card.dart';
import '../../../shared/widgets/operator_selector_sheet.dart';
import '../bill_payment_controller.dart';

class BillPaymentView extends GetView<BillPaymentController> {
  const BillPaymentView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlueHeaderScaffold(
      title: 'Pay Utility Bills',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category Chips Row
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: controller.categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = controller.categories[index];
                  final catId = cat['id'] as String;
                  return Obx(() {
                    final isSelected = controller.selectedCategory.value == catId;
                    return ChoiceChip(
                      avatar: Icon(cat['icon'] as IconData, size: 16, color: isSelected ? Colors.white : AppColors.primaryBlue),
                      label: Text(cat['name'] as String),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) controller.onSelectCategory(catId);
                      },
                      selectedColor: AppColors.primaryBlue,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColors.navyText,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        fontSize: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isSelected ? AppColors.primaryBlue : AppColors.border,
                        ),
                      ),
                    );
                  });
                },
              ),
            ),

            const SizedBox(height: 20),

            // Select Biller
            Obx(() => Text(controller.billerSelectorTitle, style: AppTypography.caption.copyWith(fontWeight: FontWeight.bold))),
            const SizedBox(height: 8),
            Obx(() => InkWell(
                  onTap: () {
                    OperatorSelectorSheet.show(
                      context: context,
                      operators: controller.billersForCategory,
                      selectedOperator: controller.selectedBiller.value,
                      title: controller.billerSelectorTitle,
                    ).then((op) {
                      if (op != null) {
                        controller.selectedBiller.value = op;
                        controller.fetchBill();
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                      boxShadow: const [AppColors.cardShadow],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.account_balance_rounded, color: AppColors.primaryBlue),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            controller.selectedBiller.value.name,
                            style: AppTypography.bodyBold.copyWith(color: AppColors.navyText),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                      ],
                    ),
                  ),
                )),

            const SizedBox(height: 18),

            // Consumer Number Field
            Obx(() => Text(controller.consumerFieldLabel, style: AppTypography.caption.copyWith(fontWeight: FontWeight.bold))),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
                boxShadow: const [AppColors.cardShadow],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Obx(() => TextField(
                          controller: controller.consumerNumberController,
                          keyboardType: (controller.selectedCategory.value == 'mobile_postpaid' || controller.selectedCategory.value == 'gas_cylinder')
                              ? TextInputType.phone
                              : TextInputType.text,
                          decoration: InputDecoration(
                            hintText: controller.consumerFieldHint,
                            border: InputBorder.none,
                          ),
                        )),
                  ),
                  TextButton(
                    onPressed: controller.fetchBill,
                    child: const Text('Fetch Bill', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),

            // Optional Registered Mobile Number Field for Loan / EMI Billers (e.g. IIFL Finance)
            Obx(() {
              final cat = controller.selectedCategory.value;
              if (cat != 'loan_emi' && cat != 'emi') return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 14),
                  Text(
                    'Registered Mobile Number (Loan Linked)',
                    style: AppTypography.caption.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                      boxShadow: const [AppColors.cardShadow],
                    ),
                    child: TextField(
                      controller: controller.registeredMobileController,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      decoration: const InputDecoration(
                        hintText: 'Enter 10-digit loan registered mobile (optional)',
                        border: InputBorder.none,
                        counterText: '',
                        prefixIcon: Icon(Icons.phone_outlined, color: AppColors.primaryBlue, size: 20),
                      ),
                    ),
                  ),
                ],
              );
            }),

            const SizedBox(height: 24),

            // Fetched Bill Details or Loading
            Obx(() {
              if (controller.isFetchingBill.value) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final bill = controller.fetchedBill.value;
              if (bill == null) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Center(
                    child: Text('Enter consumer number & tap "Fetch Bill"', style: TextStyle(color: AppColors.textSecondary)),
                  ),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BillDetailsCard(bill: bill),

                  if (bill.billAmount <= 0) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.primaryBlue.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          const Text('₹', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.navyText)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: controller.customAmountController,
                              keyboardType: TextInputType.number,
                              onChanged: (v) => controller.customAmount.value = double.tryParse(v.trim()) ?? 0.0,
                              decoration: const InputDecoration(
                                hintText: 'Enter Bill Amount to Pay (Direct Pay)',
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Promo Code Input Box
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.local_offer_outlined, color: AppColors.accentOrange),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: controller.promoCodeController,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              hintText: 'Apply Promo (e.g. POW50)',
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => controller.applyPromo(controller.promoCodeController.text.trim()),
                          child: const Text('Apply', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryBlue)),
                        ),
                      ],
                    ),
                  ),

                  // Applied Promo Indicator
                  if (controller.appliedPromo.value.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.check_circle, color: AppColors.success, size: 16),
                        const SizedBox(width: 6),
                        Text('Promo ${controller.appliedPromo.value} applied (-₹50.00)',
                            style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: 13)),
                        const Spacer(),
                        GestureDetector(
                          onTap: controller.removePromo,
                          child: const Text('Remove', style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Payment Mode Selector (FlamePay Wallet OR Cashfree UPI)
                  const Text(
                    'Select Payment Method',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppColors.navyText),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => controller.selectedPaymentMode.value = 'FlamePay Wallet',
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            decoration: BoxDecoration(
                              color: controller.selectedPaymentMode.value == 'FlamePay Wallet'
                                  ? AppColors.tintBlue
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: controller.selectedPaymentMode.value == 'FlamePay Wallet'
                                    ? AppColors.primaryBlue
                                    : AppColors.border,
                                width: controller.selectedPaymentMode.value == 'FlamePay Wallet' ? 1.8 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.account_balance_wallet_rounded,
                                      size: 18,
                                      color: controller.selectedPaymentMode.value == 'FlamePay Wallet'
                                          ? AppColors.primaryBlue
                                          : AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    const Text(
                                      'Wallet',
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  Formatters.formatCurrency(controller.currentWalletBalance),
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => controller.selectedPaymentMode.value = 'Cashfree UPI',
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            decoration: BoxDecoration(
                              color: controller.selectedPaymentMode.value == 'Cashfree UPI'
                                  ? AppColors.tintOrange
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: controller.selectedPaymentMode.value == 'Cashfree UPI'
                                    ? AppColors.accentOrange
                                    : AppColors.border,
                                width: controller.selectedPaymentMode.value == 'Cashfree UPI' ? 1.8 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.qr_code_scanner_rounded,
                                      size: 18,
                                      color: controller.selectedPaymentMode.value == 'Cashfree UPI'
                                          ? AppColors.accentOrange
                                          : AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    const Text(
                                      'UPI / Cashfree',
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'GPay, PhonePe, Paytm',
                                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Pay Bill CTA Button
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentOrange,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 54),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 2,
                    ),
                    onPressed: controller.isPayingBill.value ? null : controller.payBill,
                    child: controller.isPayingBill.value
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            'Pay Bill ${Formatters.formatCurrency(controller.finalPayableAmount)}',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}

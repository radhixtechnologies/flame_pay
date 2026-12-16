import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_button.dart';
import '../fastag_controller.dart';

class FastagView extends GetView<FastagController> {
  const FastagView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.navyText),
          onPressed: () {
            if (controller.hasFetchedTag.value) {
              controller.resetToBankSelection();
            } else {
              Get.back();
            }
          },
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              children: const [
                Icon(Icons.shield_rounded, color: AppColors.primaryBlue, size: 18),
                SizedBox(width: 4),
                Text(
                  'Bharat Connect',
                  style: TextStyle(color: AppColors.navyText, fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.hasFetchedTag.value) {
          return _buildRechargeStep(context);
        }
        return _buildSelectBankStep(context);
      }),
    );
  }

  Widget _buildSelectBankStep(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'FASTag: Check Balance & Recharge',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: AppColors.navyText),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFE5E7EB),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              '₹0 Platform Fees • ₹0 Convenience Fees',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF374151)),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.local_offer_rounded, color: Color(0xFF15803D), size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Instant FASTag Balance & Live BBPS Recharge',
                    style: TextStyle(color: Color(0xFF166534), fontWeight: FontWeight.w600, fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Select your FASTag Bank Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select your FASTag Bank',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.navyText),
                ),
                const SizedBox(height: 16),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 8,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.78,
                  ),
                  itemBuilder: (context, index) {
                    if (index == 7) {
                      return InkWell(
                        onTap: () => _showAllBanksSheet(context),
                        borderRadius: BorderRadius.circular(12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.primaryBlue, width: 1.5),
                              ),
                              child: const Icon(Icons.arrow_forward_rounded, color: AppColors.navyText, size: 22),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'View All',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.navyText),
                            ),
                          ],
                        ),
                      );
                    }

                    final bank = controller.popularBanks[index];
                    return Obx(() {
                      final isSelected = controller.selectedBank.value?.id == bank.id;
                      return InkWell(
                        onTap: () => controller.selectBank(bank),
                        borderRadius: BorderRadius.circular(12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: bank.badgeColor,
                                shape: BoxShape.circle,
                                border: isSelected
                                    ? Border.all(color: AppColors.accentOrange, width: 3)
                                    : null,
                                boxShadow: isSelected
                                    ? [BoxShadow(color: AppColors.accentOrange.withValues(alpha: 0.3), blurRadius: 8)]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                bank.badgeText,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              bank.shortName,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                color: isSelected ? AppColors.primaryBlue : AppColors.navyText,
                              ),
                            ),
                          ],
                        ),
                      );
                    });
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          Row(
            children: const [
              Expanded(child: Divider()),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('OR', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textMuted, fontSize: 12)),
              ),
              Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 16),

          // Find your FASTag Bank by Vehicle Number Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Find your FASTag Bank',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.navyText),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller.vehicleController,
                          textCapitalization: TextCapitalization.characters,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                            TextInputFormatter.withFunction(
                              (oldValue, newValue) => newValue.copyWith(text: newValue.text.toUpperCase()),
                            ),
                          ],
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: 1.0),
                          decoration: const InputDecoration(
                            hintText: 'Enter Vehicle Number (e.g. DL1RTC3277)',
                            hintStyle: TextStyle(color: Colors.grey, fontSize: 13.5, fontWeight: FontWeight.normal),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          ),
                        ),
                      ),
                      Container(
                        width: 56,
                        height: 52,
                        decoration: const BoxDecoration(
                          color: Color(0xFF0A2A5E),
                          borderRadius: BorderRadius.horizontal(right: Radius.circular(11)),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.brightness_high_rounded, color: Colors.white70, size: 14),
                            SizedBox(height: 2),
                            Text('IND', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'We will automatically detect your FASTag bank. Your Vehicle Number is all we need.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.35),
                ),
                const SizedBox(height: 16),
                Obx(() => AppButton(
                      text: 'Check Balance & Proceed',
                      type: ButtonType.primary,
                      height: 50,
                      isLoading: controller.isFetching.value,
                      onPressed: controller.fetchTagDetails,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRechargeStep(BuildContext context) {
    final bank = controller.selectedBank.value ?? controller.popularBanks[5];
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'FASTag Recharge',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navyText),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '₹0 Platform Fees • ₹0 Convenience Fees',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF374151)),
                  ),
                ),
                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(color: bank.badgeColor, shape: BoxShape.circle),
                            alignment: Alignment.center,
                            child: Text(
                              bank.badgeText,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      controller.vehicleController.text,
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.navyText),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCFCE7),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Obx(() => Text(
                                            controller.tagStatus.value,
                                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF166534)),
                                          )),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Obx(() => Text(
                                      'Owner: ${controller.ownerName.value}',
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.navyText),
                                    )),
                                const SizedBox(height: 2),
                                Text(
                                  'Account / Bank: ${bank.fullName}',
                                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                ),
                                const SizedBox(height: 6),
                                Obx(() {
                                  if (controller.hasWalletBalance.value) {
                                    return Text(
                                      'Current Balance: ${Formatters.formatCurrency(controller.tagBalance.value)}',
                                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.primaryBlue),
                                    );
                                  }
                                  final due = controller.dueAmount.value;
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (due > 0)
                                        Text(
                                          'Min / Due Amount: ${Formatters.formatCurrency(due)}',
                                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primaryBlue),
                                        ),
                                      const Text(
                                        'Tag Balance: Not shared by bank on BBPS',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  );
                                }),
                                Obx(() {
                                  if (controller.isVerifiedTag.value || controller.fetchMessage.value.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      controller.fetchMessage.value,
                                      style: TextStyle(fontSize: 11.5, color: Colors.orange.shade800, fontWeight: FontWeight.w500),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: controller.resetToBankSelection,
                            icon: const Icon(Icons.edit_outlined, color: AppColors.textSecondary, size: 20),
                            tooltip: 'Change Vehicle / Bank',
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                      const Text(
                        'Enter Amount',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.navyText),
                      ),
                      const SizedBox(height: 8),

                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDF2F4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFBE123C).withValues(alpha: 0.45)),
                        ),
                        child: Row(
                          children: [
                            const Text('₹', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navyText)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: controller.amountController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navyText),
                                decoration: const InputDecoration(
                                  hintText: '0',
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Obx(() => Text(
                            'Minimum amount allowed is ₹100',
                            style: TextStyle(
                              fontSize: 12,
                              color: controller.enteredAmount.value > 0 && controller.enteredAmount.value < 100
                                  ? const Color(0xFFBE123C)
                                  : Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          )),

                      const SizedBox(height: 14),
                      Row(
                        children: controller.quickAmounts.map((amt) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: OutlinedButton(
                              onPressed: () => controller.selectQuickAmount(amt),
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                side: BorderSide(color: Colors.grey.shade300),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              ),
                              child: Text(
                                '₹$amt',
                                style: const TextStyle(color: AppColors.navyText, fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Max Recharge', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              const SizedBox(height: 3),
                              Obx(() => Text(
                                    Formatters.formatCurrency(controller.maxRecharge.value),
                                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.navyText),
                                  )),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Tag Status', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              const SizedBox(height: 3),
                              Obx(() => Text(
                                    controller.tagStatus.value,
                                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.success),
                                  )),
                            ],
                          ),
                          const SizedBox(width: 24),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Bottom Continue Button
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          color: Colors.white,
          child: Obx(() {
            final canContinue = controller.enteredAmount.value >= 100 && !controller.isRecharging.value;
            return SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: canContinue ? controller.confirmRecharge : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: canContinue ? AppColors.primaryBlue : const Color(0xFFE5E7EB),
                  foregroundColor: canContinue ? Colors.white : Colors.grey.shade500,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: controller.isRecharging.value
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Continue', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            );
          }),
        ),
      ],
    );
  }

  void _showAllBanksSheet(BuildContext context) {
    final allBanks = [...controller.popularBanks, ...controller.extraBanks];
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('All FASTag Banks', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navyText)),
            const SizedBox(height: 14),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: allBanks.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, idx) {
                  final b = allBanks[idx];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: b.badgeColor,
                      child: Text(b.badgeText, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                    title: Text(b.fullName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    onTap: () {
                      controller.selectBank(b);
                      Get.back();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

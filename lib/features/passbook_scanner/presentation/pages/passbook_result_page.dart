import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../domain/models/bank_details.dart';

class PassbookResultPage extends StatefulWidget {
  final BankDetails bankDetails;

  const PassbookResultPage({super.key, required this.bankDetails});

  @override
  State<PassbookResultPage> createState() => _PassbookResultPageState();
}

class _PassbookResultPageState extends State<PassbookResultPage>
    with SingleTickerProviderStateMixin {
  bool _isAccountRevealed = false;
  late final AnimationController _animController;
  late final Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeIn = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _copyToClipboard(String value) {
    Clipboard.setData(ClipboardData(text: value));
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(AppStrings.copyToClipboard)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.bgGradient),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeIn,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  _buildAppBar(context),
                  const SizedBox(height: 32),
                  _buildPassbookBanner(),
                  const SizedBox(height: 32),
                  _buildDetailsSection(),
                  const SizedBox(height: 32),
                  _buildActions(context),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary,
              size: 18,
            ),
          ),
        ),
        const SizedBox(width: 16),
        const Text(
          AppStrings.passbookResult,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        // Completeness chip — green if all 3 fields found, amber for partial
        Builder(builder: (context) {
          final bank = widget.bankDetails;
          final fieldCount = [bank.accountHolderName, bank.accountNumber, bank.ifscCode]
              .where((f) => f != null)
              .length;
          final isComplete = fieldCount == 3;
          final chipColor = isComplete ? AppColors.success : AppColors.warning;
          final chipLabel = isComplete ? 'Extracted' : 'Partial ($fieldCount/3)';
          final chipIcon = isComplete
              ? Icons.check_circle_outline
              : Icons.info_outline_rounded;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: chipColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(chipIcon, size: 12, color: chipColor),
                const SizedBox(width: 4),
                Text(
                  chipLabel,
                  style: TextStyle(
                    color: chipColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPassbookBanner() {
    final bank = widget.bankDetails;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D2057), Color(0xFF1C3A8A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1C6EF7).withValues(alpha: 0.25),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.account_balance_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'BANK ACCOUNT',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 9,
                      letterSpacing: 1.5,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Bank Details',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Account number
          Text(
            _isAccountRevealed
                ? (bank.accountNumber ?? AppStrings.notAvailable)
                : bank.maskedAccountNumber,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Account Number',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 11,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white12),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _bannerField('IFSC Code', bank.ifscCode ?? AppStrings.notAvailable),
              _bannerField(
                'Account Holder',
                bank.accountHolderName ?? AppStrings.notAvailable,
                align: TextAlign.right,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bannerField(String label, String value,
      {TextAlign align = TextAlign.left}) {
    return Column(
      crossAxisAlignment: align == TextAlign.left
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white38,
            fontSize: 9,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          textAlign: align,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsSection() {
    final bank = widget.bankDetails;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Extracted Details',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        _buildDetailTile(
          key: 'holder_name_tile',
          icon: Icons.person_outline_rounded,
          label: AppStrings.accountHolder,
          value: bank.accountHolderName ?? AppStrings.notAvailable,
          iconColor: const Color(0xFF5BA4FF),
          onTap: bank.accountHolderName != null
              ? () => _copyToClipboard(bank.accountHolderName!)
              : null,
        ),
        const SizedBox(height: 12),
        _buildDetailTile(
          key: 'account_number_tile',
          icon: Icons.tag_rounded,
          label: AppStrings.accountNumber,
          value: _isAccountRevealed
              ? (bank.accountNumber ?? AppStrings.notAvailable)
              : bank.maskedAccountNumber,
          iconColor: const Color(0xFF5BA4FF),
          trailingWidget: GestureDetector(
            key: const Key('account_reveal_toggle'),
            onTap: () =>
                setState(() => _isAccountRevealed = !_isAccountRevealed),
            child: Icon(
              _isAccountRevealed
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: const Color(0xFF5BA4FF),
              size: 20,
            ),
          ),
          onTap: bank.accountNumber != null
              ? () => _copyToClipboard(bank.accountNumber!)
              : null,
        ),
        const SizedBox(height: 12),
        _buildDetailTile(
          key: 'ifsc_tile',
          icon: Icons.account_balance_outlined,
          label: AppStrings.ifscCode,
          value: bank.ifscCode ?? AppStrings.notAvailable,
          iconColor: const Color(0xFF5BA4FF),
          onTap: bank.ifscCode != null
              ? () => _copyToClipboard(bank.ifscCode!)
              : null,
        ),
      ],
    );
  }

  Widget _buildDetailTile({
    required String key,
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
    Widget? trailingWidget,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      key: Key(key),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.surfaceElevated),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
            if (trailingWidget != null) trailingWidget,
            if (onTap != null && trailingWidget == null)
              const Icon(Icons.copy_rounded,
                  color: AppColors.textSecondary, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    return Column(
      children: [
        ElevatedButton.icon(
          key: const Key('scan_another_passbook_button'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1C6EF7),
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text(AppStrings.scanAnother),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const Key('passbook_result_home_button'),
          onPressed: () =>
              Navigator.popUntil(context, (route) => route.isFirst),
          icon: const Icon(Icons.home_outlined),
          label: const Text(AppStrings.goHome),
        ),
      ],
    );
  }
}

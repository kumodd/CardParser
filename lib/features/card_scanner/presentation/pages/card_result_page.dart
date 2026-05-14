import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../domain/models/card_details.dart';

class CardResultPage extends StatefulWidget {
  final CardDetails cardDetails;

  const CardResultPage({super.key, required this.cardDetails});

  @override
  State<CardResultPage> createState() => _CardResultPageState();
}

class _CardResultPageState extends State<CardResultPage>
    with SingleTickerProviderStateMixin {
  bool _isRevealed = false;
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
                  _buildCardVisual(),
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
          AppStrings.cardResult,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        // Valid chip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: widget.cardDetails.isValid
                ? AppColors.success.withValues(alpha: 0.15)
                : AppColors.error.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.cardDetails.isValid
                    ? Icons.verified_rounded
                    : Icons.warning_amber_rounded,
                size: 12,
                color: widget.cardDetails.isValid
                    ? AppColors.success
                    : AppColors.error,
              ),
              const SizedBox(width: 4),
              Text(
                widget.cardDetails.isValid
                    ? AppStrings.validCard
                    : 'Unverified',
                style: TextStyle(
                  color: widget.cardDetails.isValid
                      ? AppColors.success
                      : AppColors.error,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCardVisual() {
    final card = widget.cardDetails;
    return Container(
      width: double.infinity,
      height: 200,
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative circles
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.05),
              ),
            ),
          ),
          Positioned(
            bottom: -60,
            left: -20,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryLight.withValues(alpha: 0.04),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Chip icon
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(Icons.contactless_rounded,
                        color: AppColors.primary.withValues(alpha: 0.8),
                        size: 28),
                    ShaderMask(
                      shaderCallback: (r) =>
                          AppColors.goldGradient.createShader(r),
                      child: const Text(
                        'SMART SCAN',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                // Card number
                Text(
                  _isRevealed
                      ? (card.formattedCardNumber.isNotEmpty
                          ? card.formattedCardNumber
                          : AppStrings.notAvailable)
                      : card.maskedCardNumber,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Holder name
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CARD HOLDER',
                          style: TextStyle(
                            color: AppColors.textHint,
                            fontSize: 9,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          card.holderName ?? AppStrings.notAvailable,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    // Expiry
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'EXPIRES',
                          style: TextStyle(
                            color: AppColors.textHint,
                            fontSize: 9,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          card.expiryDate ?? AppStrings.notAvailable,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsSection() {
    final card = widget.cardDetails;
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
          key: 'card_number_tile',
          icon: Icons.credit_card_rounded,
          label: AppStrings.cardNumber,
          value: _isRevealed
              ? (card.formattedCardNumber.isNotEmpty
                  ? card.formattedCardNumber
                  : AppStrings.notAvailable)
              : card.maskedCardNumber,
          trailingWidget: GestureDetector(
            key: const Key('reveal_toggle'),
            onTap: () => setState(() => _isRevealed = !_isRevealed),
            child: Icon(
              _isRevealed ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          onTap: card.cardNumber != null
              ? () => _copyToClipboard(card.cardNumber!)
              : null,
        ),
        const SizedBox(height: 12),
        _buildDetailTile(
          key: 'expiry_tile',
          icon: Icons.calendar_today_rounded,
          label: AppStrings.expiryDate,
          value: card.expiryDate ?? AppStrings.notAvailable,
        ),
        const SizedBox(height: 12),
        _buildDetailTile(
          key: 'holder_tile',
          icon: Icons.person_outline_rounded,
          label: AppStrings.cardHolder,
          value: card.holderName ?? AppStrings.notAvailable,
        ),
      ],
    );
  }

  Widget _buildDetailTile({
    required String key,
    required IconData icon,
    required String label,
    required String value,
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
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.primary, size: 20),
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
                      letterSpacing: 1.5,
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
          key: const Key('scan_another_card_button'),
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text(AppStrings.scanAnother),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          key: const Key('card_result_home_button'),
          onPressed: () =>
              Navigator.popUntil(context, (route) => route.isFirst),
          icon: const Icon(Icons.home_outlined),
          label: const Text(AppStrings.goHome),
        ),
      ],
    );
  }
}

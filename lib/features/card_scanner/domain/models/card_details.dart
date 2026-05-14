import 'package:equatable/equatable.dart';

/// Structured data extracted from a scanned debit/credit card.
class CardDetails extends Equatable {
  /// Raw 16-digit card number (unmasked, digits only).
  final String? cardNumber;

  /// Expiry date in MM/YY format.
  final String? expiryDate;

  /// Card holder name as printed on the card.
  final String? holderName;

  /// Whether the card number passed the Luhn check.
  final bool isValid;

  const CardDetails({
    this.cardNumber,
    this.expiryDate,
    this.holderName,
    this.isValid = false,
  });

  /// Returns card number masked as XXXX XXXX XXXX 1234.
  String get maskedCardNumber {
    if (cardNumber == null || cardNumber!.length < 4) return 'XXXX XXXX XXXX XXXX';
    final last4 = cardNumber!.substring(cardNumber!.length - 4);
    return 'XXXX XXXX XXXX $last4';
  }

  /// Returns full formatted card number with spaces:
  ///  - 16 digits → XXXX XXXX XXXX XXXX
  ///  - 15 digits (Amex) → XXXX XXXXXX XXXXX
  ///  - 13 digits → XXXX XXXX XXXXX
  ///  - Other → groups of 4 (best-effort)
  String get formattedCardNumber {
    if (cardNumber == null || cardNumber!.isEmpty) return '';
    final n = cardNumber!;
    switch (n.length) {
      case 15: // Amex: 4-6-5
        return '${n.substring(0, 4)} ${n.substring(4, 10)} ${n.substring(10)}';
      case 13: // Visa classic: 4-4-5
        return '${n.substring(0, 4)} ${n.substring(4, 8)} ${n.substring(8)}';
      case 16: // Standard: 4-4-4-4
        return '${n.substring(0, 4)} ${n.substring(4, 8)} ${n.substring(8, 12)} ${n.substring(12)}';
      default:
        // Best-effort: group by 4
        return n
            .replaceAllMapped(RegExp(r'.{1,4}'), (m) => '${m.group(0)} ')
            .trim();
    }
  }

  bool get hasData =>
      cardNumber != null || expiryDate != null || holderName != null;

  @override
  List<Object?> get props => [cardNumber, expiryDate, holderName, isValid];

  @override
  String toString() =>
      'CardDetails(number: ${maskedCardNumber}, expiry: $expiryDate, name: $holderName, valid: $isValid)';
}

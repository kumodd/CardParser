import 'package:equatable/equatable.dart';

/// Structured data extracted from a scanned bank passbook or document.
class BankDetails extends Equatable {
  /// Account holder name.
  final String? accountHolderName;

  /// Raw account number (digits only).
  final String? accountNumber;

  /// IFSC code (e.g. SBIN0001234).
  final String? ifscCode;

  const BankDetails({
    this.accountHolderName,
    this.accountNumber,
    this.ifscCode,
  });

  /// Returns account number masked, showing only the last 4 digits.
  String get maskedAccountNumber {
    if (accountNumber == null || accountNumber!.length < 4) {
      return 'XXXXXXXXXXXX';
    }
    final last4 = accountNumber!.substring(accountNumber!.length - 4);
    final masked = 'X' * (accountNumber!.length - 4);
    return '$masked$last4';
  }

  bool get hasData =>
      accountHolderName != null || accountNumber != null || ifscCode != null;

  @override
  List<Object?> get props => [accountHolderName, accountNumber, ifscCode];

  @override
  String toString() =>
      'BankDetails(name: $accountHolderName, account: ${maskedAccountNumber}, ifsc: $ifscCode)';
}

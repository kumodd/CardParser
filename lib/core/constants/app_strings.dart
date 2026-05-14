/// App-wide string constants.
class AppStrings {
  AppStrings._();

  // App
  static const String appName = 'Smart OCR Scanner';

  // Home screen
  static const String homeTitle = 'Smart OCR\nScanner';
  static const String homeSubtitle = 'Scan cards & passbooks instantly';
  static const String scanCard = 'Scan Card';
  static const String scanCardSubtitle = 'Debit / Credit card';
  static const String scanPassbook = 'Scan Passbook';
  static const String scanPassbookSubtitle = 'Bank passbook / document';

  // Camera screen
  static const String alignCard = 'Align card within the frame';
  static const String alignPassbook = 'Align document within the frame';
  static const String flashOn = 'Flash On';
  static const String flashOff = 'Flash Off';
  static const String gallery = 'Gallery';
  static const String capture = 'Capture';
  static const String processing = 'Processing image…';

  // Card result
  static const String cardResult = 'Card Details';
  static const String cardNumber = 'Card Number';
  static const String expiryDate = 'Expiry Date';
  static const String cardHolder = 'Card Holder';
  static const String validCard = 'Valid Card';
  static const String invalidCard = 'Could not validate card';

  // Passbook result
  static const String passbookResult = 'Bank Details';
  static const String accountHolder = 'Account Holder';
  static const String accountNumber = 'Account Number';
  static const String ifscCode = 'IFSC Code';

  // Errors
  static const String errorTitle = 'Scan Failed';
  static const String errorCardNotFound = 'No valid card details detected.';
  static const String errorPassbookNotFound = 'No banking details detected.';
  static const String errorOcrFailed = 'Could not read text from the image.';
  static const String errorBlurry = 'Image appears too blurry.';
  static const String errorPermissionDenied = 'Camera permission is required.';
  static const String errorPermissionPermanent =
      'Camera permission was permanently denied. Please enable it in Settings.';
  static const String errorGalleryDenied = 'Gallery permission is required.';

  // Error tips
  static const List<String> cardScanTips = [
    'Ensure good, even lighting',
    'Hold camera steady',
    'Avoid reflections and glare',
    'Keep the full card within frame',
    'Try a different angle',
  ];

  static const List<String> passbookScanTips = [
    'Place document flat on a surface',
    'Ensure text is clearly visible',
    'Avoid shadows and wrinkles',
    'Capture the full page',
    'Try gallery upload for better quality',
  ];

  // Actions
  static const String tryAgain = 'Try Again';
  static const String goHome = 'Go Home';
  static const String openSettings = 'Open Settings';
  static const String reveal = 'Reveal';
  static const String hide = 'Hide';
  static const String copyToClipboard = 'Copied to clipboard';
  static const String scanAnother = 'Scan Another';

  // Masked
  static const String maskedSegment = 'XXXX';
  static const String notAvailable = 'N/A';
}

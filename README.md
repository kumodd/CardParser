# Smart OCR Scanner

> A Flutter mobile app that scans physical debit/credit cards and bank passbooks using Google ML Kit OCR — extracting structured banking data with custom parsing algorithms. Works **100% offline**.

---

## Architecture Diagram

```mermaid
graph TD
    A[HomeScreen] --> B[CardScanPage]
    A --> C[PassbookScanPage]

    B --> D[CardScannerBloc]
    C --> E[PassbookScannerBloc]

    D --> F[OcrService\nML Kit]
    E --> F

    F --> G[CardParser]
    F --> H[PassbookParser]

    G --> I[LuhnValidator]
    G --> J[OcrNormalizer]
    H --> J

    G --> K[CardDetails]
    H --> L[BankDetails]

    D --> M[CardResultPage]
    E --> N[PassbookResultPage]

    subgraph Core Utils
        I
        J
    end

    subgraph Domain Models
        K
        L
    end
```

---

## Setup

### Requirements

| Tool | Version |
|---|---|
| Flutter | 3.19+ |
| Dart | 3.x |
| Android SDK | API 21+ |
| Device | Android (physical preferred for camera) |

### Run the app

```bash
# 1. Clone / navigate to the project
cd CardParser

# 2. Install dependencies
flutter pub get

# 3. Run on connected Android device
flutter run
```

### Run unit tests

```bash
flutter test test/unit/
```

Expected output: **44 tests passed**

---

## Libraries Used

| Library | Version | Purpose |
|---|---|---|
| `flutter_bloc` | ^8.1.5 | State management (Bloc pattern) |
| `equatable` | ^2.0.5 | Value equality for Bloc states |
| `google_mlkit_text_recognition` | ^0.13.1 | On-device OCR (no network required) |
| `camera` | ^0.11.0 | Live camera preview + capture |
| `image_picker` | ^1.1.2 | Gallery image selection (passbook) |
| `permission_handler` | ^11.3.1 | Runtime camera/storage permissions |
| `bloc_test` | ^9.1.7 | Bloc unit test utilities |
| `mocktail` | ^1.0.4 | Mocking for tests |

---

## Folder Structure

```
lib/
├── core/
│   ├── constants/        # Colors, strings, regex patterns
│   ├── utils/            # LuhnValidator, OcrNormalizer
│   └── services/         # OcrService (ML Kit wrapper)
│
├── features/
│   ├── card_scanner/
│   │   ├── data/         # CardParser
│   │   ├── domain/       # CardDetails model
│   │   └── presentation/ # Bloc + Pages + Widgets
│   │
│   └── passbook_scanner/
│       ├── data/         # PassbookParser
│       ├── domain/       # BankDetails model
│       └── presentation/ # Bloc + Pages + Widgets
│
├── shared/widgets/       # ErrorScreen, LoadingOverlay, ScanOverlay
└── main.dart             # App entry + HomeScreen + Theme
```

---

## Core Algorithms

### Luhn Algorithm (`luhn_validator.dart`)

Manually implemented per PRD requirement:

1. Traverse digits **right-to-left**
2. Double every **second** digit from the right
3. If doubled value > 9, **subtract 9**
4. Sum all digits
5. Valid if `sum % 10 == 0`

### OCR Normalizer (`ocr_normalizer.dart`)

Applies character corrections selectively per line:

| OCR Error | Correction |
|---|---|
| `O` | `0` |
| `I` | `1` |
| `l` | `1` |
| `S` | `5` |
| `B` | `8` |

Applied **only to digit-heavy lines** to avoid corrupting names or IFSC codes.

### Card Parser (`card_parser.dart`)

1. Normalize text
2. Regex: `(?:\d[ -]*?){13,19}` — candidate sequences
3. Strip separators → Luhn validate
4. Expiry: `(0[1-9]|1[0-2])[\/\-](\d{2})` with word-boundary protection
5. Name: uppercase-only lines, ≥2 words, exclude brand/bank keywords

### Passbook Parser (`passbook_parser.dart`)

1. IFSC extracted from **raw uppercase text** (pre-normalization) to preserve `S` characters
2. Account number: labeled lines (A/C, ACCOUNT NO) → fallback to 9–18 digit sequences
3. Phone numbers (`6-9XXXXXXXXX`) excluded from account candidates
4. Name: labeled lines (NAME, CUSTOMER) → uppercase-only text, ≥2 meaningful words

---

## UI Design

- **Theme**: Dark navy (`#0A0E1A`) + gold (`#D4AF37`) banking aesthetic
- **Material 3** with custom color scheme
- **Camera overlay**: Gold corner brackets with dark vignette cutout
- **Card result**: Visual card mockup, masked number (`XXXX XXXX XXXX 1234`) with 👁 reveal
- **Passbook result**: Blue banking banner with masked account number

---

## Assumptions

- OCR input is in **English only**
- Card numbers follow **standard banking formats** (13–19 digits, Luhn-valid)
- IFSC codes follow the **Indian banking format**: `[A-Z]{4}0[A-Z0-9]{6}`
- Account numbers are **9–18 digits** (Indian banks)
- Phone numbers starting with `6–9` (10 digits) are excluded from account detection

---

## Known Limitations

- **Extreme blur** is not supported — ML Kit requires minimum image quality
- **Handwritten text** is not supported (printed text only)
- **Non-English OCR** is not supported in this version
- **Perspective distortion** (angled cards) may reduce accuracy
- **Reflective/glossy cards** may confuse OCR character recognition

---

## Security Notes

- ✅ No images stored permanently — captured files are transient
- ✅ No sensitive data logged
- ✅ All processing is on-device (no network calls)
- ✅ Card/account numbers masked by default in UI

---

## Test Coverage

```
test/unit/
├── luhn_validator_test.dart     # 13 tests
├── card_parser_test.dart        # 14 tests
└── passbook_parser_test.dart    # 17 tests

Total: 44 tests — all passing ✅
```

---

## Production Improvements (Future)

- Auto-crop & perspective correction
- Confidence scoring per extracted field
- Real-time streaming OCR (frame-by-frame)
- Multi-language OCR support
- Image preprocessing (contrast, sharpening)
- AI-assisted field extraction

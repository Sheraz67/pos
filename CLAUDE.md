# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Flutter POS (Point of Sale) app for Mian Hardware Store ("میاں ہارڈویئر سٹور"). Urdu-first, RTL interface. Targets Android, iOS, and Web.

## Common Commands

```bash
flutter run                  # Run on connected device
flutter run -d chrome        # Run on web
flutter analyze              # Lint/static analysis (uses flutter_lints)
flutter test                 # Run tests
flutter build apk            # Build Android APK
flutter build web            # Build for web
```

## Architecture

**State Management:** Direct StatefulWidget + setState with DatabaseService calls. No Provider/Bloc/Riverpod.

**Database:** Hive (local NoSQL). Three boxes: `items`, `bills`, `payments`. Custom TypeAdapter serialization with typeIds 0-3 (Item=0, BillItem=1, Bill=2, Payment=3). Data persisted to external storage on Android (`/storage/emulated/0/POS_MianHardware/`) to survive uninstalls.

**Navigation:** Simple MaterialPageRoute push/pop from HomeScreen hub. No named routes or router package.

### Key Patterns

- **Bill chaining:** Bills link via `linkedBillId`/`nextBillId` to carry forward unpaid balances across transactions. `previousRemaining` tracks the carried debt.
- **BillItemData:** Temporary UI-only class in `new_bill_screen.dart` that holds form state separately from the persisted `BillItem` model.
- **Platform stubs:** `web_download.dart` / `web_download_stub.dart` handle conditional compilation for web file downloads.
- **PDF generation:** Uses `pdf` package with PdfGoogleFonts for Urdu Unicode rendering. RTL text direction in PDF output with Latin fallback fonts for numbers.

### Source Layout

- `lib/models/` — Hive data models with TypeAdapters and toMap/fromMap serialization
- `lib/screens/` — All UI screens (home, new bill, bill list, bill detail, due bills, sales report)
- `lib/services/database_service.dart` — All Hive CRUD operations
- `lib/services/pdf_service.dart` — PDF bill generation with Urdu font support
- `lib/widgets/` — Reusable components (ItemRow with autocomplete, BillSummary)

## RTL / Urdu Considerations

The entire UI is wrapped in `Directionality(textDirection: TextDirection.rtl)`. All text labels are in Urdu. Google Fonts (NotoNastaliqUrdu, NotoSansArabic, Amiri) are used throughout. When adding UI, maintain RTL direction and Urdu labels.

## Theme

Material Design 3 with primary color `#1a3a6e`. Custom ColorScheme defined in `main.dart`.

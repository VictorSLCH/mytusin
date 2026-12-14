# MyTusin — Personal Expense Tracker

MyTusin is a cross-platform Flutter mobile application developed for **BWP3063 Mobile Applications Development (September 2026)** Group Assignment. 

Inspired by the Kadazan Dusun word "Tusin", we combined the word "My" + "Tusin", which literally means MyMoney and it became the name of our Budgeting App. 

It enables everyday users to log personal expenses, monitor monthly category budgets, attach receipt photos, and store all records offline using SQLite.

## Key Features
- **6 Functional Screens:** Dashboard, Transaction History, Monthly Budgets, Add/Edit Expense Form, Expense Detail, and Settings & Accessibility.
- **Persistent SQLite CRUD (`sqflite`):** Full Create, Read, Update, and Delete for expenses and editable monthly budget limits that persist across app restarts.
- **Receipt Photo Attachment (`image_picker`):** Capture receipts via camera or gallery, compress and save images permanently via `path_provider`, view full-screen with pinch-to-zoom, and gracefully handle cancellations or denied permissions.
- **Responsive UI & Accessibility:** Material 3 Light/Dark Mode toggle, dynamic text scaling (90%–130%), semantic labels, and 80% budget threshold warning banners.

## Architecture & Folder Structure (MVVM + Provider)
- `lib/models/` — `Expense` and `Budget` data classes (`toMap()` / `fromMap()`).
- `lib/services/` — `DatabaseHelper` (`sqflite` singleton) and `ImageService` (`image_picker` + file persistence).
- `lib/viewmodels/` — `ExpenseViewModel` (`ChangeNotifier`) managing state, filters, and monthly calculations.
- `lib/screens/` — Six core application screens.
- `lib/widgets/` — Reusable `ExpenseCard`, `BudgetProgressBar`, and `EmptyStateView` components.

## Setup & Run Instructions
1. Ensure **Flutter SDK** (3.x+) and **Android Studio** (with Android SDK and an Android Emulator) are installed.
2. Clone this repository:
   ```bash
   git clone <https://github.com/VictorSLCH/mytusin>
   cd mytusin
3. Install dependencies:
    ```bash
    flutter pub get
4. Start an Android emulator or connect an Android device with USB debugging enabled, then run:
    ```bash
    flutter run
5. To build a standalone Android APK:
    ```bash
   flutter build apk --release

## Third-Party Packages Used
- **`provider`** — State management (MVVM)
- **`sqflite` & `path`** — On-device SQLite database persistence
- **`path_provider`** — Permanent local storage directory for receipt photos
- **`image_picker`** — Native camera and gallery access
- **`intl`** — Malaysian Ringgit (RM) currency and date formatting

## Team Contributions

| Team Member | Responsibilities |
| :--- | :--- |
| **Victor** | Data models, SQLite database helper, `ImageService`, `ExpenseViewModel`, main navigation shell, and Settings & Accessibility screen. |
| **Michael** | Reusable UI widgets, Dashboard screen, Monthly Budgets screen, and Transaction History screen with search and category filtering. |
| **Janet** | Add/Edit Expense form with input validation, receipt photo workflow, Expense Detail screen, and README documentation. |
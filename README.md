# Expense App

> A comprehensive, offline-friendly personal finance tracker built with Flutter, Firebase (Auth + Cloud Firestore), and a local SQLite layer for scheduled payment reminders. Tracks daily expenses, multiple bank accounts, credit‑card billing cycles, recurring payments, and rich analytics — with PDF/Excel export and background notifications.

---

## Table of Contents

1. [Project Info](#project-info)
2. [Tech Stack](#tech-stack)
3. [Dependencies](#dependencies)
4. [Folder Structure](#folder-structure)
5. [Architecture](#architecture)
6. [App Bootstrap Sequence](#app-bootstrap-sequence)
7. [Dependency Injection (get_it)](#dependency-injection-get_it)
8. [Routing](#routing)
9. [State Management](#state-management)
10. [Features](#features)
11. [Firestore Data Model](#firestore-data-model)
12. [Local SQLite (Payment Reminders)](#local-sqlite-payment-reminders)
13. [Scheduling & Notifications](#scheduling--notifications)
14. [Credit Card Billing Engine](#credit-card-billing-engine)
15. [Export Pipeline](#export-pipeline)
16. [Analytics](#analytics)
17. [Models](#models)
18. [Enums](#enums)
19. [Theme](#theme)
20. [Android Permissions & Manifest](#android-permissions--manifest)
21. [Build Configuration](#build-configuration)
22. [Assets](#assets)
23. [Getting Started](#getting-started)
24. [Project Stats](#project-stats)
25. [Notes & Known Quirks](#notes--known-quirks)

---

## Project Info

| Field | Value |
|---|---|
| **App name** | `expence_app` |
| **Version** | `1.0.0+1` |
| **Description** | Track expenses with analytics, bank management, credit cards, reminders, and export |
| **Dart SDK** | `^3.8.1` |
| **Flutter channel** | `stable` |
| **Package namespace** | `com.example.expence_app` |
| **Architecture** | Feature‑based Clean Architecture (partial, layered) |
| **State management** | `provider` (`ChangeNotifier` / `ChangeNotifierProxyProvider`) |
| **Routing** | `go_router` |
| **Dependency injection** | `get_it` (`sl` service locator) |
| **Backend** | Firebase Auth + Cloud Firestore |
| **Firebase project** | `my-expences-proj` |
| **Local DB** | SQLite (`sqflite`) for payment reminders |
| **Source size** | 181 Dart files in `lib/` (~1.24 MB) |

---

## Tech Stack

- **UI:** Flutter (Material 3 style dark theme), custom widgets, `fl_chart`-style hand-built cards.
- **State:** Provider – global + per‑screen proxy providers.
- **Backend:** Firebase (auth, Firestore).
- **Local persistence:** `sqflite` (payment reminders), `shared_preferences` (caches, UI prefs, scheduler state).
- **Background work:** `workmanager` (non‑web) for exports & sync.
- **Notifications:** `flutter_local_notifications` + `timezone` / `flutter_timezone` for scheduled reminders and export progress.
- **Export:** `excel`, `pdf`, `syncfusion_flutter_pdf`; `file_picker`, `open_file`, `share_plus`, `path_provider` for handling output files.
- **Utilities:** `intl` (date formatting), `audioplayers` (sound effects), `textify`.

---

## Dependencies

### Runtime (`pubspec.yaml` → resolved in `pubspec.lock`)

| Package | Declared | Resolved |
|---|---|---|
| `firebase_core` | `^4.3.0` | `4.3.0` |
| `cloud_firestore` | `^6.1.1` | `6.1.1` |
| `firebase_auth` | `^6.1.3` | `6.1.3` |
| `provider` | `^6.1.5+1` | `6.1.5+1` |
| `go_router` | `any` | `17.3.0` |
| `get_it` | `any` | `9.2.1` |
| `intl` | `^0.20.2` | `0.20.2` |
| `cupertino_icons` | `^1.0.8` | `1.0.8` |
| `sqflite` | `any` | `2.4.2+1` |
| `shared_preferences` | `any` | `2.5.4` |
| `workmanager` | `any` | `0.9.0+3` |
| `flutter_local_notifications` | `^20.0.0` | `20.0.0` |
| `timezone` | `any` | `0.10.1` |
| `flutter_timezone` | `any` | `5.1.0` |
| `pdf` | `^3.11.3` | `3.11.3` |
| `syncfusion_flutter_pdf` | `^32.2.3` | `32.2.3` |
| `excel` | `^4.0.6` | `4.0.6` |
| `open_file` | `any` | `3.5.11` |
| `share_plus` | `^12.0.1` | `12.0.1` |
| `permission_handler` | `any` | `12.0.1` |
| `path_provider` | `^2.1.5` | `2.1.5` |
| `audioplayers` | `^6.5.1` | `6.5.1` |
| `file_picker` | `^10.3.10` | `10.3.10` |
| `textify` | `^0.5.1` | `0.5.1` |

### Dev (`dev_dependencies`)

| Package | Declared | Resolved |
|---|---|---|
| `flutter_lints` | `^5.0.0` | `5.0.0` |
| `flutter_launcher_icons` | `^0.14.4` | `0.14.4` |
| `flutter_test` | SDK | — |

---

## Folder Structure

```
expence_app/
├── android/                  # Android host (google-services.json, proguard)
├── ios/                      # iOS host
├── web/                      # Web host (manifest, icons)
├── windows/ macos/ linux/    # Desktop hosts
├── assets/
│   ├── audio/
│   │   ├── bhaag_yehasa_audio.mp3
│   │   └── fahhhhh.mp3
│   └── icon/
│       └── app_icon.png
├── test/
│   └── widget_test.dart      # ⚠️ stale counter test (see Notes)
├── firebase.json
├── analysis_options.yaml
├── pubspec.yaml / pubspec.lock
└── lib/
    ├── main.dart                      # App entry, MultiProvider, bootstrap
    ├── home_screen.dart               # Home shell (swipeable PageView)
    ├── firebase_options.dart          # Generated per-platform Firebase config
    │
    ├── core/                          # App-wide infrastructure
    │   ├── constants/
    │   │   ├── collection_name_constant.dart   # All Firestore collection names
    │   │   ├── date_constant.dart              # Month names + date formatters
    │   │   └── shared_preference_constants.dart
    │   ├── routes/
    │   │   ├── app_routes.dart                 # Named route constants
    │   │   └── app_pages.dart                  # GoRouter configuration
    │   ├── services/
    │   │   ├── audio_player.dart
    │   │   ├── billing_cycle_maintenance_service.dart
    │   │   ├── notification_service.dart
    │   │   ├── payment_reminder_scheduler.dart
    │   │   ├── service_loader_getIt.dart       # ServiceLocator
    │   │   └── session_maganger.dart           # SessionManager singleton
    │   ├── theme/
    │   │   └── app_color.dart                  # Color palette + credit palettes
    │   ├── utils/
    │   │   ├── compact_number_formatter.dart
    │   │   └── indian_number_formatter.dart
    │   └── widgets/
    │       └── long_press_message.dart
    │
    ├── shared/                        # Cross-feature code
    │   ├── backend_parts/
    │   │   ├── datasources/
    │   │   │   ├── app_preferences.dart
    │   │   │   └── category_datesource.dart
    │   │   ├── repo/category_repo.dart
    │   │   └── repoImpl/category_repo_impl.dart
    │   ├── dialogs/          # app_loader, bank_month_init, category, insufficient_balance, show_surplus_problem
    │   ├── enums/
    │   │   ├── billing_cycle_status.dart
    │   │   ├── expense_type.dart
    │   │   ├── transaction_type_enum.dart
    │   │   └── payment_reminder/  # notification_mode, ocurrance_status, payment_direction, reminder_frequerncy, reminder_status
    │   ├── models/           # income_entry, month_stats, year_stats
    │   ├── providers/        # auth_refresh, auto_complete_key, category, expense_type_selector, home_navigation, year_stat
    │   └── widgets/          # shared text fields, selectors, day_expense, expense_details_screen, linked_flip_card, etc.
    │
    └── features/
        ├── analytics/        # provider, screens, widgets (KPIs, heatmap, trends, habits)
        ├── auth/             # auth_wraper, login, register, auth_provider
        ├── bank/             # data/model, datasource, repository, provider, screens, widgets
        ├── creditCardManagement/  # cards, billing cycles, payments, credit expenses
        ├── expense/          # core expense CRUD (datasource, models, repo, provider, screens, widgets)
        ├── export/           # PDF/Excel export provider + screen
        ├── history/          # history navigation, search, breakdowns
        ├── payment_reminder/ # SQLite reminders, sync, scheduler, dashboard/form/details
        └── setting/          # backup/restore/repair + settings page
```

---

## Architecture

Feature‑based **Clean Architecture** with a pragmatic layered split. Not every feature implements every layer, but the dominant pattern is:

```
presentation/   → screens/, widgets/, provider/ (ChangeNotifier)
domain/         → repository/ (abstract interfaces)
data/           → datasource/ (Firestore / SQLite), model/ (entities/DTOs), repository/ (impl)
```

**Key principles used in this codebase**

- **Single Firestore access point** for expenses: all expense CRUD goes through `ExpenseFirestoreDatasource`, and add/edit/delete run inside `runTransaction` (Firestore `runTransaction`) to keep denormalized stats consistent.
- **Denormalized aggregation**: `year_stats`, `months`, `creditYearlyStats` etc. are maintained alongside raw documents to make dashboards fast.
- **Repository interfaces** decouple providers from Firebase.
- **Service locator (`get_it`)** wires datasources → repositories → providers at startup.
- **Local‑first reminders**: reminders/occurrences/transactions live in SQLite and sync to Firestore through a queue (`PaymentReminderSyncService`), with `PaymentReminderScheduler` re‑arming local notifications.

---

## App Bootstrap Sequence

`lib/main.dart`:

```dart
WidgetsFlutterBinding.ensureInitialized();
await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
await SessionManager.instance.initialize();      // restores cached user + userRef
await AppPreferences.instance.init();            // SharedPreferences wrapper

if (!kIsWeb) {
  await Workmanager().initialize(callbackDispatcher);  // background export tasks
}

ServiceLocator.init();                           // register DI graph

unawaited(BillingCycleMaintenanceService.instance.runIfNeeded()); // credits reconcile

runApp(const MyApp());                           // MultiProvider + MaterialApp.router
```

`MyApp` builds a `MultiProvider` around `MaterialApp.router` using `AppPages.router` (GoRouter).

> Note: `PaymentReminderSyncService.startPeriodicSync()` and `NotificationService.init()` are currently **commented out** in `main.dart` (initialization is available but disabled), and `PaymentReminderProvider` is not registered globally in `MultiProvider` (commented) — see [Notes](#notes--known-quirks).

---

## Dependency Injection (get_it)

`ServiceLocator.init()` registers in strict order — **DataSources → Repositories → Providers**.

**DataSources**
- `ExpenseFirestoreDatasource`
- `CategoryDateSource`
- `BankDatasource`
- `CreditFirestoreDatasource`
- `HistoryDataSource`
- `PaymentReminderSyncService` (singleton)
- `PaymentReminderScheduler`

**Repositories**
- `ExpenseRepository` → `ExpenseRepositoryImpl`
- `CategoryRepo` → `CategoryRepoImpl`
- `BankRepository` → `BankRepositoryImpl`
- `CreditRepository` → `CreditRepositoryImpl`
- `HistoryRepository` → `HistoryRepositoryImpl`
- `PaymentReminderRepository` → `PaymentReminderRepositoryImpl(datasource, syncService, scheduler)`

**Providers** (all `registerFactory` unless noted)
- `AuthProvider`, `ExpenseProvider`, `CategoryProvider`, `ExportProvider`, `SettingsProvider`,
  `MonthExpensesProvider`, `AllExpensesProvider`, `BankProvider`, `CreditExpenseProvider`,
  `YearStatsProvider`, `HomeNavigationProvider`, `CreditCardAndBillingProvider`,
  `HistoryPageProvider`, `PaymentReminderProvider`
- `CreditCardDetailsProvider` → `registerFactoryParam<..., CreditCardModel, void>` (takes the card)

Global accessor: `final sl = GetIt.instance;` (`lib/core/services/service_loader_getIt.dart`).

---

## Routing

Routes are defined as constants in `AppRoutes` and wired in `AppPages` (`GoRouter`, `initialLocation: '/'`).

| Route constant | Path | Screen |
|---|---|---|
| `home` | `/` | `AuthWrapper` |
| `login` | `/login` | `LoginScreen` |
| `register` | `/register` | `RegisterScreen` |
| `expenseOverview` | `/expense-overview` | `ExpensesOverviewPageParticularDay` |
| `history` | `/history` | `HistoryScreen` |
| `monthlyExpenseList` | `/monthly-expense-list` | `MonthlyExpensePageHolidingList` |
| `monthlyExpense` | `/monthly-expense` | `MonthlyExpensePage` (extra: `(label, monthKey)`) |
| `expenseTypeBreakdown` | `/expense-type-breakdown` | `ExpenseTypeBreakdownScreen` (extra: `(ExpenseType, monthKey)`) |
| `bankMonthlyBreakdown` | `/bank-monthly-breakdown` | `BankMonthlyBreakdownScreen` (extra: year) |
| `searchExpense` | `/search-expense` | `SearchExpensesScreen` |
| `export` | `/export` | `ExportDataPage` |
| `analytics` | `/analytics` | `ExpenseAnalyticsScreen` (extra: year) |
| `maintenance` | `/maintenance` | `ExpenseMaintenancePage` |
| `bank` | `/bank` | `BankPage` |
| `bankForm` | `/bank-form` | `BankFormPage` |
| `bankDetails` | `/bank-details` | `BankAccountDetailScreen` (extra: `BankModel`) |
| `bankAnalysis` | `/bank-analysis` | `BankAnalysisScreen` (extra: `BankModel`) |
| `credit` | `/credit` | `CreditExpenseScreen` |
| `creditCards` | `/credit-cards` | `CreditCardScreen` |
| `creditForm` | `/credit-form` | `CreditCardFromPage` (extra: `CreditCardModel?`) |
| `creditDetails` | `/credit-details` | `CreditCardDetailsScreen` (proxy provider) |
| `creditPayment` | `/credit-payment` | `CreditPaymentScreen` (extra: `(card, cycle, isCurrent)`) |
| `billingDetails` | `/billing-details` | `BillingCycleDetailsScreen` (record extra) |
| `creditExpenseOverview` | `/credit-expense-overview` | `CreditExpensesOverviewPage` |
| `expenseDetail` | `/expense-details` | `ExpenseDetailsScreen` (widget as extra) |
| `paymentReminders` | `/payment-reminders` | `PaymentReminderDashboardScreen` |
| `paymentReminderForm` | `/payment-reminders/form` | `PaymentReminderFormScreen` (extra: `PaymentReminderModel?`) |
| `paymentReminderDetails` | `/payment-reminders/details` | `PaymentReminderDetailsScreen` (extra: reminderId) |
| `kpi` | `/kpi` | `KpiDetailScreen` (extra: `(AnalyticsProvider, KpiType)`) |
| `spendingHabits` | `/spending-habits` | `SpendingHabitsDetailScreen` |
| `monthlyTrend` | `/monthly-trend` | `MonthlyTrendDetailScreen` |
| `category` | `/category` | `CategoryDetailScreen` |
| `topExpenses` | `/top-expenses` | `TopExpensesDetailScreen` |
| `bankUsage` | `/bank-usage` | `BankUsageDetailScreen` |
| `savings` | `/savings` | `SavingsDetailScreen` |
| `behaviour` | `/behaviour` | `BehaviourDetailScreen` |
| `heatmap` | `/heatmap` | `HeatmapDetailScreen` |

Many detail routes pass typed arguments via `state.extra` (tuples/records, models, or a provider instance for analytics drill‑downs).

---

## State Management

### Global providers (`MultiProvider` in `main.dart`)

| Provider | Responsibility |
|---|---|
| `AuthProvider` | Firebase Auth: login, register, reset, verification |
| `ExpenseProvider` | Core expense CRUD, date selection, categories, balances |
| `CategoryProvider` | Expense categories (Firestore subcollection) |
| `BankProvider` | Banks, monthly budgets, entries, transfers |
| `CreditCardAndBillingProvider` | Credit cards + billing cycles |
| `CreditExpenseProvider` | Credit‑card expenses (proxy‑linked to billing provider) |
| `HomeNavigationProvider` | Home swipe index/PageController (`home_screen_index`) |
| `ExportProvider` | PDF/Excel export + workmanager tasks |
| `SettingsProvider` | Backup / restore / repair / verify |
| `MonthExpensesProvider` | Monthly expense stats |
| `AllExpensesProvider` | Flat all‑expenses stream + SharedPreferences cache |
| `YearStatsProvider` | Year‑level statistics with caching |

### Per‑screen providers

| Provider | Where |
|---|---|
| `CreditCardDetailsProvider` | Created per card via `registerFactoryParam`, rebuilt via `ChangeNotifierProxyProvider2` |
| `CreditCardPaymentProvider` | Created on `/credit-payment` with card + cycle |
| `HistoryPageProvider` | Created on `/history` |
| `AnalyticsProvider` | Created on analytics + passed to drill‑downs |
| `BankExpenseAnalysisProvider` | Per‑bank analysis screen |

---

## Features

1. **Authentication** — Email/password sign‑in, registration, email verification & password reset via Firebase Auth. `AuthWrapper` uses `authStateChanges()` to route between `LoginScreen` and the home shell.
2. **Home Shell** — `HomeScreen` hosts a swipeable `PageView` switching between the **Expense** view (index 0) and the **Credit Card** view (index 1); index persisted via `HomeNavigationProvider`.
3. **Expense CRUD** — Add / edit / delete expenses with title autocomplete, description, type, transaction type (cash/credit), and bank linkage. All writes are transactional and keep stats in sync.
4. **Expense Classification** — Three tiers: **Saving**, **Needed**, **Luxury**, each with its own color.
5. **Transaction Types** — `cash` / `credit`; credit expenses can be tied to a bank account.
6. **Balances & Banks** — Create/edit banks, track monthly totals, carried‑forward surplus, and this month's income; the special `cashBank` represents physical cash.
7. **Inter‑bank Transfers** — Move money between banks with `transfer_in` / `transfer_out` entries.
8. **Bank Analysis** — `BankExpenseAnalysisProvider` computes per‑bank spending, trends and breakdowns.
9. **Credit Card Management** — Multiple cards with limit, statement day, due day, active flag, current cycle, and historical limits.
10. **Billing Cycles** — Automatic cycle generation/maintenance (`BillingCycleMaintenanceService`), cycle totals split into saving/needed/luxury, paid status, and per‑cycle limit tracking.
11. **Credit Expenses** — Split‑aware credit expenses (`amount`, `split`, computed `personalAmount = amount / split`), locked to a billing cycle; supports edit/delete/pay.
12. **Credit Payments** — Record payments including expense amount, interest, late fee, GST, other charges, and total paid; links to a bank and billing cycle.
13. **History** — Year/month navigation, monthly drill‑down, per‑date detail, expense‑type breakdown, bank‑monthly breakdown, and search (title + min/max amount filters).
14. **Payment Reminders** — Recurring pay/receive reminders with flexible frequency, installments, notification mode (notification/alarm), and local scheduling. Stored in SQLite and synced to Firestore.
15. **Analytics** — Rich dashboard: KPIs, monthly trend, category breakdown, daily heatmap, bank usage, spending habits/weekday/hour patterns, savings rate, streaks, and top expenses — with many drill‑down screens.
16. **Export** — Generate PDF and Excel reports; runs in a background isolate via `workmanager` with progress notifications; open/share saved files.
17. **Backup / Restore / Repair** — Full user data backup to Firestore, restore, integrity verification, and repair tools.
18. **Settings** — Configuration screen for the above plus preferences.
19. **Local Caching** — `SharedPreferences` caching for fast/offline‑ish startup.
20. **Audio Feedback** — `AudioPlayerService` for short sound effects (bundled clips).

---

## Firestore Data Model

Root: `users/{uid}`. Collection name constants live in `CollectionName`.

```
users/{uid}/
├── expenses/{yyyy-MM-dd}/
│   └── items/{expenseId}          → { title, amount, type, description, createdAt,
│                                      transactionType, metadata }
├── year_stats/{yyyy}              → { year, grandTotal }
├── months/{yyyy-MM}               → monthly aggregates (saving/needed/luxury/totals)
├── categories/{categoryId}        → user expense categories
├── backups/{backupId}             → backup metadata / payload
├── expense_chunks/{chunkId}       → chunked export/backup payloads
├── incomes/{yyyy}                 → { year, amount }
│
├── bank/{bankId}                  → { id, bankName, addedDate }  (+ special cash bank)
│   └── monthAmount/{yyyy-MM}/
│       └── entries/{entryId}      → { amount, description, type (transfer_in|transfer_out),
│                                      targetBankId, sourceBankId, createdAt }
│
└── credit/                        → credit-card domain root
    ├── creditCards/{cardId}       → { creditCardId, cardName, bankName, creditLimit,
    │                                  statementDay, dueDay, isActive,
    │                                  currentBillingCycleId, createdAt, oldLimits }
    ├── billingCycle/{cycleId}     → { billingCycleId, startDate, endDate, status,
    │                                  totalAmount, createdAt, isPaid, saving, needed, luxury }
    ├── creditExpenses/{expenseId} → { id, title, amount, split, type, description,
    │                                  purchaseDate, createdAt }
    ├── creditYearlyStats/{yyyy}   → yearly credit aggregates
    └── creditCardPayment/{payId}  → { id, billingCycleId, bankId, bankName, expenseAmount,
                                       interest, lateFee, gst, otherCharges, totalPaid,
                                       expenseId, paymentDate, createdAt }
```

### Collection constants

`users`, `expenses`, `items`, `year_stats`, `months`, `categories`, `backups`, `expense_chunks`, `incomes`, `bank`, `monthAmount`, `entries`, `credit`, `creditCards`, `billingCycle`, `creditExpenses`, `creditYearlyStats`, `creditCardPayment`.

---

## Local SQLite (Payment Reminders)

Managed by `PaymentReminderDatasource`.

- **Database file:** `payment_reminders_$uid.db` (per‑user), schema version `1`.
- **Config:** `PRAGMA foreign_keys = ON`; tables created in `onCreate`.
- **Tables:** `payment_reminders`, `payment_occurrences`, `payment_transactions`, `reminder_sync_queue`

### Reminders sync (`PaymentReminderSyncService`)

- Local‑first writes enqueue pending changes as records of `{ entity_type, entity_id, operation }`.
- A periodic/background sync pushes queued changes to Firestore (startup call is currently commented out in `main.dart`).

### Money representation

Reminder amounts are stored in **minor units (paise)** as integers (`amountMinor`), with `currencyCode` defaulting to `INR`, and formatted with Indian digit grouping. Timezone defaults to **Asia/Kolkata**.

---

## Scheduling & Notifications

### `PaymentReminderScheduler`

- Generates future occurrences for a **120‑day horizon**, capped at **400** generated instances.
- Notification IDs start at a base of **700000**; at most **50** notifications scheduled at once.
- Re‑arms local notifications after boot/reboot via the Android boot receiver.

### `NotificationService`

- Initializes `flutter_local_notifications` with `timezone`/`flutter_timezone`.
- Android channel: `export_channel` (used for export progress/completion).
- Uses `notification_icon` as the default notification icon.
- Supports tap payloads like `occurrence:<id>` (handled to deep‑link into `/payment-reminders` — wiring present but commented in `main.dart`).

---

## Credit Card Billing Engine

- **`BillingCycleMaintenanceService`** (singleton) reconciles active cards' billing cycles on app start (`runIfNeeded()`), tracking last success per user in SharedPreferences under key prefix `billing_cycle_last_success_date_`.
- Cycles carry status (`active` / `closed` / `upcoming`), date range, `totalAmount`, and saving/needed/luxury splits, plus `isPaid`.
- **Payment allocation:** `CreditCardPaymentProvider` splits a payment across expense, interest, late fee, GST, other charges and records the total; linked to a bank and billing cycle.
- **Personal amount:** for split expenses, each item exposes `personalAmount = amount / split`.

---

## Export Pipeline

- `ExportProvider` supports `ExportType.pdf` and `ExportType.excel`.
- Heavy generation is dispatched to a **Workmanager** background task (`exportTask` via `callbackDispatcher`), initialized on non‑web platforms.
- Progress/completion surfaced via local notifications (`export_channel`).
- Output files are saved with `path_provider`, then opened/shared using `open_file` / `share_plus` / `file_picker`.
- PDF uses `pdf` and `syncfusion_flutter_pdf`; spreadsheets use `excel`.

---

## Analytics

`AnalyticsProvider` computes a rich `AnalyticsState` (`loading` / `empty` / `loaded`) including:

- Totals and per‑month totals
- Category totals
- Bank usage
- Daily totals (for heatmap)
- Top expenses
- Monthly savings rate
- Weekday and hourly spending patterns
- Streaks

Drill‑down detail screens (KPIs, spending habits, monthly trend, category, top expenses, bank usage, savings, behaviour, heatmap) receive the provider via `state.extra` or construct their own.

---

## Models

| Model | Location | Key fields |
|---|---|---|
| `ExpenseItem` | `features/expense/data/model/expense_items.dart` | id, dateId, title, amount, type, description, createdAt, transactionType, metadata |
| `ExpenseDay` | `features/expense/data/model/expense_model.dart` | dateId, total |
| `AddExpenseRequest` / `EditExpenseRequest` / `DeleteExpenseRequest` | `features/expense/data/model/` | request DTOs |
| `DailyExpenseSummary` | `features/expense/data/model/` | daily aggregate |
| `BankModel` | `features/bank/data/model/bank_model.dart` | id, bankName, addedDate (+ static `cashBank`) |
| `BankMonthModel` | `features/bank/data/model/bank_month_model.dart` | id (yyyy‑MM), totalAdded, currentAmount, surplusPreviousMonth, incomeThisMonth |
| `BankMonthEntry` | `features/bank/data/model/bank_month_entry_model.dart` | id, amount, description, type, targetBankId, sourceBankId |
| `CreditCardModel` | `features/creditCardManagement/data/model/credit_card.dart` | creditCardId, cardName, bankName, creditLimit, statementDay, dueDay, isActive, currentBillingCycleId, createdAt, oldLimits |
| `BillingCycleModel` | `.../billing_cycle_model.dart` | billingCycleId, startDate, endDate, status, totalAmount, createdAt, isPaid, saving, needed, luxury |
| `CreditCardExpenseItem` | `.../credit_card_expense_item_model.dart` | id, title, amount, split, type, description, purchaseDate, createdAt, `personalAmount` |
| `CreditPayment` | `.../credit_payment.dart` | id, billingCycleId, bankId, bankName, expenseAmount, interest, lateFee, gst, otherCharges, totalPaid, expenseId, paymentDate, createdAt |
| `CreditOverview` | `.../credit_overview.dart` | cards, currentCycles, cycleHistory, cycleLimit |
| `CreditCardParams` | `.../credit_card_params.dart` | card request params |
| `PaymentReminderModel` | `features/payment_reminder/data/model/` | id, title, personName, amountMinor, currencyCode, direction, frequency, intervalCount, startDate, endDate, totalInstallments, reminderHour/Minute, notificationMode, message, notificationEnabled, status, timezoneId |
| `PaymentOccurrenceModel` | `.../payment_occurrence_model.dart` | id, reminderId, dueAt, amountMinor, paidMinor, status, notificationId, notificationScheduledAt (+ remaining) |
| `PaymentTransactionModel` | `.../payment_transction_model.dart` | id, reminderId, occurrenceId, amountMinor, paymentDate, note, createdAt |
| `YearStats` | `shared/models/year_stats.dart` | year, grandTotal |
| `MonthStats` | `shared/models/month_stats.dart` | month, saving, needed, luxury, grandTotal |
| `IncomeEntry` | `shared/models/income_entry.dart` | year, amount |

---

## Enums

| Enum | Location | Values |
|---|---|---|
| `ExpenseType` | `shared/enums/expense_type.dart` | `saving`, `needed`, `luxury` |
| `TransactionTypeEnum` | `shared/enums/transaction_type_enum.dart` | `credit`, `cash` |
| `BillingCycleStatus` | `shared/enums/billing_cycle_status.dart` | `active`, `closed`, `upcoming` |
| `PaymentDirection` | `shared/enums/payment_reminder/payment_direction.dart` | `pay`, `receive` |
| `ReminderFrequency` | `.../reminder_frequerncy.dart` | `once`, `daily`, `weekly`, `monthly`, `yearly`, `custom` |
| `NotificationMode` | `.../notification_mode.dart` | `notification`, `alarm` |
| `OccurrenceStatus` | `.../ocurrance_status.dart` | `upcoming`, `due`, `overdue`, `partiallyPaid`, `paid`, `skipped`, `cancelled` |
| `ReminderStatus` | `.../reminder_status.dart` | `active`, `paused`, `completed`, `ended` |

---

## Theme

Dark‑only palette centralized in `core/theme/app_color.dart` (`AppColor`).

| Role | Color |
|---|---|
| Primary / accent | `#64FFDA` (teal) |
| Background | `#121212` |
| Surface | `#1E1E1E` |
| Card bg / border | `#2C2C2C` / `#3C3C3C` |
| Luxury / Needed / Saving | `#FF6B6B` / `#FF9A3C` / `#51CF66` |
| Success | `#4CAF50` |
| Text primary / secondary / grey | white / white70 / `#9AA0A6` |

**Credit‑card theme** is a premium monochrome/graphite set (`creditPrimary #1A1A1A`, `creditDark #000000`, `creditAccent #E8E8E8`, etc.) with five rotating card palettes — **Obsidian, Graphite, Platinum Frost, Onyx Steel, Pearl Noir** — selected deterministically via `AppColor.paletteFor(seed)`.

Also includes analytics palettes, heatmap shades (`#1A1A2E` → `#0A9090`), and gold/silver/bronze medal colors.

---

## Android Permissions & Manifest

`android/app/src/main/AndroidManifest.xml`:

- `WAKE_LOCK`
- `FOREGROUND_SERVICE`
- `POST_NOTIFICATIONS`
- `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`
- `RECEIVE_BOOT_COMPLETED`
- `SCHEDULE_EXACT_ALARM`

Manifest wiring:
- `MainActivity`: `launchMode="singleTop"`, `taskAffinity=""`, `windowSoftInputMode="adjustResize"`.
- Default notification icon meta‑data → `@drawable/notification_icon`.
- WorkManager `InitializationProvider` merged.
- `flutter_local_notifications` receivers: `ScheduledNotificationReceiver` and `ScheduledNotificationBootReceiver` (boot / package replaced / quickboot intents).
- `PROCESS_TEXT` query intent preserved for Flutter engine.

Firebase Android config: `android/app/google-services.json` is present.

---

## Build Configuration

`android/app/build.gradle.kts`:

- `compileOptions` / Kotlin target: Java **11**.
- `coreLibraryDesugaring` with `com.android.tools:desugar_jdk_libs:2.1.4`.
- Release: `minifyEnabled true`, `shrinkResources true`, using `proguard-rules.pro`.

Toolchain (from wrapper / settings):

| Tool | Version |
|---|---|
| Gradle wrapper | `8.11.1` |
| Android Gradle Plugin | `8.7.3` |
| Kotlin | `2.1.0` |
| Google Services plugin | `4.3.15` |

Platform hosts present: **Android, iOS, Web, Windows, macOS, Linux**. Web metadata (`web/manifest.json`) uses background/theme `#0175C2`. Launcher icons generated by `flutter_launcher_icons` from `assets/icon/app_icon.png` (Android min SDK 21).

---

## Assets

Declared in `pubspec.yaml`:

```yaml
assets:
  - assets/audio/bhaag_yehasa_audio.mp3
  - assets/audio/fahhhhh.mp3
```

- `assets/audio/*` — short sound effects played by `AudioPlayerService`.
- `assets/icon/app_icon.png` — source for launcher icon generation.

---

## Getting Started

### Prerequisites

- Flutter SDK on the **stable** channel
- Dart SDK `^3.8.1`
- A configured Firebase project (`my-expences-proj`)

### Setup

```bash
flutter pub get
# Regenerate Firebase options (only if you change projects):
# flutterfire configure
flutter run
```

### Run targets

```bash
flutter run -d android
flutter run -d windows
flutter run -d chrome
```

### Build

```bash
flutter build apk --release
flutter build appbundle --release
flutter build ios --release
flutter build web --release
```

### Analyze / test

```bash
flutter analyze
flutter test
```

> `analysis_options.yaml` includes `package:flutter_lints/flutter.yaml`.

---

## Project Stats

| Metric | Value |
|---|---|
| Dart files (`lib/`) | 181 |
| Total Dart source size | ~1.24 MB |
| Features | 9 (auth, expense, bank, creditCardManagement, payment_reminder, analytics, export, history, setting) |
| Firestore collections | 19 constants |
| Global providers | 12 registered in `MultiProvider` |
| Named routes | 37 |
| Local SQLite tables | 4 (reminders, occurrences, transactions, sync queue) |
| Platforms | 6 (android, ios, web, windows, macos, linux) |

---

## Notes & Known Quirks

- **Commented startup wiring:** In `lib/main.dart`, `PaymentReminderSyncService.startPeriodicSync()`, `NotificationService.init()` (and its tap handler) are commented out, and `PaymentReminderProvider` is not registered globally. Reminder screens construct their provider where needed.
- **`SettingsProvider` naming:** the settings provider class is `SettingsProvider` (in `features/setting/provider/setting_provider.dart`), while the feature folder/screen are named `setting`.
- **Deferred / removed code:** older income‑related methods in `ExpenseFirestoreDatasource` were removed; the app focuses on expenses, banks, credits, and reminders.
- **Stale test:** `test/widget_test.dart` still references a `MyApp` counter scaffold that does not match the real app, so `flutter test` may fail until it is updated or removed.
- **Per‑user scoping:** all Firestore paths are under `users/{uid}`; `SessionManager` owns the current user and `userRef`, and `requireUid` guards data access.

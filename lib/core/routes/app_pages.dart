import 'package:expence_app/features/creditCardManagement/presentation/provider/credit_expense_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/analytics/data/model/category_details_breakdown_model.dart';
import '../../features/analytics/provider/analytics_provider.dart';
import '../../features/analytics/screens/anaylitcs_scree.dart';
import '../../features/analytics/widgets/all_detail_screens.dart';
import '../../features/analytics/widgets/category_details_screen.dart';
import '../../features/analytics/widgets/kpi_detail_screen.dart';
import '../../features/auth/presentation/screen/auth_wraper.dart';
import '../../features/auth/presentation/screen/login_screen.dart';
import '../../features/auth/presentation/screen/register_screen.dart';
import '../../features/bank/data/model/bank_model.dart';
import '../../features/bank/presentation/screens/bank_account_details_screen.dart';
import '../../features/bank/presentation/screens/bank_analysis_screen.dart';
import '../../features/bank/presentation/screens/bank_form_page.dart';
import '../../features/bank/presentation/screens/bank_list_page.dart';
import '../../features/bank/presentation/widgets/bank_month_entires.dart';
import '../../features/creditCardManagement/data/model/billing_cycle_model.dart';
import '../../features/creditCardManagement/data/model/credit_card.dart';
import '../../features/creditCardManagement/data/model/credit_card_expense_item_model.dart';
import '../../features/creditCardManagement/presentation/provider/credit_card_and_billing_provider.dart';
import '../../features/creditCardManagement/presentation/provider/credit_card_details_provider.dart';
import '../../features/creditCardManagement/presentation/provider/credit_card_payment_provider.dart';
import '../../features/creditCardManagement/presentation/screens/billing_detials_screen.dart';
import '../../features/creditCardManagement/presentation/screens/credit_card_detials_screen.dart';
import '../../features/creditCardManagement/presentation/screens/credit_card_from_page.dart';
import '../../features/creditCardManagement/presentation/screens/credit_card_screen.dart';
import '../../features/creditCardManagement/presentation/screens/credit_expense_overview_screen.dart';
import '../../features/creditCardManagement/presentation/screens/credit_expense_screen.dart';
import '../../features/creditCardManagement/presentation/screens/credit_payment_screen.dart';
import '../../features/expense/data/model/expense_items.dart';
import '../../features/expense/presentation/screens/expense_particular_day_overView.dart';
import '../../features/export/presentation/screens/export_data_page.dart';
import '../../features/history/presentation/provider/history_page_provider.dart';
import '../../features/history/presentation/screens/history_screen.dart';
import '../../features/history/presentation/widgets/bank_monthly_break_down_screen.dart';
import '../../features/history/presentation/widgets/expense_type_breakdown_screen.dart';
import '../../features/history/presentation/widgets/month_list_page.dart';
import '../../features/history/presentation/widgets/monthly_expense_page.dart';
import '../../features/history/presentation/widgets/search_expance_screen.dart';
import '../../features/income/presentation/providers/income_provider.dart';
import '../../features/income/presentation/screens/income_screen.dart';
import '../../features/payment_reminder/data/model/payment_reminder_model.dart';
import '../../features/payment_reminder/presentation/screen/payment_reminder_dashboard_screen.dart';
import '../../features/payment_reminder/presentation/screen/payment_reminder_details_screen.dart';
import '../../features/payment_reminder/presentation/screen/payment_reminder_form_screen.dart';
import '../../features/setting/screens/setting_page.dart';
import '../../shared/enums/expense_type.dart';
import '../../shared/widgets/expense_details_screen.dart';
import '../services/service_loader_getIt.dart';
import 'app_routes.dart';

class AppPages {
  static final GoRouter router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      // Auth
      GoRoute(path: AppRoutes.home, builder: (_, __) => const AuthWrapper()),
      GoRoute(path: AppRoutes.login, builder: (_, __) => const LoginScreen()),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, __) => const RegisterScreen(),
      ),

      // Expense
      GoRoute(
        path: AppRoutes.expenseOverview,
        builder: (_, __) => const ExpensesOverviewPageParticularDay(),
      ),

      // History
      GoRoute(
        path: AppRoutes.history,
        builder: (context, state) {
          return ChangeNotifierProvider<HistoryPageProvider>(
            create: (_) => sl<HistoryPageProvider>(),
            child: const HistoryScreen(),
          );
        },
      ),

      GoRoute(
        path: AppRoutes.monthlyExpenseList,
        builder: (_, __) => const MonthlyExpensePageHolidingList(),
      ),
      GoRoute(
        path: AppRoutes.monthlyExpense,
        builder: (context, state) {
          final (label, monthKey) = state.extra! as (String, String);
          return MonthlyExpensePage(label: label, monthKey: monthKey);
        },
      ),
      GoRoute(
        path: AppRoutes.expenseTypeBreakdown,
        builder: (context, state) {
          final (type, monthKey) = state.extra! as (ExpenseType, String);
          return ExpenseTypeBreakdownScreen(type: type, monthKey: monthKey);
        },
      ),
      GoRoute(
        path: AppRoutes.bankMonthlyBreakdown,
        builder: (context, state) =>
            BankMonthlyBreakdownScreen(year: state.extra! as String),
      ),
      GoRoute(
        path: AppRoutes.searchExpense,
        builder: (_, __) => const SearchExpensesScreen(),
      ),
      GoRoute(
        path: AppRoutes.export,
        builder: (_, __) => const ExportDataPage(),
      ),
      GoRoute(
        path: AppRoutes.analytics,
        builder: (context, state) =>
            ExpenseAnalyticsScreen(year: state.extra! as String),
      ),
      GoRoute(
        path: AppRoutes.maintenance,
        builder: (_, __) => const ExpenseMaintenancePage(),
      ),

      // Bank
      GoRoute(path: AppRoutes.bank, builder: (_, __) => const BankPage()),
      GoRoute(
        path: AppRoutes.bankForm,
        builder: (_, __) => const BankFormPage(),
      ),
      GoRoute(
        path: AppRoutes.bankDetails,
        builder: (context, state) =>
            BankAccountDetailScreen(bank: state.extra! as BankModel),
      ),
      GoRoute(
        path: AppRoutes.bankAnalysis,
        builder: (context, state) =>
            BankAnalysisScreen(bank: state.extra! as BankModel),
      ),

      // Credit Card
      GoRoute(
        path: AppRoutes.credit,
        builder: (_, __) => const CreditExpenseScreen(),
      ),
      GoRoute(
        path: AppRoutes.creditCards,
        builder: (_, __) => const CreditCardScreen(),
      ),
      GoRoute(
        path: AppRoutes.creditForm,
        builder: (context, state) {
          final card = state.extra as CreditCardModel?; // null = add mode
          return CreditCardFromPage(card: card);
        },
      ),

      GoRoute(
        path: AppRoutes.creditDetails,
        builder: (context, state) {
          final creditCard = state.extra! as CreditCardModel;

          return ChangeNotifierProxyProvider2<
            CreditCardAndBillingProvider,
            CreditExpenseProvider,
            CreditCardDetailsProvider
          >(
            key: ValueKey(creditCard.creditCardId),

            create: (_) => sl<CreditCardDetailsProvider>(param1: creditCard),

            update:
                (context, billingProvider, expenseProvider, detailsProvider) {
                  return detailsProvider!..updateSources(
                    billingProvider: billingProvider,
                    expenseProvider: expenseProvider,
                  );
                },

            child: const CreditCardDetailsScreen(),
          );
        },
      ),

      // payment screen.dart
      // app_pages.dart
      GoRoute(
        path: AppRoutes.creditPayment,
        builder: (context, state) {
          final (card, cycle, isCurrent) =
              state.extra as (CreditCardModel, BillingCycleModel, bool);

          return ChangeNotifierProvider(
            create: (_) => CreditCardPaymentProvider(
              repository: sl(),
              expenseRepository: sl(),
              creditCard: card,
              billingCycleModel: cycle,
            ),
            child: const CreditPaymentScreen(),
          );
        },
      ),
      // GoRoute(
      //   path: AppRoutes.billingDetails,
      //   builder: (context, state) {
      //     final args =
      //         state.extra
      //             as ({
      //               CreditCardModel creditCard,
      //               String billingCycleId,
      //               CreditCardDetailsProvider detailsProvider,
      //             });
      //
      //     return ChangeNotifierProvider<CreditCardDetailsProvider>.value(
      //       value: args.detailsProvider,
      //       child: BillingCycleDetailsScreen(
      //         creditCard: args.creditCard,
      //         billingCycleId: args.billingCycleId,
      //       ),
      //     );
      //   },
      // ),

      GoRoute(
        path: AppRoutes.billingDetails,
        builder: (context, state) {
          final args = state.extra as ({
          CreditCardModel creditCard,
          String billingCycleId,
          CreditCardDetailsProvider? detailsProvider,
          });

          final existingProvider = args.detailsProvider;

          if (existingProvider != null) {
            return ChangeNotifierProvider<CreditCardDetailsProvider>.value(
              value: existingProvider,
              child: BillingCycleDetailsScreen(
                creditCard: args.creditCard,
                billingCycleId: args.billingCycleId,
              ),
            );
          }

          return ChangeNotifierProxyProvider2<
              CreditCardAndBillingProvider,
              CreditExpenseProvider,
              CreditCardDetailsProvider>(
            create: (_) => sl<CreditCardDetailsProvider>(
              param1: args.creditCard,
            ),
            update: (context, billingProvider, expenseProvider, detailsProvider) {
              return detailsProvider!
                ..updateSources(
                  billingProvider: billingProvider,
                  expenseProvider: expenseProvider,
                );
            },
            child: BillingCycleDetailsScreen(
              creditCard: args.creditCard,
              billingCycleId: args.billingCycleId,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.creditExpenseOverview,
        builder: (_, __) => const CreditExpensesOverviewPage(),
      ),

      // Income
      GoRoute(
        path: AppRoutes.income,
        builder: (context, state) {
          return ChangeNotifierProvider<IncomeProvider>(
            create: (_) => sl<IncomeProvider>(),
            child: const IncomeScreen(),
          );
        },
      ),

      // Analytics Details (provider passed via extra)
      GoRoute(
        path: AppRoutes.kpi,
        builder: (context, state) {
          final (provider, type) = state.extra! as (AnalyticsProvider, KpiType);
          return ChangeNotifierProvider.value(
            value: provider,
            child: KpiDetailScreen(kpiType: type),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.spendingHabits,
        builder: (context, state) => ChangeNotifierProvider.value(
          value: state.extra! as AnalyticsProvider,
          child: const SpendingHabitsDetailScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.monthlyTrend,
        builder: (context, state) => ChangeNotifierProvider.value(
          value: state.extra! as AnalyticsProvider,
          child: const MonthlyTrendDetailScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.category,
        builder: (context, state) => ChangeNotifierProvider.value(
          value: state.extra! as AnalyticsProvider,
          child: const CategoryDetailScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.topExpenses,
        builder: (context, state) => ChangeNotifierProvider.value(
          value: state.extra! as AnalyticsProvider,
          child: const TopExpensesDetailScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.bankUsage,
        builder: (context, state) => ChangeNotifierProvider.value(
          value: state.extra! as AnalyticsProvider,
          child: const BankUsageDetailScreen(),
        ),
      ),

      GoRoute(
        path: AppRoutes.bankMonthEntries,
        builder: (context, state) {
          final (bankId, monthId) = state.extra! as (String, String);
          return BankMonthEntriesScreen(bankId: bankId, monthId: monthId);
        },
      ),

      GoRoute(
        path: AppRoutes.savings,
        builder: (context, state) => ChangeNotifierProvider.value(
          value: state.extra! as AnalyticsProvider,
          child: const SavingsDetailScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.behaviour,
        builder: (context, state) => ChangeNotifierProvider.value(
          value: state.extra! as AnalyticsProvider,
          child: const BehaviourDetailScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.heatmap,
        builder: (_, __) => ChangeNotifierProvider(
          create: (_) => sl<AnalyticsProvider>(),
          child: const HeatmapDetailScreen(),
        ),
      ),

      GoRoute(
        path: AppRoutes.categoryDetails,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};

          return CategoryDetailScreen(
            normalExpenses:
            (extra[CategoryExpenseSource.normal.name] as List<ExpenseItem>?) ??
                const [],

            creditCardExpenses:
            (extra[CategoryExpenseSource.creditCard.name]
            as List<CreditExpenseItem>?) ??
                const [],
          );
        },
      ),

      GoRoute(
        path: AppRoutes.expenseDetail,
        builder: (context, state) {
          return state.extra as ExpenseDetailsScreen;
        },
      ),


      // Payment Reminders
      GoRoute(
        path: AppRoutes.paymentReminders,
        builder: (_, __) => const PaymentReminderDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.paymentReminderForm,
        builder: (_, s) => PaymentReminderFormScreen(
          existing: s.extra as PaymentReminderModel?,
        ),
      ),
      GoRoute(
        path: AppRoutes.paymentReminderDetails,
        builder: (_, s) => PaymentReminderDetailsScreen(
          reminderId: s.extra as String,
        ),
      ),

    ],
  );
}

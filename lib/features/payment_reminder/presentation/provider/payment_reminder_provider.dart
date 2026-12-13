
import 'package:flutter/foundation.dart';

import '../../../../shared/enums/payment_reminder/reminder_status.dart';
import '../../data/model/payment_reminder_model.dart';
import '../../data/model/payment_occurrence_model.dart';
import '../../data/model/payment_transction_model.dart';
import '../../data/repository/payment_reminder_helpers.dart';
import '../../domain/repository/payment_reminder_repo.dart';

class PaymentReminderProvider extends ChangeNotifier {
  PaymentReminderProvider({
    required PaymentReminderRepository repository,
  }) : _repository = repository;

  final PaymentReminderRepository _repository;

  // ------------------------------------------
  // STATE
  // ------------------------------------------

  bool _initialized = false;
  bool _loadedOnce = false;
  bool _isDetailsLoading = false;
  bool _disposed = false;
  int _detailsRequest = 0;

  List<PaymentReminderModel> _reminders = [];

  List<PaymentOccurrenceModel> _upcomingOccurrences = [];

  List<PaymentOccurrenceModel> _selectedOccurrences = [];

  List<PaymentTransactionModel> _paymentHistory = [];

  PaymentReminderModel? _selectedReminder;

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isSyncing = false;

  String? _errorMessage;

  Map<String, PaymentReminderModel> _reminderIndex = const {};

  bool get hasLoadedOnce => _loadedOnce;
  bool get isDetailsLoading => _isDetailsLoading;

  PaymentReminderModel? reminderOf(String id) => _reminderIndex[id];

  // ------------------------------------------
  // GETTERS
  // ------------------------------------------

  int get activeReminders =>
      _reminders.where((r) => r.status == ReminderStatus.active).length;

  int get pausedReminders =>
      _reminders.where((r) => r.status == ReminderStatus.paused).length;

  int get totalOverduePayments => _upcomingOccurrences.where((o) => o.isOverdue()).length;

  int _pendingMinor({required bool outgoing}) => _upcomingOccurrences
      .where((o) => reminderOf(o.reminderId)?.direction.isOutgoing == outgoing)
      .fold<int>(0, (sum, o) => sum + o.remainingMinor);

  int get pendingToPayMinor => _pendingMinor(outgoing: true);
  int get pendingToReceiveMinor => _pendingMinor(outgoing: false);

  List<PaymentReminderModel> get reminders => _reminders;

  List<PaymentOccurrenceModel> get upcomingOccurrences =>
      _upcomingOccurrences;

  List<PaymentOccurrenceModel> get selectedOccurrences =>
      _selectedOccurrences;

  List<PaymentTransactionModel> get paymentHistory =>
      _paymentHistory;

  PaymentReminderModel? get selectedReminder =>
      _selectedReminder;

  bool get isLoading => _isLoading;

  bool get isSaving => _isSaving;

  bool get isSyncing => _isSyncing;

  String? get errorMessage => _errorMessage;

  bool get hasReminders => _reminders.isNotEmpty;

  // ------------------------------------------
  // DASHBOARD SUMMARY
  // ------------------------------------------

  int get totalReminders => _reminders.length;


  int get totalUpcomingPayments =>
      _upcomingOccurrences.length;


  int get totalPendingAmountMinor {
    return _upcomingOccurrences.fold<int>(
      0,
          (total, occurrence) =>
      total + occurrence.remainingMinor,
    );
  }

  // ------------------------------------------
  // INITIAL LOAD / DASHBOARD
  // ------------------------------------------

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();



    try {
      // loadDashboard: set the flag only after a successful load
      await Future.wait([loadReminders(notify: false), loadUpcomingOccurrences(notify: false)]);
      _loadedOnce = true;
    } catch (e) {
      _setError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ------------------------------------------
  // REMINDERS
  // ------------------------------------------


  PaymentOccurrenceModel? nextOccurrenceOf(String reminderId) {
    for (final o in _upcomingOccurrences) {
      if (o.reminderId == reminderId) return o;
    }
    return null;
  }


  Future<void> loadReminders({
    bool notify = true,
  }) async {
    try {
      _reminders = await _repository.getAllReminders();
      _reminderIndex = {for (final r in _reminders) r.id: r};

      if (notify) {
        notifyListeners();
      }
    } catch (e) {
      _setError(e);
      rethrow;
    }
  }

  Future<void> createReminder(
      PaymentReminderModel reminder,
      ) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.createReminder(reminder);

      await loadReminders(notify: false);
      await loadUpcomingOccurrences(notify: false);
    } catch (e) {
      _setError(e);
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> updateReminder(
      PaymentReminderModel reminder,
      ) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.updateReminder(reminder);

      await loadReminders(notify: false);

      if (_selectedReminder?.id == reminder.id) {
        await loadReminderDetails(reminder.id);
      }

      await loadUpcomingOccurrences(notify: false);
    } catch (e) {
      _setError(e);
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<PaymentReminderModel?> getReminder(
      String reminderId,
      ) async {
    try {
      return await _repository.getReminder(reminderId);
    } catch (e) {
      _setError(e);
      rethrow;
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  // ------------------------------------------
  // SELECTED REMINDER DETAILS
  // ------------------------------------------

  Future<void> loadReminderDetails(String reminderId) async {
    final request = ++_detailsRequest;
    _isDetailsLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.getReminder(reminderId),
        _repository.getOccurrences(reminderId),
        _repository.getPaymentHistory(reminderId),
      ]);
      if (request != _detailsRequest) return; // a newer request replaced this one

      final reminder = results[0] as PaymentReminderModel?;
      if (reminder == null) throw StateError('Payment reminder not found');

      _selectedReminder = reminder;
      _selectedOccurrences = results[1] as List<PaymentOccurrenceModel>;
      _paymentHistory = results[2] as List<PaymentTransactionModel>;
    } catch (e) {
      if (request == _detailsRequest) _setError(e);
      rethrow;
    } finally {
      if (request == _detailsRequest) {
        _isDetailsLoading = false;
        notifyListeners();
      }
    }
  }

  void clearSelectedReminder() {
    _selectedReminder = null;
    _selectedOccurrences = [];
    _paymentHistory = [];
    _errorMessage = null;

    notifyListeners();
  }

  // ------------------------------------------
  // OCCURRENCES
  // ------------------------------------------

  Future<void> loadUpcomingOccurrences({
    bool notify = true,
  }) async {
    try {
      _upcomingOccurrences =
      await _repository.getUpcomingOccurrences();

      if (notify) {
        notifyListeners();
      }
    } catch (e) {
      _setError(e);
      rethrow;
    }
  }

  Future<void> loadOccurrences(
      String reminderId,
      ) async {
    try {
      _selectedOccurrences =
      await _repository.getOccurrences(reminderId);

      notifyListeners();
    } catch (e) {
      _setError(e);
      rethrow;
    }
  }

  // ------------------------------------------
  // PAYMENT TRANSACTIONS
  // ------------------------------------------

  Future<void> recordPayment({
    required PaymentTransactionModel payment,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.recordPayment(payment: payment);

      // Refresh the selected reminder details.
      if (_selectedReminder?.id == payment.reminderId) {
        await loadReminderDetails(payment.reminderId);
      }

      // Refresh dashboard data.
      await loadUpcomingOccurrences(notify: false);
      await loadReminders(notify: false);
    } catch (e) {
      _setError(e);
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> loadPaymentHistory(
      String reminderId,
      ) async {
    try {
      _paymentHistory =
      await _repository.getPaymentHistory(reminderId);

      notifyListeners();
    } catch (e) {
      _setError(e);
      rethrow;
    }
  }

  // ------------------------------------------
  // FIREBASE SYNCHRONIZATION
  // ------------------------------------------

  Future<void> syncPendingChanges() async {
    if (_isSyncing) return;

    _isSyncing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.syncPendingChanges();
    } catch (e) {
      _setError(e);
      rethrow;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  // ------------------------------------------
  // REFRESH
  // ------------------------------------------

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _repository.prepare();
    } catch (e) {
      _setError(e);
    }
    await loadDashboard();
  }

  Future<void> refresh() async {
    try {
      await _repository.prepare();
    } catch (e) {
      _setError(e);
    }
    await loadDashboard();
    if (_selectedReminder != null) await loadReminderDetails(_selectedReminder!.id);
  }

  Future<void> setReminderStatus(PaymentReminderModel r, ReminderStatus s) =>
      updateReminder(r.withStatus(s));

  Future<void> payOccurrence({
    required PaymentOccurrenceModel occurrence,
    required int amountMinor,
    required DateTime paymentDate,
    String? note,
  }) {
    final trimmed = note?.trim();
    return recordPayment(
      payment: PaymentTransactionModel(
        id: newEntityId(),
        reminderId: occurrence.reminderId,
        occurrenceId: occurrence.id,
        amountMinor: amountMinor,
        paymentDate: paymentDate,
        note: (trimmed == null || trimmed.isEmpty) ? null : trimmed,
        createdAt: DateTime.now(),
      ),
    );
  }



  // ------------------------------------------
  // ERROR HANDLING
  // ------------------------------------------

  void _setError(Object error) {
    _errorMessage = error.toString();
    debugPrint('PaymentReminderProvider: $error');
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

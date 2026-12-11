import 'package:expence_app/features/creditCardManagement/data/model/billing_cycle_model.dart';
import 'package:expence_app/features/creditCardManagement/data/model/credit_card.dart';
import 'package:expence_app/features/creditCardManagement/domain/repository/credit_repo.dart';
import 'package:expence_app/features/expense/domain/repository/expense_repository.dart';
import 'package:flutter/cupertino.dart';

import '../../../bank/data/model/bank_model.dart';
import '../../data/model/credit_payment.dart';

/// Whether a charge field (interest / GST / other charges) is being
/// entered as a flat amount or as a percentage of the expense amount.
enum AmountInputMode { amount, percentage }

class CreditCardPaymentProvider extends ChangeNotifier {
  CreditCardPaymentProvider({
    required CreditRepository repository,
    required ExpenseRepository expenseRepository,
    required CreditCardModel creditCard,
    required BillingCycleModel billingCycleModel,
  }) : _creditRepository = repository,
       _expenseRepository = expenseRepository,
       _creditCard = creditCard,
       _billingCycleModel = billingCycleModel {
    expenseAmountCtrl.addListener(_onExpenseAmountChanged);
    interestCtrl.addListener(updateTheTotalAmountIfOtherValueChange);
    lateFeeCtrl.addListener(updateTheTotalAmountIfOtherValueChange);
    gstCtrl.addListener(updateTheTotalAmountIfOtherValueChange);
    otherChargesCtrl.addListener(updateTheTotalAmountIfOtherValueChange);

    _selectedBank = cashBank;

    paymentScreenFieldInit();
    // populateCreditPaymentDetails();
  }

  final CreditCardModel? _creditCard;

  CreditCardModel get creditCard => _creditCard!;

  final CreditRepository _creditRepository;
  final ExpenseRepository _expenseRepository;

  final BillingCycleModel _billingCycleModel;

  BillingCycleModel get billingCycleModel => _billingCycleModel;

  BankModel? _selectedBank;

  BankModel? get selectedBank => _selectedBank;

  DateTime _paymentDate = DateTime.now();

  DateTime get paymentDate => _paymentDate;

  bool _isSubmitting = false;

  bool get isSubmitting => _isSubmitting;

  String? _errorMessage;

  String? get errorMessage => _errorMessage;

  final formKey = GlobalKey<FormState>();
  final TextEditingController expenseAmountCtrl = TextEditingController();
  final TextEditingController interestCtrl = TextEditingController();
  final TextEditingController lateFeeCtrl = TextEditingController();
  final TextEditingController gstCtrl = TextEditingController();
  final TextEditingController otherChargesCtrl = TextEditingController();
  final TextEditingController totalPaidCtrl = TextEditingController();

  // ── Percentage-mode support ─────────────────────────────────────────
  final TextEditingController interestPercentCtrl = TextEditingController(
    text: '0',
  );
  final TextEditingController gstPercentCtrl = TextEditingController(text: '0');
  final TextEditingController otherChargesPercentCtrl = TextEditingController(
    text: '0',
  );

  AmountInputMode _interestMode = AmountInputMode.amount;
  AmountInputMode _gstMode = AmountInputMode.amount;
  AmountInputMode _otherChargesMode = AmountInputMode.amount;

  AmountInputMode get interestMode => _interestMode;

  AmountInputMode get gstMode => _gstMode;

  AmountInputMode get otherChargesMode => _otherChargesMode;

  void setInterestMode(AmountInputMode mode) => _setMode(
    mode,
    () => _interestMode,
    (m) => _interestMode = m,
    interestPercentCtrl,
    interestCtrl,
  );

  void setGstMode(AmountInputMode mode) => _setMode(
    mode,
    () => _gstMode,
    (m) => _gstMode = m,
    gstPercentCtrl,
    gstCtrl,
  );

  void setOtherChargesMode(AmountInputMode mode) => _setMode(
    mode,
    () => _otherChargesMode,
    (m) => _otherChargesMode = m,
    otherChargesPercentCtrl,
    otherChargesCtrl,
  );

  void _setMode(
    AmountInputMode mode,
    AmountInputMode Function() currentMode,
    void Function(AmountInputMode) apply,
    TextEditingController percentCtrl,
    TextEditingController amountCtrl,
  ) {
    if (currentMode() == mode) return;

    if (mode == AmountInputMode.percentage) {
      // Switching TO percentage: back-derive a starting % from whatever
      // flat amount is currently entered, so the user doesn't lose data.
      final base = _parsed(expenseAmountCtrl);
      final amount = _parsed(amountCtrl);
      final percent = base > 0 ? (amount / base * 100) : 0.0;
      percentCtrl.text = percent.toStringAsFixed(2);
    }

    apply(mode);

    if (mode == AmountInputMode.percentage) {
      _recalcPercentFieldRaw(percentCtrl, amountCtrl);
    }

    notifyListeners();
  }

  void _onExpenseAmountChanged() {
    _recalcPercentField(_interestMode, interestPercentCtrl, interestCtrl);
    _recalcPercentField(_gstMode, gstPercentCtrl, gstCtrl);
    _recalcPercentField(
      _otherChargesMode,
      otherChargesPercentCtrl,
      otherChargesCtrl,
    );
    updateTheTotalAmountIfOtherValueChange();
  }

  void _recalcPercentField(
    AmountInputMode mode,
    TextEditingController percentCtrl,
    TextEditingController amountCtrl,
  ) {
    if (mode != AmountInputMode.percentage) return;
    _recalcPercentFieldRaw(percentCtrl, amountCtrl);
  }

  void _recalcPercentFieldRaw(
    TextEditingController percentCtrl,
    TextEditingController amountCtrl,
  ) {
    final base = _parsed(expenseAmountCtrl);
    final percent = _parsed(percentCtrl);
    final amount = base * percent / 100;
    amountCtrl.text = amount.toStringAsFixed(2);
  }

  // ─────────────────────────────────────────────────────────────────────

  void paymentScreenFieldInit() {
    expenseAmountCtrl.text = _billingCycleModel.totalAmount.toStringAsFixed(2);
    interestCtrl.text = '0';
    lateFeeCtrl.text = '0';
    gstCtrl.text = '0';
    otherChargesCtrl.text = '0';

    interestPercentCtrl.text = '0';
    gstPercentCtrl.text = '0';
    otherChargesPercentCtrl.text = '0';
    _interestMode = AmountInputMode.amount;
    _gstMode = AmountInputMode.amount;
    _otherChargesMode = AmountInputMode.amount;
    totalPaidCtrl.text = _billingCycleModel.totalAmount.toStringAsFixed(2);

    notifyListeners();
  }

  void setSelectedBank(BankModel? bank) {
    _selectedBank = bank;
    notifyListeners();
  }

  void setPaymentDate(DateTime date) {
    _paymentDate = date;
    notifyListeners();
  }

  void updateTheTotalAmountIfOtherValueChange() {
    final expenseAmount = _parsed(expenseAmountCtrl);
    final interest = _parsed(interestCtrl);
    final lateFee = _parsed(lateFeeCtrl);
    final gst = _parsed(gstCtrl);
    final otherCharges = _parsed(otherChargesCtrl);

    final total = expenseAmount + interest + lateFee + gst + otherCharges;

    totalPaidCtrl.text = total.toStringAsFixed(2);
  }

  Future<bool> submit() async {
    _errorMessage = null;

    if (!formKey.currentState!.validate()) return false;

    if (_selectedBank == null) {
      _errorMessage = 'Please select a payment bank';
      notifyListeners();
      return false;
    }

    final card = creditCard;
    final cycle = _billingCycleModel;

    _isSubmitting = true;
    notifyListeners();

    try {
      final payment = CreditPaymentModel(
        id: cycle.billingCycleId,
        billingCycleId: cycle.billingCycleId,
        bankId: _selectedBank!.id,
        bankName: _selectedBank!.bankName,
        expenseAmount: _parsed(expenseAmountCtrl),
        interest: _parsed(interestCtrl),
        // always the resolved amount,
        lateFee: _parsed(lateFeeCtrl),
        // whether it came from % or ₹ entry
        gst: _parsed(gstCtrl),
        otherCharges: _parsed(otherChargesCtrl),
        totalPaid: _parsed(totalPaidCtrl),
        paymentDate: _paymentDate,
        createdAt: DateTime.now(),
        expenseId: '',
      );

      String expenseId = await _expenseRepository.addCreditCardPaymentExpense(
        payment: payment,
        card: card,
        billingCycle: cycle,
      );

      final updatedPayment = payment.copyWith(expenseId: expenseId);

      final success = await _creditRepository.payCreditCard(
        payment: updatedPayment,
        creditCardId: card.creditCardId,
        billingCycleId: cycle.billingCycleId,
      );

      if (!success) {
        _errorMessage = 'Payment could not be completed';
        return false;
      }

      return true;
    } catch (e) {
      debugPrint('Credit payment error ($e): ${e.runtimeType}');
      for (final prop in ['error', 'stack', 'message']) {
        try {
          final val = (e as dynamic).error; // or inspect via JS interop
          debugPrint('boxed.error: $val');
          try {
            debugPrint('boxed.error.stack: ${(val as dynamic).stack}');
          } catch (_) {}
          break;
        } catch (_) {}
      }
      _errorMessage = 'Payment failed. Please try again.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  double _parsed(TextEditingController c) => double.tryParse(c.text) ?? 0;

  @override
  void dispose() {
    expenseAmountCtrl.dispose();
    interestCtrl.dispose();
    lateFeeCtrl.dispose();
    gstCtrl.dispose();
    otherChargesCtrl.dispose();
    totalPaidCtrl.dispose();
    interestPercentCtrl.dispose();
    gstPercentCtrl.dispose();
    otherChargesPercentCtrl.dispose();

    super.dispose();
  }
}

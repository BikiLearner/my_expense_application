import 'package:expence_app/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../data/model/bank_month_model.dart';
import 'edit_bank_month_dialog.dart';

const _accent = Color(0xFF64FFDA);
const _surface = Color(0xFF1E1E1E);

final _money = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

String formatMonthId(String monthId) {
  try {
    final p = monthId.split('-');
    return DateFormat('MMMM yyyy').format(DateTime(int.parse(p[0]), int.parse(p[1])));
  } catch (_) {
    return monthId;
  }
}

class MonthCard extends StatelessWidget {
  final BankMonthModel month;
  final String bankId;

  const MonthCard({super.key, required this.month, required this.bankId});

  bool get _isCurrent {
    final now = DateTime.now();
    return month.id == '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_accent.withOpacity(.12), _surface],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _accent.withOpacity(_isCurrent ? .45 : .2)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push(
            AppRoutes.bankMonthEntries,
            extra: (bankId, month.id),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _accent.withOpacity(.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.calendar_month_rounded, color: _accent, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              formatMonthId(month.id),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (_isCurrent) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: _accent.withOpacity(.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Current',
                                style: TextStyle(
                                  color: _accent,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit month',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.white54),
                      onPressed: () => showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => EditBankMonthDialog(bankId: bankId, month: month),
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: _accent),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'BALANCE',
                  style: TextStyle(
                    color: Colors.white.withOpacity(.45),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _money.format(month.currentAmount),
                    style: const TextStyle(
                      color: _accent,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _MiniStat('Added', month.totalAdded)),
                    Expanded(child: _MiniStat('Income', month.incomeThisMonth)),
                    Expanded(child: _MiniStat('Surplus', month.surplusPreviousMonth)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final double value;

  const _MiniStat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11.5)),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            _money.format(value),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
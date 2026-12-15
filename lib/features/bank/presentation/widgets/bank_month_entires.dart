// presentation/screens/bank_month_entries_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../data/model/bank_month_entry_model.dart';
import '../../data/model/bank_month_model.dart';
import '../provider/bank_provider.dart';
import 'bank_month_card.dart';

const _accent = Color(0xFF64FFDA);
const _bg = Color(0xFF121212);
const _surface = Color(0xFF1E1E1E);

final _money = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

enum _Filter { all, moneyIn, moneyOut }

typedef _ScreenData = ({
  BankMonthModel? month,
  List<BankMonthEntry> entries,
  String bankName,
});

class BankMonthEntriesScreen extends StatefulWidget {
  final String bankId;
  final String monthId;

  const BankMonthEntriesScreen({
    super.key,
    required this.bankId,
    required this.monthId,
  });

  @override
  State<BankMonthEntriesScreen> createState() => _BankMonthEntriesScreenState();
}

class _BankMonthEntriesScreenState extends State<BankMonthEntriesScreen> {
  late final BankProvider _bank;
  bool _loading = true;
  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    _bank = context.read<BankProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await _bank.fetchBankMonthEntries(
      bankId: widget.bankId,
      monthId: widget.monthId,
    );
    if (mounted) setState(() => _loading = false);
  }

  static bool _isOut(BankMonthEntry e) =>
      e.type == 'transfer_out' || e.amount < 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _surface,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Selector<BankProvider, String>(
          selector: (_, p) =>
              p.banks
                  .where((b) => b.id == widget.bankId)
                  .firstOrNull
                  ?.bankName ??
              '',
          builder: (_, name, __) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatMonthId(widget.monthId),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (name.isNotEmpty)
                Text(
                  name,
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
            ],
          ),
        ),
      ),
      body: Selector<BankProvider, _ScreenData>(
        selector: (_, p) => (
          month: p
              .getBankMonths(widget.bankId)
              .where((m) => m.id == widget.monthId)
              .firstOrNull,
          entries: p.getMonthEntries(widget.bankId, widget.monthId),
          bankName: '',
        ),
        builder: (context, data, _) {
          if (_loading) {
            return const Center(
              child: CircularProgressIndicator(color: _accent),
            );
          }

          final all = [...data.entries]
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

          final totalIn = all
              .where((e) => !_isOut(e))
              .fold(0.0, (s, e) => s + e.amount.abs());
          final totalOut = all
              .where(_isOut)
              .fold(0.0, (s, e) => s + e.amount.abs());

          final shown = switch (_filter) {
            _Filter.all => all,
            _Filter.moneyIn => all.where((e) => !_isOut(e)).toList(),
            _Filter.moneyOut => all.where(_isOut).toList(),
          };

          // Flat list: summary, filters, then day headers and entries
          final rows = <Object>[];
          String? lastDay;
          for (final e in shown) {
            final d = e.createdAt.toDate();
            final key = '${d.year}-${d.month}-${d.day}';
            if (key != lastDay) {
              rows.add(DateTime(d.year, d.month, d.day));
              lastDay = key;
            }
            rows.add(e);
          }

          return RefreshIndicator(
            color: _accent,
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              itemCount: rows.length + 3,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return _SummaryCard(
                    month: data.month,
                    totalIn: totalIn,
                    totalOut: totalOut,
                  );
                }
                if (i == 1) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final f in _Filter.values)
                          ChoiceChip(
                            label: Text(switch (f) {
                              _Filter.all => 'All (${all.length})',
                              _Filter.moneyIn => 'Money in',
                              _Filter.moneyOut => 'Money out',
                            }),
                            selected: _filter == f,
                            selectedColor: _accent.withOpacity(.22),
                            backgroundColor: _surface,
                            labelStyle: TextStyle(
                              color: _filter == f ? _accent : Colors.white60,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                            side: BorderSide(
                              color: _filter == f ? _accent : Colors.white12,
                            ),
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                      ],
                    ),
                  );
                }
                if (i == rows.length + 2) {
                  // Empty state sits after the (empty) list
                  return rows.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.only(top: 48),
                          child: Column(
                            children: [
                              Icon(
                                Icons.receipt_long_rounded,
                                size: 52,
                                color: _accent.withOpacity(.35),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'No entries',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        )
                      : const SizedBox.shrink();
                }

                final row = rows[i - 2];
                if (row is DateTime) return _DayHeader(row);
                return _EntryTile(
                  bankId: widget.bankId,
                  entry: row as BankMonthEntry,
                  monthId: widget.monthId,
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final BankMonthModel? month;
  final double totalIn;
  final double totalOut;

  const _SummaryCard({
    required this.month,
    required this.totalIn,
    required this.totalOut,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_accent.withOpacity(.16), _surface],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _accent.withOpacity(.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
              _money.format(month?.currentAmount ?? 0),
              style: const TextStyle(
                color: _accent,
                fontSize: 30,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Flow(
                  label: 'Money in',
                  value: totalIn,
                  color: Colors.greenAccent.shade400,
                  icon: Icons.south_west_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Flow(
                  label: 'Money out',
                  value: totalOut,
                  color: Colors.orangeAccent,
                  icon: Icons.north_east_rounded,
                ),
              ),
            ],
          ),
          if (month != null && month!.surplusPreviousMonth != 0) ...[
            const SizedBox(height: 12),
            Text(
              'Carried over ${_money.format(month!.surplusPreviousMonth)} from last month',
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _Flow extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final IconData icon;

  const _Flow({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _money.format(value),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  final DateTime day;

  const _DayHeader(this.day);

  String get _label {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'TODAY';
    if (diff == 1) return 'YESTERDAY';
    return DateFormat('d MMM yyyy').format(day).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Text(
        _label,
        style: const TextStyle(
          color: Colors.white38,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  final String bankId;
  final BankMonthEntry entry;
  final String monthId;

  const _EntryTile({
    required this.bankId,
    required this.entry,
    required this.monthId,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    final isCurrentMonth =
        monthId == '${now.year}-${now.month.toString().padLeft(2, '0')}';

    final canDelete = isCurrentMonth && entry.type == 'deposit';
    final isTransferOut = entry.type == 'transfer_out';
    final isTransferIn = entry.type == 'transfer_in';
    final isTransfer = isTransferOut || isTransferIn;
    final isOut = isTransferOut || entry.amount < 0;

    final color = isTransfer
        ? (isOut ? Colors.orangeAccent : Colors.lightBlueAccent)
        : (isOut ? Colors.redAccent : Colors.greenAccent.shade400);

    final title = switch (entry.type) {
      'transfer_out' => 'Transfer out',
      'transfer_in' => 'Transfer in',
      'initial' => 'Initial amount',
      'deposit' => 'Money added',
      'adjustment' => 'Adjustment',
      _ => isOut ? 'Money out' : 'Money added',
    };

    final otherBankId = isTransferOut ? entry.targetBankId : entry.sourceBankId;
    final time = DateFormat('h:mm a').format(entry.createdAt.toDate());

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(.06)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(.14),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              isTransfer
                  ? Icons.swap_horiz_rounded
                  : (isOut
                        ? Icons.north_east_rounded
                        : Icons.south_west_rounded),
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (entry.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    entry.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 12.5,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      time,
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 11,
                      ),
                    ),
                    if (isTransfer && otherBankId != null) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Selector<BankProvider, String>(
                          selector: (_, p) =>
                              p.banks
                                  .where((b) => b.id == otherBankId)
                                  .firstOrNull
                                  ?.bankName ??
                              'Unknown bank',
                          builder: (_, name, __) => Text(
                            '${isTransferOut ? 'To' : 'From'} $name',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          if (canDelete) ...[
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Delete entry',
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: Colors.redAccent,
                size: 20,
              ),
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    backgroundColor: _surface,
                    title: const Text(
                      'Delete entry?',
                      style: TextStyle(color: Colors.white),
                    ),
                    content: const Text(
                      'Are you sure you want to delete this amount? '
                      'The bank balance will also be adjusted.',
                      style: TextStyle(color: Colors.white70),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(dialogContext, true),
                        child: const Text(
                          'Delete',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    ],
                  ),
                );

                if (confirmed != true || !context.mounted) return;

                await context.read<BankProvider>().deleteMonthAmount(
                  bankId: bankId,
                  monthId: monthId,
                  entryId: entry.id,
                );
              },
            ),
          ],

          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 120),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '${isOut ? '-' : '+'}${_money.format(entry.amount.abs())}',
                style: TextStyle(
                  color: color,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

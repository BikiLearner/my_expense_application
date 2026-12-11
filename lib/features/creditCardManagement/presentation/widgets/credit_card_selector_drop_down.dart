import 'package:expence_app/features/creditCardManagement/data/model/credit_card.dart';
import 'package:expence_app/features/creditCardManagement/presentation/provider/credit_card_and_billing_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_color.dart';

/// A card plus the amount used in its live current cycle
typedef _CardOption = ({CreditCardModel card, double used});

typedef _DropdownState = ({
bool loading,
String? selectedId,
List<_CardOption> options,
});

class CreditCardSelectorDropDown extends StatelessWidget {
  const CreditCardSelectorDropDown({super.key});

  /// Green when plenty of limit is left, amber when getting low,
  /// red when almost exhausted.
  Color _remainingColor(double used, double limit) {
    if (limit <= 0) return AppColor.textSecondary;
    final ratio = used / limit;
    if (ratio >= 0.85) return AppColor.creditDue; // red
    if (ratio >= 0.6) return AppColor.creditEMI; // amber
    return AppColor.creditPaid; // green
  }

  double _leftFor(_CardOption o) =>
      (o.card.creditLimit - o.used).clamp(0.0, o.card.creditLimit).toDouble();

  @override
  Widget build(BuildContext context) {
    return Selector<CreditCardAndBillingProvider, _DropdownState>(
      selector: (_, p) => (
      loading: p.isLoading,
      selectedId: p.selectedCreditCard?.creditCardId,
      options: [
        for (final card in p.creditCards)
          (
          card: card,
          used: p.currentCycleForCard(card.creditCardId)?.totalAmount ?? 0.0,
          ),
      ],
      ),
      // The list is rebuilt on every call, so compare its contents
      shouldRebuild: (prev, next) =>
      prev.loading != next.loading ||
          prev.selectedId != next.selectedId ||
          !listEquals(prev.options, next.options),
      builder: (context, state, _) {
        final options = state.options;

        // Only pass a value that exists in the list
        final value = options.any((o) => o.card.creditCardId == state.selectedId)
            ? state.selectedId
            : null;

        return DropdownButtonFormField<String>(
          value: value,
          isExpanded: true,
          itemHeight: 78,
          dropdownColor: AppColor.creditSurface,
          decoration: InputDecoration(
            labelText: 'Credit Card',
            labelStyle: TextStyle(color: AppColor.grey500),
            hintText: state.loading
                ? 'Loading cards...'
                : options.isEmpty
                ? 'No credit cards added'
                : 'Select credit card',
            hintStyle: TextStyle(color: AppColor.grey700),
            prefixIcon: const Icon(
              Icons.credit_card_outlined,
              color: AppColor.creditAccent,
            ),
            filled: true,
            fillColor: AppColor.cardBg,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColor.cardBorder,
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColor.creditAccent,
                width: 2,
              ),
            ),
          ),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColor.white,
          ),

          // Compact view for the selected item (collapsed field)
          selectedItemBuilder: (context) {
            return options.map<Widget>((o) {
              return Row(
                children: [
                  Expanded(
                    child: Text(
                      '${o.card.cardName} • ${o.card.bankName}',
                      style: const TextStyle(
                        color: AppColor.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '₹${_leftFor(o).toStringAsFixed(0)}',
                    style: TextStyle(
                      color: _remainingColor(o.used, o.card.creditLimit),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              );
            }).toList();
          },

          // Menu items, each card distinct through its palette
          items: options.map((o) {
            final card = o.card;
            final palette = AppColor.paletteFor(card.creditCardId);
            final remainingColor = _remainingColor(o.used, card.creditLimit);

            return DropdownMenuItem<String>(
              value: card.creditCardId,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: palette.accent, width: 3),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: palette.glow.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: palette.accent.withOpacity(0.35),
                          ),
                        ),
                        child: Icon(
                          Icons.credit_card_rounded,
                          size: 20,
                          color: palette.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    card.cardName,
                                    style: const TextStyle(
                                      color: AppColor.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '₹${_leftFor(o).toStringAsFixed(0)}',
                                  style: TextStyle(
                                    color: remainingColor,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${card.bankName} • Limit ₹${card.creditLimit.toStringAsFixed(0)}',
                              style: TextStyle(
                                color: AppColor.textSecondary.withOpacity(0.7),
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),

          onChanged: options.isEmpty
              ? null
              : (id) {
            if (id == null) return;
            final card =
                options.firstWhere((o) => o.card.creditCardId == id).card;
            // read, not watch: this is an event handler
            context.read<CreditCardAndBillingProvider>().selectCard(card);
          },
        );
      },
    );
  }
}
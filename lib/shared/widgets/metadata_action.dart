import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_color.dart';
import '../../features/creditCardManagement/presentation/provider/credit_card_and_billing_provider.dart';
import '../enums/expense_metadata_type.dart';

/// What the user tapped in "Additional details".
class MetadataTap {
  final Map<String, dynamic> data; // the whole metadata map
  final String key;
  final String label;
  final String value; // text shown on screen

  const MetadataTap({
    required this.data,
    required this.key,
    required this.label,
    required this.value,
  });
}

typedef MetadataHandler = void Function(BuildContext context, MetadataTap tap);

class MetadataActions {
  /// Add one line here for every new metadata type.
  static final Map<String, MetadataHandler> _handlers = {
    ExpenseMetadataType.creditCardPayment.value: _openCreditCard,
  };

  static void open(BuildContext context, MetadataTap tap) {
    final handler = _handlers[tap.data['type']?.toString()] ?? _showDetails;
    handler(context, tap);
  }

  static void _openCreditCard(BuildContext context, MetadataTap tap) {
    final cardId = tap.data['cardId']?.toString();
    final billingCycleId = tap.data['billingCycleId']?.toString() ?? '';
    final cards = context.read<CreditCardAndBillingProvider>().creditCards;
    final matches = cards.where((c) => c.creditCardId == cardId);

    if (matches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This card is no longer available')),
      );
      return;
    }

    context.push(
      AppRoutes.billingDetails,
      extra: (
        creditCard: matches.first,
        billingCycleId: billingCycleId,
        detailsProvider: null,
      ),
    );
  }

  /// Fallback for unknown or missing types.
  static void _showDetails(BuildContext context, MetadataTap tap) {
    _sheet(context, tap.label, tap.value);
  }

  static void _sheet(BuildContext context, String label, String value) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColor.surfaceSlate,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(label,
                  style: const TextStyle(
                      color: AppColor.textGrey, fontSize: 13)),
              const SizedBox(height: 8),
              SelectableText(value,
                  style: const TextStyle(
                      color: AppColor.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: AppColor.primary),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: value));
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copy value'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
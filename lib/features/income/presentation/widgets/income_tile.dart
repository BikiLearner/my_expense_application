import 'package:expence_app/core/utils/compact_number_formatter.dart';
import 'package:expence_app/core/widgets/long_press_message.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_color.dart';
import '../../data/models/income_model.dart';

class IncomeTile extends StatelessWidget {
  const IncomeTile({
    super.key,
    required this.income,
    this.onEdit,
    this.onDelete,
  });

  final IncomeModel income;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final color = AppColor.getColorUsingString(income.source);
    final description = income.description.trim();
    final radius = BorderRadius.circular(20);

    return Material(
      color: AppColor.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: color.withValues(alpha: 0.22)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        splashColor: color.withValues(alpha: 0.12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  income.source.isEmpty
                      ? '?'
                      : income.source.characters.first.toUpperCase(),
                  style: TextStyle(
                    color: color,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      income.source,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColor.textPrimary,
                      ),
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColor.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 5),
                    Text(
                      DateFormat('dd MMM yyyy').format(income.dateAdded),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColor.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              LongPressMessage(
                message: income.amount.toStringAsFixed(2),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColor.saving.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '+${CompactNumberFormatter.format(income.amount)}',
                    style: const TextStyle(
                      color: AppColor.saving,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              PopupMenuButton<VoidCallback?>(
                icon: const Icon(
                  Icons.more_vert,
                  size: 20,
                  color: AppColor.textGrey,
                ),
                color: AppColor.surfaceCardAlt,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: AppColor.creditBorder),
                ),
                onSelected: (action) => action?.call(),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: onEdit,
                    child: const Row(
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: AppColor.primary,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Edit',
                          style: TextStyle(color: AppColor.textLight),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: onDelete,
                    child: const Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: AppColor.paletteRed,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Delete',
                          style: TextStyle(color: AppColor.paletteRed),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
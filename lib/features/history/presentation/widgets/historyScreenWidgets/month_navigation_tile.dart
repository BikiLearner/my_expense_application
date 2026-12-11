import 'package:flutter/material.dart';

import '../../../../../core/theme/app_color.dart';

class MonthNavigationTile extends StatelessWidget {
  final bool isCredit;
  final Function() onTap;

  const MonthNavigationTile({
    super.key,
    this.isCredit = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: isCredit
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColor.creditGradientStart,
                      AppColor.creditPrimary,
                    ],
                  )
                : null,
            color: isCredit ? null : const Color(0xFF1E1E1E),
            borderRadius: BorderRadius.circular(16),
            border: isCredit
                ? Border.all(color: AppColor.creditBorder, width: 1)
                : null,
          ),
          child: Row(
            children: [
              Icon(
                Icons.calendar_month,
                color: isCredit ? AppColor.creditAccent : Colors.green,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isCredit
                      ? "Go to credit card screen"
                      : "Go to monthly expenses",
                  style: TextStyle(
                    color: isCredit ? AppColor.creditLight : Colors.white,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: isCredit
                    ? AppColor.creditLight.withOpacity(0.7)
                    : Colors.white70,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

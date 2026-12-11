import 'package:flutter/material.dart';

import '../../../../../core/theme/app_color.dart';


class QuickStatsRow extends StatelessWidget {
  final double avg;
  final double highest;
  final bool isCredit;

  const QuickStatsRow({super.key,
    required this.avg,
    required this.highest,
    this.isCredit = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _QuickStatCard(
              icon: Icons.trending_up,
              label: "Avg",
              value: "₹${avg.toStringAsFixed(0)}",
              color: isCredit ? AppColor.creditLimit : Colors.blueAccent,
              isCredit: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _QuickStatCard(
              icon: Icons.arrow_upward,
              label: "Highest",
              value: "₹${highest.toStringAsFixed(0)}",
              color: isCredit ? AppColor.creditEMI : Colors.orangeAccent,
              isCredit: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool isCredit;

  const _QuickStatCard({super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.isCredit = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCredit
            ? AppColor.creditDark.withOpacity(0.35)
            : const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCredit ? AppColor.creditBorder : color.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: isCredit
                        ? AppColor.creditLight.withOpacity(0.6)
                        : Colors.grey[400],
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

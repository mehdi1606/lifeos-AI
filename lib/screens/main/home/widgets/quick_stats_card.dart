import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import '../../../../config/theme/colors.dart';
import '../../../../providers/task_provider.dart';

class QuickStatsCard extends StatelessWidget {
  const QuickStatsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Consumer<TaskProvider>(
      builder: (context, taskProvider, child) {
        final completedCount = taskProvider.todayCompletedCount;
        final totalCount = taskProvider.todayTotalCount;
        final progress = totalCount > 0 ? completedCount / totalCount : 0.0;

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : AppColors.cardLight,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Progress Ring
              _StatItem(
                child: CircularPercentIndicator(
                  radius: 35.0,
                  lineWidth: 6.0,
                  percent: progress.clamp(0.0, 1.0),
                  center: Text(
                    '${(progress * 100).toInt()}%',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    ),
                  ),
                  progressColor: AppColors.primary,
                  backgroundColor: AppColors.primary.withOpacity(0.2),
                  circularStrokeCap: CircularStrokeCap.round,
                ),
                label: 'Progress',
              ),

              // Divider
              Container(
                height: 60,
                width: 1,
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),

              // Tasks Completed Today
              _StatItem(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: AppColors.success,
                      size: 28,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$completedCount',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                  ],
                ),
                label: 'Done',
              ),

              // Divider
              Container(
                height: 60,
                width: 1,
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),

              // Total tasks today
              _StatItem(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.task_alt,
                      color: AppColors.secondary,
                      size: 24,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$totalCount',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                  ],
                ),
                label: 'Total',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatItem extends StatelessWidget {
  final Widget child;
  final String label;

  const _StatItem({
    required this.child,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          ),
        ),
      ],
    );
  }
}

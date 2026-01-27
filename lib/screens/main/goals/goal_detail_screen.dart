import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../config/theme/colors.dart';
import '../../../config/routes/app_routes.dart';
import '../../../providers/goal_provider.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/custom_button.dart';

class GoalDetailScreen extends StatefulWidget {
  final String goalId;

  const GoalDetailScreen({
    super.key,
    required this.goalId,
  });

  @override
  State<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends State<GoalDetailScreen> {
  @override
  void initState() {
    super.initState();
    _loadGoal();
  }

  void _loadGoal() {
    context.read<GoalProvider>().selectGoal(widget.goalId);
  }

  Future<void> _deleteGoal() async {
    final confirmed = await Helpers.showConfirmDialog(
      context,
      title: 'Delete Goal',
      message: 'Are you sure you want to delete this goal and its roadmap? This action cannot be undone.',
      confirmText: 'Delete',
      isDestructive: true,
    );

    if (!confirmed || !mounted) return;

    final goalProvider = context.read<GoalProvider>();
    final success = await goalProvider.deleteGoal(widget.goalId);

    if (!mounted) return;

    if (success) {
      Helpers.showSnackBar(context, 'Goal deleted');
      Navigator.pop(context);
    } else {
      Helpers.showSnackBar(
        context,
        goalProvider.errorMessage ?? 'Failed to delete goal',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Goal Details'),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              switch (value) {
                case 'delete':
                  _deleteGoal();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, color: AppColors.error),
                    SizedBox(width: 12),
                    Text('Delete', style: TextStyle(color: AppColors.error)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Consumer<GoalProvider>(
        builder: (context, goalProvider, child) {
          if (goalProvider.isLoading) {
            return const Center(child: LoadingIndicator());
          }

          final goal = goalProvider.selectedGoal;

          if (goal == null) {
            return const NotFoundErrorWidget(itemName: 'Goal');
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Helpers.getStatusColor(goal.status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    goal.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Helpers.getStatusColor(goal.status),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Title
                Text(
                  goal.title,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),

                const SizedBox(height: 8),

                // Description
                Text(
                  goal.description,
                  style: TextStyle(
                    fontSize: 16,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 24),

                // Progress
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.cardDark : AppColors.cardLight,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Progress',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimaryLight,
                            ),
                          ),
                          Text(
                            '${goal.progressPercentage.toStringAsFixed(0)}%',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: goal.progressPercentage / 100,
                        backgroundColor: AppColors.primary.withOpacity(0.2),
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                        borderRadius: BorderRadius.circular(4),
                        minHeight: 8,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Details
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.cardDark : AppColors.cardLight,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      _buildDetailRow(
                        'Timeline',
                        '${goal.timelineMonths} months',
                        Icons.calendar_today,
                        isDark,
                      ),
                      const Divider(height: 24),
                      _buildDetailRow(
                        'Created',
                        DateFormatter.formatDate(goal.createdAt),
                        Icons.access_time,
                        isDark,
                      ),
                      const Divider(height: 24),
                      _buildDetailRow(
                        'Days Remaining',
                        '${goal.daysRemaining} days',
                        Icons.timer,
                        isDark,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // View Roadmap button
                CustomButton(
                  text: 'View Roadmap',
                  onPressed: () {
                    AppRoutes.navigateTo(
                      context,
                      AppRoutes.roadmap,
                      arguments: {'goalId': goal.id},
                    );
                  },
                  icon: Icons.map,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon, bool isDark) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: AppColors.primary,
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
      ],
    );
  }
}

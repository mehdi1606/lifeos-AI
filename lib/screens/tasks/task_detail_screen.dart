import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme/colors.dart';
import '../../providers/task_provider.dart';
import '../../core/utils/helpers.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/loading_indicator.dart';
import '../../core/widgets/error_widget.dart';
import '../../core/widgets/custom_button.dart';

class TaskDetailScreen extends StatefulWidget {
  final String taskId;

  const TaskDetailScreen({
    super.key,
    required this.taskId,
  });

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  @override
  void initState() {
    super.initState();
    _loadTask();
  }

  void _loadTask() {
    context.read<TaskProvider>().selectTask(widget.taskId);
  }

  Future<void> _deleteTask() async {
    final confirmed = await Helpers.showConfirmDialog(
      context,
      title: 'Delete Task',
      message: 'Are you sure you want to delete this task?',
      confirmText: 'Delete',
      isDestructive: true,
    );

    if (!confirmed || !mounted) return;

    final taskProvider = context.read<TaskProvider>();
    final success = await taskProvider.deleteTask(widget.taskId);

    if (!mounted) return;

    if (success) {
      Helpers.showSnackBar(context, 'Task deleted');
      Navigator.pop(context);
    } else {
      Helpers.showSnackBar(
        context,
        taskProvider.errorMessage ?? 'Failed to delete task',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Details'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            color: AppColors.error,
            onPressed: _deleteTask,
          ),
        ],
      ),
      body: Consumer<TaskProvider>(
        builder: (context, taskProvider, child) {
          if (taskProvider.isLoading) {
            return const Center(child: LoadingIndicator());
          }

          final task = taskProvider.selectedTask;

          if (task == null) {
            return const NotFoundErrorWidget(itemName: 'Task');
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status and priority
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Helpers.getStatusColor(task.status).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        task.statusDisplayText,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Helpers.getStatusColor(task.status),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Helpers.getPriorityColor(task.priority)
                            .withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: Helpers.getPriorityColor(task.priority),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${task.priorityDisplayText} Priority',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Helpers.getPriorityColor(task.priority),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Title
                Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                    decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                  ),
                ),

                if (task.description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    task.description,
                    style: TextStyle(
                      fontSize: 16,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                      height: 1.5,
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Details card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.cardDark : AppColors.cardLight,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      _buildDetailRow(
                        'Estimated Time',
                        task.estimatedTimeText,
                        Icons.schedule,
                        isDark,
                      ),
                      if (task.actualMinutes != null) ...[
                        const Divider(height: 24),
                        _buildDetailRow(
                          'Actual Time',
                          '${task.actualMinutes}m',
                          Icons.timer,
                          isDark,
                        ),
                      ],
                      if (task.dueDate != null) ...[
                        const Divider(height: 24),
                        _buildDetailRow(
                          'Due Date',
                          DateFormatter.getSmartDateString(task.dueDate!),
                          Icons.calendar_today,
                          isDark,
                          valueColor: task.isOverdue ? AppColors.error : null,
                        ),
                      ],
                      const Divider(height: 24),
                      _buildDetailRow(
                        'Created',
                        DateFormatter.formatDate(task.createdAt),
                        Icons.access_time,
                        isDark,
                      ),
                      if (task.completedAt != null) ...[
                        const Divider(height: 24),
                        _buildDetailRow(
                          'Completed',
                          DateFormatter.formatDateTime(task.completedAt!),
                          Icons.check_circle,
                          isDark,
                          valueColor: AppColors.success,
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Action buttons
                if (!task.isCompleted) ...[
                  CustomButton(
                    text: 'Mark as Complete',
                    onPressed: () async {
                      await taskProvider.toggleTaskCompletion(task.id, true);
                      if (!mounted) return;
                      Helpers.showSnackBar(context, 'Task completed!');
                    },
                    icon: Icons.check,
                  ),
                ] else ...[
                  CustomButton(
                    text: 'Mark as Incomplete',
                    onPressed: () async {
                      await taskProvider.toggleTaskCompletion(task.id, false);
                    },
                    type: ButtonType.outline,
                    icon: Icons.undo,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value,
    IconData icon,
    bool isDark, {
    Color? valueColor,
  }) {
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
            color: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondaryLight,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: valueColor ??
                (isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight),
          ),
        ),
      ],
    );
  }
}

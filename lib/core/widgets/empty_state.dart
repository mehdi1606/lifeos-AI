import 'package:flutter/material.dart';
import '../../config/theme/colors.dart';
import 'custom_button.dart';

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? description;
  final String? actionText;
  final VoidCallback? onAction;
  final Widget? customIcon;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.actionText,
    this.onAction,
    this.customIcon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            customIcon ??
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 48,
                    color: AppColors.primary,
                  ),
                ),
            const SizedBox(height: 24),
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
              textAlign: TextAlign.center,
            ),
            if (description != null) ...[
              const SizedBox(height: 8),
              Text(
                description!,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionText != null && onAction != null) ...[
              const SizedBox(height: 24),
              CustomButton(
                text: actionText!,
                onPressed: onAction,
                type: ButtonType.primary,
                isFullWidth: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyTasksState extends StatelessWidget {
  final VoidCallback? onAddTask;

  const EmptyTasksState({
    super.key,
    this.onAddTask,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.task_alt,
      title: 'No Tasks Yet',
      description: 'You\'re all caught up! Add a new task to get started.',
      actionText: 'Add Task',
      onAction: onAddTask,
    );
  }
}

class EmptyGoalsState extends StatelessWidget {
  final VoidCallback? onAddGoal;

  const EmptyGoalsState({
    super.key,
    this.onAddGoal,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.flag,
      title: 'No Goals Yet',
      description: 'Set your first goal and let AI create a personalized roadmap for you.',
      actionText: 'Create Goal',
      onAction: onAddGoal,
    );
  }
}

class EmptyDocumentsState extends StatelessWidget {
  final VoidCallback? onUploadDocument;

  const EmptyDocumentsState({
    super.key,
    this.onUploadDocument,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.folder_open,
      title: 'No Documents Yet',
      description: 'Upload your documents to build your personal knowledge base.',
      actionText: 'Upload Document',
      onAction: onUploadDocument,
    );
  }
}

class EmptyChatState extends StatelessWidget {
  const EmptyChatState({super.key});

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.chat_bubble_outline,
      title: 'Start a Conversation',
      description: 'Ask me anything about your goals, tasks, or documents. I\'m here to help!',
    );
  }
}

class EmptySearchState extends StatelessWidget {
  final String? searchQuery;

  const EmptySearchState({
    super.key,
    this.searchQuery,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.search_off,
      title: 'No Results Found',
      description: searchQuery != null
          ? 'No results found for "$searchQuery". Try a different search term.'
          : 'No results match your search criteria.',
    );
  }
}

class EmptyNotificationsState extends StatelessWidget {
  const EmptyNotificationsState({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.notifications_none,
      title: 'No Notifications',
      description: 'You\'re all caught up! Check back later for updates.',
    );
  }
}

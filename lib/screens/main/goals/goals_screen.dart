import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../config/theme/colors.dart';
import '../../../config/routes/app_routes.dart';
import '../../../providers/goal_provider.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_indicator.dart';
import 'widgets/goal_card.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Goals'),
        centerTitle: true,
      ),
      body: Consumer<GoalProvider>(
        builder: (context, goalProvider, child) {
          if (goalProvider.isLoading) {
            return const Center(child: LoadingIndicator());
          }

          final activeGoals = goalProvider.activeGoals;
          final completedGoals = goalProvider.completedGoals;

          if (activeGoals.isEmpty && completedGoals.isEmpty) {
            return EmptyGoalsState(
              onAddGoal: () {
                AppRoutes.navigateTo(context, AppRoutes.createGoal);
              },
            );
          }

          return CustomScrollView(
            slivers: [
              // Active Goals
              if (activeGoals.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(
                      'Active Goals',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final goal = activeGoals[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: GoalCard(
                            goal: goal,
                            onTap: () {
                              AppRoutes.navigateTo(
                                context,
                                AppRoutes.roadmap,
                                arguments: {'goalId': goal.id},
                              );
                            },
                          ),
                        );
                      },
                      childCount: activeGoals.length,
                    ),
                  ),
                ),
              ],

              // Completed Goals
              if (completedGoals.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                    child: Text(
                      'Completed Goals',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final goal = completedGoals[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: GoalCard(
                            goal: goal,
                            onTap: () {
                              AppRoutes.navigateTo(
                                context,
                                AppRoutes.goalDetail,
                                arguments: {'goalId': goal.id},
                              );
                            },
                          ),
                        );
                      },
                      childCount: completedGoals.length,
                    ),
                  ),
                ),
              ],

              const SliverToBoxAdapter(
                child: SizedBox(height: 80),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          AppRoutes.navigateTo(context, AppRoutes.createGoal);
        },
        icon: const Icon(Icons.add),
        label: const Text('New Goal'),
      ),
    );
  }
}

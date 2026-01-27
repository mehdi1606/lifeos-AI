import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../config/theme/colors.dart';
import '../../../providers/goal_provider.dart';
import '../../../providers/task_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/custom_button.dart';
import 'widgets/phase_card.dart';

class RoadmapScreen extends StatefulWidget {
  final String goalId;

  const RoadmapScreen({
    super.key,
    required this.goalId,
  });

  @override
  State<RoadmapScreen> createState() => _RoadmapScreenState();
}

class _RoadmapScreenState extends State<RoadmapScreen> {
  @override
  void initState() {
    super.initState();
    _loadRoadmap();
  }

  void _loadRoadmap() {
    context.read<GoalProvider>().selectGoal(widget.goalId);
  }

  Future<void> _generateTasks() async {
    final goalProvider = context.read<GoalProvider>();
    final taskProvider = context.read<TaskProvider>();
    final authProvider = context.read<AuthProvider>();

    final roadmap = goalProvider.selectedRoadmap;
    final user = authProvider.user;

    if (roadmap == null || user == null) return;

    // Find current phase
    final currentPhase = roadmap.phases.firstWhere(
      (p) => p.status == 'in_progress',
      orElse: () => roadmap.phases.firstWhere(
        (p) => p.status == 'not_started',
        orElse: () => roadmap.phases.first,
      ),
    );

    final success = await taskProvider.generateWeeklyTasks(
      currentPhase: currentPhase,
      user: user,
      completedMilestones: currentPhase.completedMilestones,
    );

    if (!mounted) return;

    if (success) {
      Helpers.showSnackBar(context, 'Tasks generated for this week!');
    } else {
      Helpers.showSnackBar(
        context,
        taskProvider.errorMessage ?? 'Failed to generate tasks',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Roadmap'),
        centerTitle: true,
      ),
      body: Consumer<GoalProvider>(
        builder: (context, goalProvider, child) {
          if (goalProvider.isLoading) {
            return const Center(child: LoadingIndicator());
          }

          final goal = goalProvider.selectedGoal;
          final roadmap = goalProvider.selectedRoadmap;

          if (goal == null || roadmap == null) {
            return const NotFoundErrorWidget(itemName: 'Roadmap');
          }

          return Column(
            children: [
              // Overall progress
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      goal.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Overall Progress',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white70,
                                ),
                              ),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: goal.progressPercentage / 100,
                                backgroundColor: Colors.white.withOpacity(0.2),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                                borderRadius: BorderRadius.circular(4),
                                minHeight: 8,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          '${goal.progressPercentage.toStringAsFixed(0)}%',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Phases timeline
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: roadmap.phases.length,
                  itemBuilder: (context, index) {
                    final phase = roadmap.phases[index];
                    final isLast = index == roadmap.phases.length - 1;

                    return PhaseCard(
                      phase: phase,
                      isLast: isLast,
                      onMilestoneToggle: (milestoneIndex, completed) async {
                        await goalProvider.updateMilestoneStatus(
                          roadmap.id,
                          index,
                          milestoneIndex,
                          completed,
                        );
                      },
                    );
                  },
                ),
              ),

              // Generate tasks button
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: SafeArea(
                  child: Consumer<TaskProvider>(
                    builder: (context, taskProvider, child) {
                      return CustomButton(
                        text: "Generate This Week's Tasks",
                        onPressed: _generateTasks,
                        isLoading: taskProvider.isGenerating,
                        icon: Icons.auto_awesome,
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

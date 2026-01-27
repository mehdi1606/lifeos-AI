import 'package:flutter/material.dart';
import '../../../../config/theme/colors.dart';
import '../../../../models/roadmap_model.dart';
import '../../../../core/utils/helpers.dart';

class PhaseCard extends StatefulWidget {
  final PhaseModel phase;
  final bool isLast;
  final Function(int, bool) onMilestoneToggle;

  const PhaseCard({
    super.key,
    required this.phase,
    required this.isLast,
    required this.onMilestoneToggle,
  });

  @override
  State<PhaseCard> createState() => _PhaseCardState();
}

class _PhaseCardState extends State<PhaseCard> {
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.phase.status == 'in_progress';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = Helpers.getPhaseStatusColor(widget.phase.status);

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Timeline indicator
            Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: statusColor,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: widget.phase.isCompleted
                        ? Icon(
                            Icons.check,
                            color: statusColor,
                            size: 20,
                          )
                        : Text(
                            '${widget.phase.number}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                  ),
                ),
                if (!widget.isLast)
                  Container(
                    width: 2,
                    height: _isExpanded ? 200 : 60,
                    color: widget.phase.isCompleted
                        ? AppColors.success
                        : (isDark ? AppColors.borderDark : AppColors.borderLight),
                  ),
              ],
            ),
            const SizedBox(width: 16),

            // Phase content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Phase header
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _isExpanded = !_isExpanded;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.cardDark : AppColors.cardLight,
                        borderRadius: BorderRadius.circular(12),
                        border: widget.phase.isInProgress
                            ? Border.all(color: AppColors.primary, width: 2)
                            : null,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  widget.phase.title,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: isDark
                                        ? AppColors.textPrimaryDark
                                        : AppColors.textPrimaryLight,
                                  ),
                                ),
                              ),
                              Icon(
                                _isExpanded
                                    ? Icons.expand_less
                                    : Icons.expand_more,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.phase.durationMonths} ${widget.phase.durationMonths == 1 ? 'month' : 'months'}',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                          if (widget.phase.milestones.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: widget.phase.milestones.isEmpty
                                  ? 0
                                  : widget.phase.completedMilestones /
                                      widget.phase.milestones.length,
                              backgroundColor: isDark
                                  ? AppColors.borderDark
                                  : AppColors.borderLight,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                statusColor,
                              ),
                              borderRadius: BorderRadius.circular(2),
                              minHeight: 4,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Milestones (expanded)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    child: _isExpanded
                        ? Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (widget.phase.description.isNotEmpty) ...[
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    child: Text(
                                      widget.phase.description,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: isDark
                                            ? AppColors.textSecondaryDark
                                            : AppColors.textSecondaryLight,
                                      ),
                                    ),
                                  ),
                                ],
                                ...widget.phase.milestones
                                    .asMap()
                                    .entries
                                    .map((entry) {
                                  final index = entry.key;
                                  final milestone = entry.value;
                                  final isCompleted =
                                      index < widget.phase.completedMilestones;

                                  return _MilestoneItem(
                                    title: milestone.title,
                                    isCompleted: isCompleted,
                                    onToggle: () {
                                      widget.onMilestoneToggle(
                                        index,
                                        !isCompleted,
                                      );
                                    },
                                  );
                                }),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),

                  SizedBox(height: widget.isLast ? 0 : 16),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MilestoneItem extends StatelessWidget {
  final String title;
  final bool isCompleted;
  final VoidCallback onToggle;

  const _MilestoneItem({
    required this.title,
    required this.isCompleted,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: isCompleted ? AppColors.success : Colors.transparent,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: isCompleted
                      ? AppColors.success
                      : (isDark ? AppColors.borderDark : AppColors.borderLight),
                  width: 2,
                ),
              ),
              child: isCompleted
                  ? const Icon(
                      Icons.check,
                      size: 14,
                      color: Colors.white,
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                  decoration: isCompleted ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

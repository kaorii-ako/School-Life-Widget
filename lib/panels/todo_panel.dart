import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../integrations/google_classroom/classroom_provider.dart';
import '../integrations/google_classroom/classroom_models.dart';
import '../widgets/glass_panel.dart';

class TodoPanel extends ConsumerWidget {
  const TodoPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(classroomProvider);

    return GlassPanel(
      width: 280,
      height: 460,
      showHeader: true,
      headerLabel: 'Google Classroom',
      headerTitle: '📚  To Do',
      headerTrailing: GestureDetector(
        onTap: () => ref.read(classroomProvider.notifier).refresh(),
        child: Icon(Icons.refresh_rounded, color: Colors.white.withValues(alpha: 0.4), size: 16),
      ),
      child: state.when(
        loading: () => const _Loading(),
        error: (e, _) => _Error(onRetry: () => ref.read(classroomProvider.notifier).refresh()),
        data: (assignments) => _AssignmentList(assignments: assignments),
      ),
    );
  }
}

class _AssignmentList extends StatelessWidget {
  final List<ClassroomAssignment> assignments;
  const _AssignmentList({required this.assignments});

  @override
  Widget build(BuildContext context) {
    final pending = assignments.where((a) => !a.submitted).toList();
    final done = assignments.where((a) => a.submitted).take(3).toList();

    if (pending.isEmpty && done.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('🎉', style: TextStyle(fontSize: 32)),
          const SizedBox(height: 8),
          Text('All caught up!', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13)),
        ]),
      );
    }

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        ...pending.map((a) => _AssignmentTile(assignment: a)),
        if (done.isNotEmpty) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 6),
            child: Text('Completed', style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 10, letterSpacing: 1)),
          ),
          ...done.map((a) => _AssignmentTile(assignment: a)),
        ],
      ],
    );
  }
}

class _AssignmentTile extends StatelessWidget {
  final ClassroomAssignment assignment;
  const _AssignmentTile({required this.assignment});

  @override
  Widget build(BuildContext context) {
    final Color borderColor;
    final Color bgColor;
    final String dot;

    if (assignment.submitted) {
      borderColor = Colors.white.withValues(alpha: 0.06);
      bgColor = Colors.white.withValues(alpha: 0.04);
      dot = '✅';
    } else if (assignment.isOverdue) {
      borderColor = const Color(0x4DFF6B6B);
      bgColor = const Color(0x1AFF6B6B);
      dot = '🔴';
    } else if (assignment.isDueSoon) {
      borderColor = const Color(0x4DFFB347);
      bgColor = const Color(0x1AFFB347);
      dot = '🟡';
    } else {
      borderColor = Colors.white.withValues(alpha: 0.08);
      bgColor = Colors.white.withValues(alpha: 0.05);
      dot = '⬜';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Row(
        children: [
          Text(dot, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  assignment.title,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: assignment.submitted ? 0.4 : 0.9),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    decoration: assignment.submitted ? TextDecoration.lineThrough : null,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  assignment.courseName,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (assignment.dueDate != null)
            Text(
              _formatDue(assignment.dueDate!),
              style: TextStyle(
                color: assignment.isOverdue
                    ? const Color(0xAAFF6B6B)
                    : Colors.white.withValues(alpha: 0.35),
                fontSize: 10,
              ),
            ),
        ],
      ),
    );
  }

  String _formatDue(DateTime due) {
    final now = DateTime.now();
    final diff = due.difference(now);
    if (diff.inDays == 0) return 'today';
    if (diff.inDays == 1) return 'tomorrow';
    if (diff.inDays < 0) return '${-diff.inDays}d ago';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return DateFormat('MMM d').format(due);
  }
}

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(width: 20, height: 20,
      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white.withValues(alpha: 0.4))),
  );
}

class _Error extends StatelessWidget {
  final VoidCallback onRetry;
  const _Error({required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text('⚠️', style: TextStyle(fontSize: 24)),
      const SizedBox(height: 8),
      Text('Could not load', style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 12)),
      const SizedBox(height: 8),
      GestureDetector(
        onTap: onRetry,
        child: Text('Retry', style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12, decoration: TextDecoration.underline)),
      ),
    ]),
  );
}

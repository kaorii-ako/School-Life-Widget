import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../integrations/google_calendar/calendar_provider.dart';
import '../integrations/google_calendar/calendar_models.dart';
import '../widgets/glass_panel.dart';

class CalendarPanel extends ConsumerWidget {
  const CalendarPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(calendarProvider);
    final now = DateTime.now();

    return GlassPanel(
      width: 260,
      height: 240,
      showHeader: true,
      headerLabel: 'Google Calendar',
      headerTitle: '🗓  ${DateFormat('EEE, MMM d').format(now)}',
      headerTrailing: GestureDetector(
        onTap: () => ref.read(calendarProvider.notifier).refresh(),
        child: Icon(Icons.refresh_rounded, color: Colors.white.withValues(alpha: 0.4), size: 16),
      ),
      child: state.when(
        loading: () => const Center(child: SizedBox(width: 20, height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0x66FFFFFF)))),
        error: (_, __) => Center(child: Text('Could not load', style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 12))),
        data: (events) => _EventList(events: events),
      ),
    );
  }
}

class _EventList extends StatelessWidget {
  final List<CalendarEvent> events;
  const _EventList({required this.events});

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return Center(child: Text('No events today', style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 12)));
    }

    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: events.length,
      itemBuilder: (_, i) => _EventTile(event: events[i]),
    );
  }
}

class _EventTile extends StatelessWidget {
  final CalendarEvent event;
  const _EventTile({required this.event});

  @override
  Widget build(BuildContext context) {
    final color = event.colorHex != null ? _hexToColor(event.colorHex!) : const Color(0xFF64B4FF);
    final isNow = event.isNow;
    final isPast = event.end.isBefore(DateTime.now());

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isNow ? 0.18 : 0.08),
        borderRadius: const BorderRadius.horizontal(right: Radius.circular(12)),
        border: Border(left: BorderSide(color: color.withValues(alpha: isPast ? 0.3 : 0.8), width: 3)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              event.title,
              style: TextStyle(
                color: Colors.white.withValues(alpha: isPast ? 0.35 : 0.9),
                fontSize: 12,
                fontWeight: isNow ? FontWeight.w600 : FontWeight.w400,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          if (isNow)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('Now', style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w700)),
            )
          else if (!event.isAllDay)
            Text(
              DateFormat('HH:mm').format(event.start),
              style: TextStyle(color: Colors.white.withValues(alpha: 0.35), fontSize: 11),
            ),
        ],
      ),
    );
  }

  Color _hexToColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }
}

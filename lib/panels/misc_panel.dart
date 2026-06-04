import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../integrations/gmail/gmail_provider.dart';
import '../integrations/github/github_provider.dart';
import '../widgets/glass_panel.dart';

class MiscPanel extends ConsumerWidget {
  const MiscPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gmail = ref.watch(gmailProvider);
    final github = ref.watch(githubProvider);

    return GlassPanel(
      width: 260,
      height: 200,
      showHeader: true,
      headerLabel: 'Integrations',
      headerTitle: '⚡  Misc',
      child: Column(
        children: [
          _MiscTile(
            emoji: '📧',
            label: 'Gmail',
            value: gmail.when(
              data: (d) => d.unreadCount == 0 ? 'All read' : '${d.unreadCount} unread',
              loading: () => '…',
              error: (_, __) => 'Error',
            ),
            highlight: gmail.valueOrNull?.unreadCount != null && gmail.valueOrNull!.unreadCount > 0,
            onTap: () {},
          ),
          const SizedBox(height: 6),
          _MiscTile(
            emoji: '🐙',
            label: 'GitHub',
            value: github.when(
              data: (d) {
                if (d.unreadNotifications == 0 && d.openPRs == 0) return 'All clear';
                final parts = <String>[];
                if (d.unreadNotifications > 0) parts.add('${d.unreadNotifications} notifs');
                if (d.openPRs > 0) parts.add('${d.openPRs} PRs');
                return parts.join(' · ');
              },
              loading: () => '…',
              error: (_, __) => 'Not connected',
            ),
            highlight: github.valueOrNull != null &&
                (github.valueOrNull!.unreadNotifications > 0 || github.valueOrNull!.openPRs > 0),
            onTap: () {},
          ),
        ],
      ),
    );
  }
}

class _MiscTile extends StatelessWidget {
  final String emoji;
  final String label;
  final String value;
  final bool highlight;
  final VoidCallback onTap;

  const _MiscTile({
    required this.emoji,
    required this.label,
    required this.value,
    required this.highlight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: highlight ? Colors.white.withValues(alpha: 0.15) : Colors.white.withValues(alpha: 0.06),
            width: 0.8,
          ),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: highlight ? Colors.white.withValues(alpha: 0.12) : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                value,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: highlight ? 0.9 : 0.4),
                  fontSize: 11,
                  fontWeight: highlight ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

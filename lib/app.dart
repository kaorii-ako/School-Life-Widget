import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';
import 'core/widget_position_store.dart';
import 'integrations/google_classroom/classroom_provider.dart';
import 'integrations/google_calendar/calendar_provider.dart';
import 'integrations/gmail/gmail_provider.dart';
import 'integrations/github/github_provider.dart';
import 'panels/todo_panel.dart';
import 'panels/calendar_panel.dart';
import 'panels/misc_panel.dart';
import 'screens/settings_screen.dart';
import 'widgets/draggable_panel.dart';

class SchoolLifeWidgetApp extends StatelessWidget {
  const SchoolLifeWidgetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'School Life Widget',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.transparent,
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFF64B4FF),
          surface: const Color(0xFF1A1A2E),
        ),
      ),
      home: const _WidgetOverlay(),
      routes: {
        '/settings': (_) => const SettingsScreen(),
      },
    );
  }
}

class _WidgetOverlay extends ConsumerStatefulWidget {
  const _WidgetOverlay();

  @override
  ConsumerState<_WidgetOverlay> createState() => _WidgetOverlayState();
}

class _WidgetOverlayState extends ConsumerState<_WidgetOverlay>
    with TrayListener, WindowListener {
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    trayManager.addListener(this);
    windowManager.addListener(this);
    _setupTray();
    _setupRefreshTimers();
  }

  @override
  void dispose() {
    for (final t in _timers) t.cancel();
    trayManager.removeListener(this);
    windowManager.removeListener(this);
    super.dispose();
  }

  Future<void> _setupTray() async {
    await trayManager.setIcon('assets/tray_icon.ico');
    await trayManager.setContextMenu(Menu(items: [
      MenuItem(key: 'settings', label: 'Settings'),
      MenuItem.separator(),
      MenuItem(key: 'refresh', label: 'Refresh All'),
      MenuItem(key: 'toggle', label: 'Hide / Show'),
      MenuItem.separator(),
      MenuItem(key: 'quit', label: 'Quit'),
    ]));
  }

  void _setupRefreshTimers() {
    // Classroom: every 15 min
    _timers.add(Timer.periodic(const Duration(minutes: 15), (_) {
      ref.read(classroomProvider.notifier).refresh();
    }));
    // Calendar: every 5 min
    _timers.add(Timer.periodic(const Duration(minutes: 5), (_) {
      ref.read(calendarProvider.notifier).refresh();
    }));
    // Gmail + GitHub: every 3 min
    _timers.add(Timer.periodic(const Duration(minutes: 3), (_) {
      ref.read(gmailProvider.notifier).refresh();
      ref.read(githubProvider.notifier).refresh();
    }));
  }

  @override
  void onTrayMenuItemClick(MenuItem item) {
    switch (item.key) {
      case 'settings':
        Navigator.of(context).pushNamed('/settings');
        windowManager.show();
        windowManager.focus();
        break;
      case 'refresh':
        ref.read(classroomProvider.notifier).refresh();
        ref.read(calendarProvider.notifier).refresh();
        ref.read(gmailProvider.notifier).refresh();
        ref.read(githubProvider.notifier).refresh();
        break;
      case 'toggle':
        windowManager.isVisible().then((v) => v ? windowManager.hide() : windowManager.show());
        break;
      case 'quit':
        windowManager.destroy();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Left: Todo (full height)
          DraggablePanel(
            panelId: 'todo',
            defaultOffset: const Offset(24, 80),
            child: const TodoPanel(),
          ),
          // Right-top: Calendar
          DraggablePanel(
            panelId: 'calendar',
            defaultOffset: Offset(
              MediaQuery.of(context).size.width - 284,
              80,
            ),
            child: const CalendarPanel(),
          ),
          // Right-bottom: Misc
          DraggablePanel(
            panelId: 'misc',
            defaultOffset: Offset(
              MediaQuery.of(context).size.width - 284,
              340,
            ),
            child: const MiscPanel(),
          ),
        ],
      ),
    );
  }
}

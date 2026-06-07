import 'package:flutter/material.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';
import 'core/widget_position_store.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Future.wait([
    windowManager.ensureInitialized(),
    Window.initialize(),
    WidgetPositionStore.init(),
  ]);

  await windowManager.waitUntilReadyToShow(
    const WindowOptions(
      size: Size(1920, 1080),
      backgroundColor: Colors.transparent,
      skipTaskbar: true,
      titleBarStyle: TitleBarStyle.hidden,
      windowButtonVisibility: false,
    ),
    () async {
      await Window.setEffect(
        effect: WindowEffect.acrylic,
        color: const Color(0x18000000),
      );
      await windowManager.setAsFrameless();
      await windowManager.setPosition(Offset.zero);
      await windowManager.setIgnoreMouseEvents(false);
      await windowManager.show();
      await windowManager.focus();
    },
  );

  runApp(const ProviderScope(child: IrisOverlayApp()));
}

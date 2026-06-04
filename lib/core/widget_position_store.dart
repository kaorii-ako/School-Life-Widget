import 'dart:ui';
import 'package:shared_preferences/shared_preferences.dart';

class WidgetPositionStore {
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  static Offset getPosition(String panelId, Offset defaultOffset) {
    final x = _prefs?.getDouble('panel_${panelId}_x');
    final y = _prefs?.getDouble('panel_${panelId}_y');
    if (x == null || y == null) return defaultOffset;
    return Offset(x, y);
  }

  static Future<void> savePosition(String panelId, Offset offset) async {
    await Future.wait([
      _prefs!.setDouble('panel_${panelId}_x', offset.dx),
      _prefs!.setDouble('panel_${panelId}_y', offset.dy),
    ]);
  }

  static Future<void> resetAll() async {
    final keys = _prefs?.getKeys() ?? {};
    for (final key in keys.where((k) => k.startsWith('panel_'))) {
      await _prefs?.remove(key);
    }
  }
}

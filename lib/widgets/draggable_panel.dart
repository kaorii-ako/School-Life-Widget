import 'package:flutter/material.dart';
import '../core/widget_position_store.dart';

class DraggablePanel extends StatefulWidget {
  final String panelId;
  final Offset defaultOffset;
  final Widget child;

  const DraggablePanel({
    super.key,
    required this.panelId,
    required this.defaultOffset,
    required this.child,
  });

  @override
  State<DraggablePanel> createState() => _DraggablePanelState();
}

class _DraggablePanelState extends State<DraggablePanel> {
  late Offset _position;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _position = WidgetPositionStore.getPosition(widget.panelId, widget.defaultOffset);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() => _position += details.delta);
  }

  void _onPanEnd(DragEndDetails _) {
    WidgetPositionStore.savePosition(widget.panelId, _position);
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: _position.dx,
      top: _position.dy,
      child: GestureDetector(
        onPanStart: (_) => setState(() => _dragging = true),
        onPanUpdate: _onPanUpdate,
        onPanEnd: (e) {
          setState(() => _dragging = false);
          _onPanEnd(e);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          transformAlignment: Alignment.center,
          transform: Matrix4.identity()..scale(_dragging ? 1.01 : 1.0),
          child: widget.child,
        ),
      ),
    );
  }
}

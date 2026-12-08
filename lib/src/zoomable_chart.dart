import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:versi_tile_settings/versi_tile_settings.dart';

/// Wraps an fl_chart whose x and y ranges zoom independently.
///
/// Used by the [SettingTileType.lineChart] renderer; usable on its own.
///
/// Mouse wheel zooms around the pointer (Shift: x only, Ctrl: y only),
/// trackpad pinch zooms both, mouse drag pans, and the toolbar buttons zoom
/// each axis on their own. On touch screens a two-finger pinch zooms (a
/// horizontal pinch zooms x, a vertical one y) and moving both fingers pans;
/// the chart claims the gesture as soon as the second finger is down, so a
/// surrounding `TabBarView` or list does not take it, while one-finger
/// swipes and scrolls still pass through. [chart] builds the chart for the
/// visible window in data coordinates: left/right = min/max x, top/bottom =
/// min/max y. Set `clipData: FlClipData.all()` in the chart so lines outside the
/// window are not drawn.
class ZoomableChart extends StatefulWidget {
  const ZoomableChart({
    super.key,
    required this.bounds,
    required this.chart,
    required this.height,
    this.leftInset = 58,
    this.bottomInset = 42,
    this.maxZoom = 50,
    bool? pointerHints,
  }) : pointerHints = pointerHints ?? true;

  /// Full data range: Rect.fromLTRB(minX, minY, maxX, maxY).
  final Rect bounds;

  /// Builds the chart for the visible window (data coordinates).
  final Widget Function(Rect view) chart;

  /// Height of the chart (the toolbar is above it).
  final double height;

  /// Whether the toolbar hint talks about the mouse wheel and dragging (true)
  /// or pinching (touch screens).
  final bool pointerHints;

  /// Space the axis titles take on the left and bottom, to map the pointer
  /// to data coordinates.
  final double leftInset, bottomInset;

  /// How far each axis can zoom in (visible range = full range / maxZoom).
  final double maxZoom;

  @override
  State<ZoomableChart> createState() => _ZoomableChartState();
}

class _ZoomableChartState extends State<ZoomableChart> {
  /// Visible window; null shows everything. Kept in data coordinates so live
  /// edits to the curves do not reset the zoom.
  Rect? _view;
  double _lastPinch = 1;
  // Touch pinch: the scales at the previous update.
  double _lastScaleX = 1, _lastScaleY = 1;
  Size _plot = Size.zero;

  Rect get _visible => _clamp(_view ?? widget.bounds);

  bool get _zoomed {
    final v = _visible, b = widget.bounds;
    return v.width < b.width * 0.999 || v.height < b.height * 0.999;
  }

  Rect _clamp(Rect r) {
    final b = widget.bounds;
    final w = r.width.clamp(b.width / widget.maxZoom, b.width).toDouble();
    final h = r.height.clamp(b.height / widget.maxZoom, b.height).toDouble();
    final left = r.left.clamp(b.left, b.right - w).toDouble();
    final top = r.top.clamp(b.top, b.bottom - h).toDouble();
    return Rect.fromLTWH(left, top, w, h);
  }

  /// Scale the window by [fx] (x) and [fy] (y) around the plot fraction
  /// [anchor] (0..1 from the left and from the top); factors < 1 zoom in.
  void _zoom(double fx, double fy, [Offset anchor = const Offset(0.5, 0.5)]) {
    final v = _visible;
    final ax = v.left + anchor.dx.clamp(0, 1) * v.width;
    final ay = v.bottom - anchor.dy.clamp(0, 1) * v.height; // y grows upwards
    final b = widget.bounds;
    final w = (v.width * fx)
        .clamp(b.width / widget.maxZoom, b.width)
        .toDouble();
    final h = (v.height * fy)
        .clamp(b.height / widget.maxZoom, b.height)
        .toDouble();
    final left = ax - (ax - v.left) * w / v.width;
    final top = ay - (ay - v.top) * h / v.height;
    setState(() => _view = _clamp(Rect.fromLTWH(left, top, w, h)));
  }

  Offset _anchor(Offset local) => _plot.isEmpty
      ? const Offset(0.5, 0.5)
      : Offset(
          (local.dx - widget.leftInset) / _plot.width,
          local.dy / _plot.height,
        );

  void _onSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (e) {
      final scroll = e as PointerScrollEvent;
      final f = math.exp(scroll.scrollDelta.dy / 400);
      final keys = HardwareKeyboard.instance;
      final xOnly = keys.isShiftPressed, yOnly = keys.isControlPressed;
      _zoom(yOnly ? 1 : f, xOnly ? 1 : f, _anchor(scroll.localPosition));
    });
  }

  void _onMove(PointerMoveEvent e) {
    if (e.kind != PointerDeviceKind.mouse ||
        e.buttons & kPrimaryMouseButton == 0)
      return;
    if (!_zoomed || _plot.isEmpty) return;
    final v = _visible;
    final dx = -e.delta.dx / _plot.width * v.width;
    final dy = e.delta.dy / _plot.height * v.height;
    setState(() => _view = _clamp(v.translate(dx, dy)));
  }

  void _onTouchStart(ScaleStartDetails details) {
    _lastScaleX = 1;
    _lastScaleY = 1;
  }

  void _onTouchUpdate(ScaleUpdateDetails details) {
    if (details.pointerCount < 2 ||
        details.horizontalScale <= 0 ||
        details.verticalScale <= 0)
      return;
    final fx = _lastScaleX / details.horizontalScale;
    final fy = _lastScaleY / details.verticalScale;
    _lastScaleX = details.horizontalScale;
    _lastScaleY = details.verticalScale;
    _zoom(fx, fy, _anchor(details.localFocalPoint));
    // Moving both fingers pans.
    final v = _visible;
    final delta = details.focalPointDelta;
    if (_zoomed && !_plot.isEmpty && delta != Offset.zero) {
      setState(
        () => _view = _clamp(
          v.translate(
            -delta.dx / _plot.width * v.width,
            delta.dy / _plot.height * v.height,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget button(IconData icon, String tip, VoidCallback? onPressed) =>
        IconButton(
          icon: Icon(icon, size: 18),
          tooltip: tip,
          visualDensity: VisualDensity.compact,
          onPressed: onPressed,
        );
    final label = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 2,
          children: [
            Text('X', style: label),
            button(Icons.zoom_out, 'Zoom out x', () => _zoom(1.5, 1)),
            button(Icons.zoom_in, 'Zoom in x', () => _zoom(1 / 1.5, 1)),
            const SizedBox(width: 8),
            Text('Y', style: label),
            button(Icons.zoom_out, 'Zoom out y', () => _zoom(1, 1.5)),
            button(Icons.zoom_in, 'Zoom in y', () => _zoom(1, 1 / 1.5)),
            const SizedBox(width: 8),
            button(
              Icons.fit_screen,
              'Show all',
              _zoomed ? () => setState(() => _view = null) : null,
            ),
            Text(
              widget.pointerHints
                  ? 'Scroll to zoom (Shift: x, Ctrl: y), drag to pan'
                  : 'Pinch or use the buttons to zoom',
              style: label,
            ),
          ],
        ),
        SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              _plot = Size(
                math.max(1, constraints.maxWidth - widget.leftInset),
                math.max(1, constraints.maxHeight - widget.bottomInset),
              );
              return Listener(
                onPointerSignal: _onSignal,
                onPointerMove: _onMove,
                onPointerPanZoomStart: (_) => _lastPinch = 1,
                onPointerPanZoomUpdate: (e) {
                  if (e.scale <= 0) return;
                  final f = _lastPinch / e.scale;
                  _lastPinch = e.scale;
                  _zoom(f, f, _anchor(e.localPosition));
                },
                child: RawGestureDetector(
                  gestures: {
                    _PinchGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<
                          _PinchGestureRecognizer
                        >(
                          () => _PinchGestureRecognizer(debugOwner: this),
                          (recognizer) => recognizer
                            ..onStart = _onTouchStart
                            ..onUpdate = _onTouchUpdate,
                        ),
                  },
                  child: MouseRegion(
                    cursor: _zoomed
                        ? SystemMouseCursors.grab
                        : MouseCursor.defer,
                    child: widget.chart(_visible),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// A touch-only [ScaleGestureRecognizer] for two-finger pinches.
///
/// It never wins with one finger, so one-finger swipes and scrolls go to the
/// surrounding tab view or list. As soon as a second finger is down it claims
/// the gesture, before a tab swipe or scroll can take it.
class _PinchGestureRecognizer extends ScaleGestureRecognizer {
  _PinchGestureRecognizer({super.debugOwner})
    : super(supportedDevices: {PointerDeviceKind.touch});

  final _down = <int>{};

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _down.add(event.pointer);
    if (_down.length >= 2) resolve(GestureDisposition.accepted);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerUpEvent || event is PointerCancelEvent)
      _down.remove(event.pointer);
    super.handleEvent(event);
  }

  @override
  void resolve(GestureDisposition disposition) {
    // One finger is a swipe or a scroll, not a pinch: do not take it.
    if (disposition == GestureDisposition.accepted && _down.length < 2) return;
    super.resolve(disposition);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _down.clear();
    super.didStopTrackingLastPointer(pointer);
  }
}

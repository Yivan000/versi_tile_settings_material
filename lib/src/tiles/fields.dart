import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:versi_tile_settings/versi_tile_settings.dart';

import 'narrow.dart';

/// [SettingTileType.text]: an outlined [TextField]. Keeps its own text while
/// focused so outside rebuilds do not overwrite typing; a new
/// [SettingTile.revision] shows the value again.
class TextFieldTile extends StatefulWidget with SettingTileWidget<String> {
  /// Shows [tile] with [value].
  const TextFieldTile({
    super.key,
    required this.tile,
    required this.value,
    required this.enabled,
    this.onChanged,
    this.onChanging,
  });

  @override
  final SettingTile tile;
  @override
  final String value;
  @override
  final bool enabled;
  @override
  final ValueChanged<String>? onChanged;
  @override
  final ValueChanged<String>? onChanging;

  @override
  State<TextFieldTile> createState() => _TextFieldTileState();
}

class _TextFieldTileState extends State<TextFieldTile> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );
  final _focus = FocusNode();
  String? _localError;

  @override
  void didUpdateWidget(covariant TextFieldTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    final value = widget.value;
    final reset = widget.tile.revision != oldWidget.tile.revision;
    if ((reset || (value != oldWidget.value && !_focus.hasFocus)) &&
        _controller.text != value) {
      _controller.text = value;
      _localError = null;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _commit(String text) {
    final error = widget.tile.validator?.call(text);
    setState(() => _localError = error);
    if (error == null) widget.onChanged?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final tile = widget.tile;
    final apply = tile.applyLabel;
    final onChanged = widget.onChanged;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _controller,
            focusNode: _focus,
            enabled: onChanged != null,
            textInputAction: TextInputAction.done,
            onSubmitted: _commit,
            onChanged: apply == null ? _commit : null,
            decoration: InputDecoration(
              labelText: tile.title,
              hintText: tile.hint,
              helperText: tile.subtitle,
              helperMaxLines: 3,
              errorText: _localError ?? tile.errorText,
              suffixText: tile.unit,
              border: const OutlineInputBorder(),
            ),
          ),
          if (apply != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onChanged == null
                    ? null
                    : () => _commit(_controller.text),
                child: Text(apply),
              ),
            ),
        ],
      ),
    );
  }
}

/// [SettingTileType.numberField] (`NumberFieldTile<double>`) and
/// [SettingTileType.integerField] (`NumberFieldTile<int>`, digits only): a
/// dense outlined [TextField] with a range. Valid text commits its value;
/// invalid or empty text commits null and shows why
/// ([SettingNumberFieldLogic]).
class NumberFieldTile<T extends num> extends StatefulWidget
    with SettingTileWidget<T?> {
  /// Shows [tile] with [value].
  const NumberFieldTile({
    super.key,
    required this.tile,
    required this.value,
    required this.enabled,
    this.onChanged,
    this.onChanging,
  });

  @override
  final SettingTile tile;
  @override
  final T? value;
  @override
  final bool enabled;
  @override
  final ValueChanged<T?>? onChanged;
  @override
  final ValueChanged<T?>? onChanging;

  @override
  State<NumberFieldTile<T>> createState() => _NumberFieldTileState<T>();
}

class _NumberFieldTileState<T extends num> extends State<NumberFieldTile<T>> {
  late final TextEditingController _controller = TextEditingController(
    text: _logic.format(widget.value),
  );
  final _focus = FocusNode();

  SettingNumberFieldLogic get _logic => SettingNumberFieldLogic(widget.tile);

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && widget.tile.commitOnSubmit)
        _commit(_controller.text);
    });
  }

  @override
  void didUpdateWidget(covariant NumberFieldTile<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Follow outside changes (resets, other clients) unless the user is typing
    // or the text already means that value.
    final next = widget.value;
    if (widget.tile.revision != oldWidget.tile.revision) {
      _controller.text = _logic.format(next);
    } else if (next != oldWidget.value &&
        next != null &&
        !_focus.hasFocus &&
        num.tryParse(_controller.text) != next) {
      _controller.text = _logic.format(next);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _commit(String text) {
    setState(() {});
    widget.onChanged?.call(_logic.parse(text) as T?);
  }

  @override
  Widget build(BuildContext context) {
    final tile = widget.tile;
    final logic = _logic;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: TextField(
        controller: _controller,
        focusNode: _focus,
        enabled: widget.onChanged != null,
        keyboardType: TextInputType.numberWithOptions(
          decimal: !logic.isInteger,
          signed: logic.signed,
        ),
        inputFormatters: logic.isInteger
            ? [FilteringTextInputFormatter.allow(RegExp(r'[-0-9]'))]
            : null,
        textInputAction: TextInputAction.done,
        onChanged: tile.commitOnSubmit ? (_) => setState(() {}) : _commit,
        onSubmitted: tile.commitOnSubmit ? _commit : null,
        decoration: InputDecoration(
          labelText: tile.title,
          hintText: tile.hint,
          helperText: logic.helperText,
          helperMaxLines: 3,
          suffixText: tile.unit,
          isDense: true,
          border: const OutlineInputBorder(),
          errorText: logic.error(_controller.text) ?? tile.errorText,
        ),
      ),
    );
  }
}

/// [SettingTileType.textChips]: the title, an outlined [TextField] with an
/// add button, and the entries as [InputChip]s with a delete button. Enter
/// or the add button adds the text and clears the field.
class TextChipsTile extends StatefulWidget
    with SettingTileWidget<List<String>> {
  /// Shows [tile] with [value].
  const TextChipsTile({
    super.key,
    required this.tile,
    required this.value,
    required this.enabled,
    this.onChanged,
    this.onChanging,
  });

  @override
  final SettingTile tile;
  @override
  final List<String> value;
  @override
  final bool enabled;
  @override
  final ValueChanged<List<String>>? onChanged;
  @override
  final ValueChanged<List<String>>? onChanging;

  @override
  State<TextChipsTile> createState() => _TextChipsTileState();
}

class _TextChipsTileState extends State<TextChipsTile> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add() {
    final next = settingTextChipsAdded(widget.value, _controller.text);
    _controller.clear();
    _focus.requestFocus(); // keep typing the next entry
    if (next != null) widget.onChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final tile = widget.tile;
    final onChanged = widget.onChanged;
    final enabled = onChanged != null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            focusNode: _focus,
            enabled: enabled,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _add(),
            decoration: InputDecoration(
              labelText: tile.title,
              hintText: tile.hint,
              helperText: tile.subtitle,
              helperMaxLines: 3,
              isDense: true,
              border: const OutlineInputBorder(),
              errorText: tile.errorText,
              suffixIcon: IconButton(
                tooltip: 'Add',
                icon: const Icon(Icons.add),
                onPressed: enabled ? _add : null,
              ),
            ),
          ),
          if (widget.value.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final chip in widget.value)
                  InputChip(
                    label: Text(chip),
                    isEnabled: enabled,
                    onDeleted: enabled
                        ? () => onChanged([...widget.value]..remove(chip))
                        : null,
                    deleteButtonTooltipMessage: 'Remove',
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// [SettingTileType.timeRange]: the title with two `HH:MM` fields (start and
/// end), each with a clock button that opens a 24-hour [showTimePicker].
/// A field commits on Enter or when it loses focus; text that is not a time
/// gets a red outline and is not committed.
class TimeRangeTile extends StatefulWidget
    with SettingTileWidget<SettingTimeRange> {
  /// Shows [tile] with [value].
  const TimeRangeTile({
    super.key,
    required this.tile,
    required this.value,
    required this.enabled,
    this.onChanged,
    this.onChanging,
  });

  @override
  final SettingTile tile;
  @override
  final SettingTimeRange value;
  @override
  final bool enabled;
  @override
  final ValueChanged<SettingTimeRange>? onChanged;
  @override
  final ValueChanged<SettingTimeRange>? onChanging;

  @override
  State<TimeRangeTile> createState() => _TimeRangeTileState();
}

class _TimeRangeTileState extends State<TimeRangeTile> {
  late final _start = TextEditingController(
    text: SettingTimeRange.formatTime(widget.value.start),
  );
  late final _end = TextEditingController(
    text: SettingTimeRange.formatTime(widget.value.end),
  );
  final _startFocus = FocusNode();
  final _endFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _startFocus.addListener(() {
      if (!_startFocus.hasFocus) _commit();
    });
    _endFocus.addListener(() {
      if (!_endFocus.hasFocus) _commit();
    });
  }

  @override
  void didUpdateWidget(covariant TimeRangeTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Follow outside changes unless the user is typing in that field.
    final reset = widget.tile.revision != oldWidget.tile.revision;
    if (reset || (widget.value != oldWidget.value && !_startFocus.hasFocus)) {
      _start.text = SettingTimeRange.formatTime(widget.value.start);
    }
    if (reset || (widget.value != oldWidget.value && !_endFocus.hasFocus)) {
      _end.text = SettingTimeRange.formatTime(widget.value.end);
    }
  }

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    _startFocus.dispose();
    _endFocus.dispose();
    super.dispose();
  }

  /// Commits both fields when both are valid times and something changed.
  void _commit() {
    if (!mounted) return;
    setState(() {}); // update the error outlines
    final start = SettingTimeRange.parseTime(_start.text);
    final end = SettingTimeRange.parseTime(_end.text);
    if (start == null || end == null) return;
    final next = SettingTimeRange(start, end);
    // Show the typed times as HH:MM.
    _start.text = SettingTimeRange.formatTime(start);
    _end.text = SettingTimeRange.formatTime(end);
    if (next != widget.value) widget.onChanged?.call(next);
  }

  Future<void> _pick(TextEditingController controller) async {
    final minutes = SettingTimeRange.parseTime(controller.text) ?? 0;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    controller.text = SettingTimeRange.formatTime(
      picked.hour * 60 + picked.minute,
    );
    _commit();
  }

  Widget _field(
    TextEditingController controller,
    FocusNode focus,
    String label,
    bool enabled,
  ) {
    final valid = SettingTimeRange.parseTime(controller.text) != null;
    return SizedBox(
      width: 120,
      child: TextField(
        controller: controller,
        focusNode: focus,
        enabled: enabled,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.datetime,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9:.h]')),
        ],
        textInputAction: TextInputAction.done,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _commit(),
        decoration: InputDecoration(
          labelText: label,
          hintText: 'HH:MM',
          isDense: true,
          border: const OutlineInputBorder(),
          error: valid ? null : const SizedBox.shrink(),
          suffixIcon: IconButton(
            tooltip: 'Pick a time',
            icon: const Icon(Icons.schedule, size: 18),
            visualDensity: VisualDensity.compact,
            onPressed: enabled ? () => _pick(controller) : null,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tile = widget.tile;
    final enabled = widget.onChanged != null;
    final fields = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _field(_start, _startFocus, 'Start', enabled),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Text('–'),
        ),
        _field(_end, _endFocus, 'End', enabled),
      ],
    );
    final title = Text(tile.title);
    final subtitle = tile.subtitle == null ? null : Text(tile.subtitle!);
    // Narrow screens: the two fields go under the title.
    return NarrowBuilder(
      builder: (context, narrow) => narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(enabled: enabled, title: title, subtitle: subtitle),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Align(alignment: Alignment.centerLeft, child: fields),
                ),
              ],
            )
          : ListTile(
              enabled: enabled,
              title: title,
              subtitle: subtitle,
              trailing: fields,
            ),
    );
  }
}

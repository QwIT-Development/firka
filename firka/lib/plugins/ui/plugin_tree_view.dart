part of 'plugin_view.dart';

/// Resolves a manifest or UI icon, `'<FirkaIconType>:<name>'` such as
/// `'majesticons:book-open'`. Unknown names give a question mark, malformed
/// input nothing.
Widget pluginIcon(String spec, {Color? color, double? size}) {
  final split = spec.indexOf(':');
  if (split <= 0) return const SizedBox.shrink();
  final type = switch (spec.substring(0, split)) {
    'majesticons' => FirkaIconType.majesticons,
    'majesticons-local' => FirkaIconType.majesticonsLocal,
    'icons' => FirkaIconType.icons,
    _ => null,
  };
  if (type == null) return const SizedBox.shrink();
  final name = spec.substring(split + 1);
  if (name.isEmpty) return const SizedBox.shrink();
  return FirkaIconWidget(
    type,
    type == FirkaIconType.majesticons
        ? (kMajesticonsByName[name] ?? Majesticon.questionCircleSolid)
        : name,
    color: color ?? appStyle.colors.textPrimary,
    size: size,
  );
}

Color _color(wit.Color? c) => switch (c) {
  null => appStyle.colors.textPrimary,
  wit.ColorTokenCase(:final colorToken) => switch (colorToken) {
    wit.ColorToken.background => appStyle.colors.background,
    wit.ColorToken.card => appStyle.colors.card,
    wit.ColorToken.cardTranslucent => appStyle.colors.cardTranslucent,
    wit.ColorToken.accent => appStyle.colors.accent,
    wit.ColorToken.secondary => appStyle.colors.secondary,
    wit.ColorToken.textPrimary => appStyle.colors.textPrimary,
    wit.ColorToken.textSecondary => appStyle.colors.textSecondary,
    wit.ColorToken.textTertiary => appStyle.colors.textTertiary,
    wit.ColorToken.a10p => appStyle.colors.a10p,
    wit.ColorToken.a15p => appStyle.colors.a15p,
    wit.ColorToken.warning => appStyle.colors.warningAccent,
    wit.ColorToken.error => appStyle.colors.errorAccent,
    wit.ColorToken.grade1 => appStyle.colors.grade1,
    wit.ColorToken.grade2 => appStyle.colors.grade2,
    wit.ColorToken.grade3 => appStyle.colors.grade3,
    wit.ColorToken.grade4 => appStyle.colors.grade4,
    wit.ColorToken.grade5 => appStyle.colors.grade5,
  },
  wit.ColorArgb(:final value) => Color(value),
};

TextStyle _style(wit.TextStyle style, Color color) => switch (style) {
  wit.TextStyle.h1 => appStyle.fonts.H_H1,
  wit.TextStyle.h2 => appStyle.fonts.H_H2,
  wit.TextStyle.h18 => appStyle.fonts.H_18px,
  wit.TextStyle.h16 => appStyle.fonts.H_16px,
  wit.TextStyle.b16r => appStyle.fonts.B_16R,
  wit.TextStyle.b16sb => appStyle.fonts.B_16SB,
  wit.TextStyle.b14r => appStyle.fonts.B_14R,
  wit.TextStyle.b14sb => appStyle.fonts.B_14SB,
  wit.TextStyle.b12r => appStyle.fonts.B_12R,
  wit.TextStyle.p14 => appStyle.fonts.P_14,
  wit.TextStyle.mono => const TextStyle(fontFamily: 'monospace'),
}.apply(color: color);

MainAxisAlignment _mainAxis(wit.Align a) => switch (a) {
  wit.Align.start => MainAxisAlignment.start,
  wit.Align.center => MainAxisAlignment.center,
  wit.Align.end => MainAxisAlignment.end,
  wit.Align.stretch => MainAxisAlignment.start,
  wit.Align.spaceBetween => MainAxisAlignment.spaceBetween,
};

CrossAxisAlignment _crossAxis(wit.Align a) => switch (a) {
  wit.Align.start => CrossAxisAlignment.start,
  wit.Align.center => CrossAxisAlignment.center,
  wit.Align.end => CrossAxisAlignment.end,
  wit.Align.stretch => CrossAxisAlignment.stretch,
  wit.Align.spaceBetween => CrossAxisAlignment.start,
};

/// Draws a flat node arena. A node that points outside the arena or at a
/// cycle renders nothing instead of throwing.
class PluginTreeView extends StatelessWidget {
  const PluginTreeView({
    super.key,
    required this.tree,
    required this.onEvent,
    this.pluginDir,
  });

  final wit.UiTree tree;

  /// Gets the handler name the node was built with and what happened to it
  final void Function(String handler, wit.EventData data) onEvent;

  /// Where the plugin's files are, for image assets
  final String? pluginDir;

  @override
  Widget build(BuildContext context) =>
      _node(context, tree.root, const {}) ?? const SizedBox.shrink();

  Widget? _node(BuildContext context, int index, Set<int> ancestors) {
    if (index < 0 || index >= tree.nodes.length || ancestors.contains(index)) {
      return null;
    }
    final node = tree.nodes[index];
    final key = node.key == null ? null : ValueKey(node.key);
    final built = _build(context, node.kind, {...ancestors, index});
    if (built == null) return null;
    return key == null ? built : KeyedSubtree(key: key, child: built);
  }

  List<Widget> _children(BuildContext context, List<int> ids, Set<int> path) =>
      [for (final id in ids) ?_node(context, id, path)];

  void _tap(String handler) => onEvent(handler, const wit.EventDataTap());

  Widget? _build(BuildContext context, wit.NodeKind kind, Set<int> path) {
    final s = appStyle;
    return switch (kind) {
      wit.NodeKindColumn(:final flex) => Column(
        spacing: flex.gap,
        mainAxisAlignment: _mainAxis(flex.main),
        crossAxisAlignment: _crossAxis(flex.cross),
        children: _children(context, flex.children, path),
      ),
      wit.NodeKindRow(:final flex) => Row(
        spacing: flex.gap,
        mainAxisAlignment: _mainAxis(flex.main),
        crossAxisAlignment: _crossAxis(flex.cross),
        children: _children(context, flex.children, path),
      ),
      wit.NodeKindPadding(:final padding) => Padding(
        padding: EdgeInsets.fromLTRB(
          padding.insets.left,
          padding.insets.top,
          padding.insets.right,
          padding.insets.bottom,
        ),
        child: _node(context, padding.child, path),
      ),
      wit.NodeKindSized(:final sizedBox) => SizedBox(
        width: sizedBox.width,
        height: sizedBox.height,
        child: _node(context, sizedBox.child, path),
      ),
      wit.NodeKindExpanded(:final value) => Expanded(
        child: _node(context, value, path) ?? const SizedBox.shrink(),
      ),
      wit.NodeKindScroll(:final value) =>
        _node(context, value, path) == null
            ? null
            : SingleChildScrollView(child: _node(context, value, path)),
      wit.NodeKindSpacer(:final value) => _Gap(value),
      wit.NodeKindDivider() => Divider(color: s.colors.shadowColor, height: 1),
      wit.NodeKindText(:final text) => Text(
        text.value,
        style: _style(text.style, _color(text.color)),
        maxLines: text.maxLines,
        overflow: text.maxLines == null ? null : TextOverflow.ellipsis,
      ),
      wit.NodeKindHeading(:final value) => Heading(value),
      wit.NodeKindIcon(:final icon) => pluginIcon(
        icon.name,
        color: _color(icon.color),
        size: icon.size,
      ),
      wit.NodeKindImage(:final image) => _image(image, context),
      wit.NodeKindCard(:final card) => GestureDetector(
        onTap: card.onTap == null ? null : () => _tap(card.onTap!),
        child: FirkaCard(
          left: [for (final id in card.left) ?_node(context, id, path)],
          center: [for (final id in card.center) ?_node(context, id, path)],
          right: [for (final id in card.right) ?_node(context, id, path)],
          color: card.color == null ? null : _color(card.color),
        ),
      ),
      wit.NodeKindButton(:final button) => GestureDetector(
        onTap: () => _tap(button.onTap),
        child: Center(
          // FirkaButton takes only Material icons, so a plugin icon goes before it
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              ?button.icon == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 12),
                      child: pluginIcon(
                        button.icon!.name,
                        color: _color(button.icon!.color),
                        size: 20,
                      ),
                    ),
              FirkaButton(
                text: button.label,
                bgColor: switch (button.style) {
                  wit.ButtonStyle.primary => s.colors.accent,
                  wit.ButtonStyle.secondary => s.colors.buttonSecondaryFill,
                  wit.ButtonStyle.text => Colors.transparent,
                },
                fontStyle: s.fonts.B_16R.apply(
                  color: button.style == wit.ButtonStyle.primary
                      ? s.colors.textSecondaryLight
                      : s.colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
      wit.NodeKindIconButton(:final iconButton) => FirkaIconButton(
        onTap: () => _tap(iconButton.onTap),
        child: pluginIcon(
          iconButton.icon.name,
          color: _color(iconButton.icon.color),
          size: iconButton.icon.size,
        ),
      ),
      wit.NodeKindToggle(:final toggle) => Switch(
        value: toggle.value,
        activeTrackColor: s.colors.accent,
        onChanged: (v) => onEvent(toggle.onChange, wit.EventDataToggled(v)),
      ),
      wit.NodeKindSlider(:final slider) => Slider(
        value: slider.value.clamp(slider.min, slider.max),
        min: slider.min,
        max: slider.max,
        divisions: slider.step == null || slider.step! <= 0
            ? null
            : ((slider.max - slider.min) / slider.step!).round().clamp(1, 1000),
        activeColor: s.colors.accent,
        onChanged: (v) => onEvent(slider.onChange, wit.EventDataSlid(v)),
      ),
      wit.NodeKindTextField(:final textField) => TextField(
        controller: TextEditingController(text: textField.value),
        obscureText: textField.obscure,
        decoration: InputDecoration(
          hintText: textField.hint,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onChanged: textField.onChange == null
            ? null
            : (v) => onEvent(textField.onChange!, wit.EventDataChanged(v)),
        onSubmitted: textField.onSubmit == null
            ? null
            : (v) => onEvent(textField.onSubmit!, wit.EventDataSubmitted(v)),
      ),
      wit.NodeKindChips(:final chips) => TabChips(
        labels: chips.labels,
        selected: chips.selected.clamp(0, chips.labels.length - 1),
        onSelected: (i) => onEvent(chips.onSelect, wit.EventDataSelected(i)),
      ),
      wit.NodeKindTable(:final table) => StatsForNerdsTable(rows: table.rows),
      wit.NodeKindListView(:final listView) => _listView(
        listView,
        path,
        context,
      ),
      wit.NodeKindTintedIcon(:final tintedIcon) => TintedIconCircle(
        color: _color(tintedIcon.color),
        icon: pluginIcon(
          tintedIcon.icon.name,
          color: _color(tintedIcon.icon.color),
          size: tintedIcon.icon.size,
        ),
      ),
      wit.NodeKindBackHeader(:final value) => BackHeader(value),
      wit.NodeKindGrade(:final grade) =>
        grade.numeric == null
            ? FilledCircle(
                diameter: 36,
                color: s.colors.accent.withAlpha(38),
                child: Text(
                  grade.value,
                  style: s.fonts.B_14SB.apply(color: s.colors.accent),
                ),
              )
            : GradeWidget.gradeValue(grade.numeric),
      wit.NodeKindSpinner() => DelayedSpinnerWidget(),
      wit.NodeKindCanvas(:final canvas) => _Canvas(canvas),
    };
  }

  Widget? _image(wit.Image image, BuildContext context) {
    final dir = pluginDir;
    if (dir == null) return null;
    final file = File(p.join(dir, image.asset));
    if (!file.existsSync()) return null;
    return Image.file(
      file,
      width: image.width,
      height: image.height,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }

  Widget _listView(wit.ListView view, Set<int> path, BuildContext context) {
    final children = _children(context, view.children, path);
    Widget list = ListView(
      primary: view.onRefresh == null,
      shrinkWrap: view.onRefresh != null,
      children: children,
    );
    final onRefresh = view.onRefresh;
    if (onRefresh == null) return list;
    return DaveRefresh(
      onRefresh: () async => onEvent(onRefresh, const wit.EventDataRefresh()),
      child: list,
    );
  }
}

class _Canvas extends StatelessWidget {
  const _Canvas(this.canvas);

  final wit.Canvas canvas;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: canvas.width,
    height: canvas.height,
    child: CustomPaint(painter: _CanvasPainter(canvas)),
  );
}

class _CanvasPainter extends CustomPainter {
  _CanvasPainter(this.canvas);

  final wit.Canvas canvas;

  @override
  void paint(Canvas c, Size size) {
    final paint = Paint();
    for (final op in canvas.ops) {
      switch (op) {
        case wit.DrawOpRect(:final rectOp):
          paint.color = _color(rectOp.color);
          c.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(rectOp.x, rectOp.y, rectOp.width, rectOp.height),
              Radius.circular(rectOp.radius),
            ),
            paint,
          );
        case wit.DrawOpCircle(:final circleOp):
          paint.color = _color(circleOp.color);
          c.drawCircle(Offset(circleOp.x, circleOp.y), circleOp.radius, paint);
        case wit.DrawOpLine(:final lineOp):
          paint
            ..color = _color(lineOp.color)
            ..strokeWidth = lineOp.stroke
            ..style = PaintingStyle.stroke;
          c.drawLine(
            Offset(lineOp.x1, lineOp.y1),
            Offset(lineOp.x2, lineOp.y2),
            paint,
          );
          paint.style = PaintingStyle.fill;
        case wit.DrawOpLabel(:final labelOp):
          final painter = TextPainter(
            text: TextSpan(
              text: labelOp.value,
              style: _style(labelOp.style, _color(labelOp.color)),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          painter.paint(c, Offset(labelOp.x, labelOp.y));
      }
    }
  }

  @override
  bool shouldRepaint(_CanvasPainter old) => old.canvas != canvas;
}

/// A spacer is a gap along whichever row or column holds it
class _Gap extends StatelessWidget {
  const _Gap(this.size);

  final double size;

  @override
  Widget build(BuildContext context) {
    var axis = Axis.vertical;
    context.visitAncestorElements((e) {
      final w = e.widget;
      if (w is! Flex) return true;
      axis = w.direction;
      return false;
    });
    return axis == Axis.horizontal
        ? SizedBox(width: size)
        : SizedBox(height: size);
  }
}

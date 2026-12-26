import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../../core/theme/context_extensions.dart';
import '../../../../core/widgets/app_text_magnifier.dart';
import 'caret_handle_controller.dart';
import 'selection_handles_controller.dart';
import 'text_handle.dart';
import 'text_handle_drag.dart';

/// Shows the handles of the caret and the selection over the page, under
/// sheets, and the magnifier while one is dragged. [child] has a
/// [TextHandleAnchor] for each over its text.
class EditorHandles extends StatefulWidget {
  const EditorHandles({
    super.key,
    required this.caret,
    required this.selection,
    required this.child,
  });

  final CaretHandleController caret;
  final SelectionHandlesController selection;
  final Widget child;

  @override
  State<EditorHandles> createState() => _EditorHandlesState();
}

class _EditorHandlesState extends State<EditorHandles> {
  final _portal = OverlayPortalController()..show();

  late final _changes = Listenable.merge([widget.caret, widget.selection]);

  TextHandleDrag get _selectionDrag => widget.selection.drag;

  /// The handle nearest to [finger] gets the drag.
  bool _startSelectionDrag(Offset finger) {
    double distanceTo(SelectionEdge edge) {
      final tip = widget.selection.tipOf(edge);
      if (tip == null || !widget.selection.isVisible(edge)) {
        return double.infinity;
      }
      final handle = TextHandle.rectOf(
        context,
        _typeOf(edge),
        widget.selection.lineHeightOf(edge),
      );
      return (tip + handle.center - finger).distance;
    }

    final isStartNearest =
        distanceTo(SelectionEdge.start) < distanceTo(SelectionEdge.end);
    return widget.selection.startDrag(
      finger,
      isStartNearest ? SelectionEdge.start : SelectionEdge.end,
    );
  }

  static TextSelectionHandleType _typeOf(SelectionEdge edge) => switch (edge) {
    SelectionEdge.start => TextSelectionHandleType.left,
    SelectionEdge.end => TextSelectionHandleType.right,
  };

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _portal,
    overlayChildBuilder: (context) => ListenableBuilder(
      listenable: _changes,
      builder: (context, _) => Stack(
        children: [
          // Under the handles, which would show in it otherwise.
          Positioned.fill(child: _buildMagnifier()),
          Positioned(left: 0, top: 0, child: _buildCaretHandle()),
          for (final edge in SelectionEdge.values)
            Positioned(left: 0, top: 0, child: _buildSelectionHandle(edge)),
        ],
      ),
    ),
    child: widget.child,
  );

  Widget _buildMagnifier() => Stack(
    children: [
      for (final drag in [widget.caret.drag, _selectionDrag])
        if (drag.isActive) AppTextMagnifier(info: drag.magnified),
    ],
  );

  Widget _buildCaretHandle() => TextHandle(
    link: widget.caret.link,
    type: TextSelectionHandleType.collapsed,
    isVisible: widget.caret.isVisible,
    onDragStart: widget.caret.startDrag,
    onDragUpdate: widget.caret.drag.update,
    onDragEnd: widget.caret.endDrag,
    onTap: widget.caret.tap,
  );

  Widget _buildSelectionHandle(SelectionEdge edge) => TextHandle(
    link: widget.selection.linkOf(edge),
    type: _typeOf(edge),
    lineHeight: widget.selection.lineHeightOf(edge),
    isVisible: widget.selection.isVisible(edge),
    onDragStart: _startSelectionDrag,
    onDragUpdate: _selectionDrag.update,
    onDragEnd: widget.selection.endDrag,
    onTap: context.isCupertino ? null : widget.selection.onTap,
  );
}

/// Keeps Quill's own handles off the screen.
class HiddenSelectionControls extends EmptyTextSelectionControls {
  static const double _farAway = 1e5; // off-scale: past any screen

  @override
  Offset getHandleAnchor(TextSelectionHandleType type, double textLineHeight) =>
      const Offset(_farAway, _farAway);
}

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/motion/haptics.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/context_extensions.dart';
import '../../../core/theme/tokens/anchor_tokens.dart';
import '../../../core/widgets/anchor_sheet.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/grouped_list.dart';
import '../../../core/widgets/pill.dart';
import '../../../l10n/l10n.dart';
import '../../tags/presentation/tag_colors.dart';
import '../data/widget_setup_channel.dart';

/// What a Notes widget shows: all notes, the pinned ones, or one tag.
enum WidgetShow {
  all,
  pinned,
  tag;

  static WidgetShow of(String? name) =>
      values.firstWhere((show) => show.name == name, orElse: () => all);
}

/// Picks the note a Note widget shows.
class WidgetNotePicker extends StatefulWidget {
  const WidgetNotePicker({
    super.key,
    required this.choices,
    required this.current,
    required this.onPick,
  });

  final WidgetChoices choices;
  final String? current;
  final ValueChanged<String> onPick;

  @override
  State<WidgetNotePicker> createState() => _WidgetNotePickerState();
}

class _WidgetNotePickerState extends State<WidgetNotePicker> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final query = _query.text.trim().toLowerCase();
    final shown = widget.choices.notes.where(
      (note) =>
          query.isEmpty ||
          (note.name ?? '').toLowerCase().contains(query) ||
          (note.detail ?? '').toLowerCase().contains(query),
    );
    final pinned = shown.where((note) => note.isPinned).toList();
    final others = shown.where((note) => !note.isPinned).toList();
    Widget group(String label, List<WidgetChoiceNote> notes) => Section(
      label: label,
      child: GroupedList(
        semanticLabel: label,
        children: [
          for (final note in notes)
            GroupedListTile(
              label: note.name ?? l10n.noteUntitled,
              subtitle: note.detail,
              maxLines: 1,
              leading: NoteSwatch(palette: note.palette),
              leadingWidth: _swatchSize,
              checked: note.id == widget.current ? true : null,
              onTap: () {
                Haptics.selection();
                widget.onPick(note.id);
              },
            ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(
          title: l10n.widgetChooseNote,
          subtitle: l10n.widgetSetupNoteHint,
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, context.density.space16),
          child: AppTextField(
            controller: _query,
            icon: LucideIcons.search,
            hint: l10n.searchNotes,
            textInputAction: TextInputAction.search,
            onChanged: (_) {
              expandSheet(context);
              setState(() {});
            },
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              if (pinned.isEmpty && others.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: context.density.space16,
                  ),
                  child: Text(
                    l10n.widgetEmpty,
                    style: AppTypography.secondary.copyWith(
                      color: context.anchor.appMuted,
                    ),
                  ),
                ),
              if (pinned.isNotEmpty) group(l10n.groupPinned, pinned),
              if (pinned.isNotEmpty && others.isNotEmpty)
                SizedBox(height: Section.gapOf(context)),
              if (others.isNotEmpty) group(l10n.groupOthers, others),
              const SheetBottomSpace(),
            ],
          ),
        ),
      ],
    );
  }
}

const double _swatchSize = 28; // off-scale: a note color swatch

/// A note's color as a small rounded square.
class NoteSwatch extends StatelessWidget {
  const NoteSwatch({super.key, required this.palette});

  final String palette;

  @override
  Widget build(BuildContext context) {
    final colors =
        context.anchor.notes[palette] ?? context.anchor.notes['none']!;
    return Container(
      width: _swatchSize,
      height: _swatchSize,
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(AnchorTokens.radiusTile),
        border: Border.all(color: colors.border),
      ),
    );
  }
}

/// What a Notes widget shows, with a preview of it on top.
class WidgetNotesSettings extends StatefulWidget {
  const WidgetNotesSettings({
    super.key,
    required this.choices,
    required this.setup,
    required this.onDone,
  });

  final WidgetChoices choices;
  final WidgetSetup setup;
  final void Function(WidgetShow show, String? tagId) onDone;

  @override
  State<WidgetNotesSettings> createState() => _WidgetNotesSettingsState();
}

class _WidgetNotesSettingsState extends State<WidgetNotesSettings> {
  late WidgetShow _show = WidgetShow.of(widget.setup.show);
  late String? _tagId =
      widget.choices.tags.any((tag) => tag.id == widget.setup.tagId)
      ? widget.setup.tagId
      : widget.choices.tags.firstOrNull?.id;

  void _pick(WidgetShow show) {
    if (show == _show) return;
    Haptics.selection();
    setState(() => _show = show);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.anchor;
    final density = context.density;
    final tags = widget.choices.tags;
    final tagName = tags.where((tag) => tag.id == _tagId).firstOrNull?.name;
    final notes = switch (_show) {
      WidgetShow.all => widget.choices.notes,
      WidgetShow.pinned => widget.choices.notes.where((n) => n.isPinned),
      WidgetShow.tag => widget.choices.notes.where(
        (n) => n.tagIds.contains(_tagId),
      ),
    };

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(title: l10n.widgetSetupNotesTitle),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, density.space24),
            child: _NotesPreview(
              label: switch (_show) {
                WidgetShow.all => l10n.navNotes,
                WidgetShow.pinned => l10n.groupPinned,
                WidgetShow.tag => tagName ?? l10n.navNotes,
              },
              notes: notes.take(_NotesPreview._cardCount).toList(),
              emptyTitle: switch (_show) {
                WidgetShow.all => l10n.widgetEmpty,
                WidgetShow.pinned => l10n.widgetNoPinned,
                WidgetShow.tag => l10n.widgetNoTagged,
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Section(
              label: l10n.widgetShow,
              child: GroupedList(
                semanticLabel: l10n.widgetShow,
                children: [
                  GroupedListTile(
                    label: l10n.widgetShowAll,
                    subtitle: l10n.widgetShowAllHint,
                    icon: LucideIcons.notebookPen,
                    checked: _show == WidgetShow.all,
                    onTap: () => _pick(WidgetShow.all),
                  ),
                  GroupedListTile(
                    label: l10n.widgetShowPinned,
                    subtitle: l10n.widgetShowPinnedHint,
                    icon: LucideIcons.pin,
                    checked: _show == WidgetShow.pinned,
                    onTap: () => _pick(WidgetShow.pinned),
                  ),
                  GroupedListTile(
                    label: l10n.widgetShowTag,
                    subtitle: l10n.widgetShowTagHint,
                    icon: LucideIcons.hash,
                    checked: _show == WidgetShow.tag,
                    onTap: () => _pick(WidgetShow.tag),
                  ),
                  if (_show == WidgetShow.tag)
                    _TagChoices(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: density.space16),
                        child: tags.isEmpty
                            ? Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  start: GroupedListTile.textStart,
                                  end: 16,
                                ),
                                child: Text(
                                  l10n.widgetNoTags,
                                  style: AppTypography.secondary.copyWith(
                                    color: colors.appMuted,
                                  ),
                                ),
                              )
                            : _TagRow(
                                tags: tags,
                                selectedId: _tagId,
                                onPick: (id) {
                                  Haptics.selection();
                                  setState(() => _tagId = id);
                                },
                              ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SheetFooter(
            children: [
              AppButton(
                label: l10n.commonDone,
                onPressed: _show == WidgetShow.tag && _tagId == null
                    ? null
                    : () => widget.onDone(
                        _show,
                        _show == WidgetShow.tag ? _tagId : null,
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The tags in one row that scrolls, with the chosen one scrolled into view.
class _TagRow extends StatefulWidget {
  const _TagRow({
    required this.tags,
    required this.selectedId,
    required this.onPick,
  });

  final List<({String id, String name, String? color})> tags;
  final String? selectedId;
  final ValueChanged<String> onPick;

  @override
  State<_TagRow> createState() => _TagRowState();
}

class _TagRowState extends State<_TagRow> {
  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final selected = _selectedKey.currentContext;
      if (selected != null) {
        Scrollable.ensureVisible(selected, alignment: 0.5);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.only(
        start: GroupedListTile.textStart,
        end: 16,
      ),
      child: Row(
        spacing: AnchorTokens.space8,
        children: [
          for (final tag in widget.tags)
            PillButton(
              key: tag.id == widget.selectedId ? _selectedKey : null,
              label: tag.name,
              icon: LucideIcons.hash,
              iconColor: tagColorsOf(context, tag.color).hash,
              isOn: tag.id == widget.selectedId,
              onPressed: () => widget.onPick(tag.id),
            ),
        ],
      ),
    );
  }
}

/// The tags under Notes with a tag, as part of its row.
class _TagChoices extends GroupedListRow {
  const _TagChoices({required this.child});

  final Widget child;

  @override
  double get dividerStart => GroupedListTile.textStart;

  @override
  bool get isJoinedToRowAbove => true;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: double.infinity, child: child);
}

/// The Notes widget as it will look, drawn small.
class _NotesPreview extends StatelessWidget {
  static const _cardCount = 3;

  const _NotesPreview({
    required this.label,
    required this.notes,
    required this.emptyTitle,
  });

  final String label;
  final List<WidgetChoiceNote> notes;

  /// What the widget says when it has no notes to show.
  final String emptyTitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.anchor;
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        decoration: BoxDecoration(
          color: colors.appPage,
          borderRadius: BorderRadius.circular(AnchorTokens.radiusSheet),
          border: Border.all(color: colors.appDivider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            SizedBox(
              height: AnchorTokens.sizeControlMedium,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.row.copyWith(
                        color: colors.appText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    width: AnchorTokens.sizeControlSmall,
                    height: AnchorTokens.sizeControlSmall,
                    decoration: BoxDecoration(
                      color: colors.appInverse,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.plus,
                      size: AnchorTokens.sizeIconSmall,
                      color: colors.appOnInverse,
                    ),
                  ),
                ],
              ),
            ),
            // Room for three cards whatever is picked.
            Stack(
              alignment: Alignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    for (var at = 0; at < _cardCount; at++)
                      at < notes.length
                          ? _PreviewCard(
                              name: notes[at].name ?? context.l10n.noteUntitled,
                              palette: notes[at].palette,
                            )
                          : const Visibility(
                              visible: false,
                              maintainSize: true,
                              maintainAnimation: true,
                              maintainState: true,
                              child: _PreviewCard(name: '', palette: 'none'),
                            ),
                  ],
                ),
                if (notes.isEmpty)
                  Text(
                    emptyTitle,
                    textAlign: TextAlign.center,
                    style: AppTypography.secondary.copyWith(
                      color: colors.appMuted,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.name, required this.palette});

  final String name;
  final String palette;

  @override
  Widget build(BuildContext context) {
    final colors = context.anchor;
    final note = colors.notes[palette] ?? colors.notes['none']!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: note.bg,
        borderRadius: BorderRadius.circular(AnchorTokens.radiusLg),
        border: Border.all(color: note.border),
      ),
      child: Text(
        // A space keeps an empty card one line tall.
        name.isEmpty ? ' ' : name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.cardBody.copyWith(
          color: colors.appText,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

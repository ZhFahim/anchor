import '../../../app/router/app_routes.dart';

/// Links from the widgets, as `anchorwidget://`:
/// - `open`: the notes list, with no tag picked
/// - `notes?show=tag&tag=<id>`: the notes with that tag
/// - `note/<id>`, and `note/<id>?add=item` to add a checklist item
/// - `note/new`, with `start=checklist|photo|voice` and `tag=<id>`
const widgetUriScheme = 'anchorwidget';

/// How a note opened from a widget starts.
enum NoteStart {
  text,
  checklist,
  photo,
  voice;

  static NoteStart of(String? name) => values.firstWhere(
    (start) => start.name == name,
    orElse: () => NoteStart.text,
  );
}

/// [nonce] keeps each New note tap its own route, so it opens a fresh draft.
String? widgetRouteFor(Uri? uri, {required int nonce}) {
  if (uri == null || uri.scheme != widgetUriScheme) return null;
  final query = uri.queryParameters;
  switch (uri.host) {
    case 'note' when uri.pathSegments.isNotEmpty:
      final target = uri.pathSegments.first;
      if (target == 'new') {
        final start = NoteStart.of(query['start']);
        return Uri(
          path: AppRoutes.widgetNewNote,
          queryParameters: {
            if (start != NoteStart.text) 'start': start.name,
            'tag': ?query['tag'],
            'tap': '$nonce',
          },
        ).toString();
      }
      return query['add'] == 'item'
          ? Uri(
              path: AppRoutes.widgetNote(target),
              queryParameters: {'add': 'item', 'tap': '$nonce'},
            ).toString()
          : AppRoutes.widgetNote(target);
    case 'notes' when query['show'] == 'tag' && query['tag'] != null:
      return Uri(
        path: AppRoutes.widgetNotes,
        queryParameters: {'tag': query['tag']},
      ).toString();
    default:
      return AppRoutes.widgetNotes;
  }
}

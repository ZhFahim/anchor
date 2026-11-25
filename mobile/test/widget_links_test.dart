import 'package:anchor/app/router/app_routes.dart';
import 'package:anchor/features/home_widget/domain/widget_links.dart';
import 'package:flutter_test/flutter_test.dart';

String? _route(String link) => widgetRouteFor(Uri.parse(link), nonce: 7);

void main() {
  test('opens notes, new notes and the list', () {
    expect(_route('anchorwidget://note/abc'), AppRoutes.widgetNote('abc'));
    expect(
      _route('anchorwidget://note/abc?homeWidget'),
      AppRoutes.widgetNote('abc'),
      reason: 'iPhone links carry homeWidget',
    );
    expect(_route('anchorwidget://note/new'), '/widget/note/new?tap=7');
    expect(
      _route('anchorwidget://open'),
      AppRoutes.widgetNotes,
      reason: 'the notes, not the trash or a tag left open',
    );
    expect(_route('anchorwidget://anything'), AppRoutes.widgetNotes);
  });

  test('a new note can start as a checklist, a photo or a recording', () {
    expect(
      _route('anchorwidget://note/new?start=checklist&homeWidget'),
      '/widget/note/new?start=checklist&tap=7',
    );
    expect(
      _route('anchorwidget://note/new?start=photo'),
      '/widget/note/new?start=photo&tap=7',
    );
    expect(
      _route('anchorwidget://note/new?start=voice'),
      '/widget/note/new?start=voice&tap=7',
    );
    expect(
      _route('anchorwidget://note/new?start=nonsense'),
      '/widget/note/new?tap=7',
    );
  });

  test('a new note from a tag widget gets the tag', () {
    expect(
      _route('anchorwidget://note/new?tag=t1&homeWidget'),
      '/widget/note/new?tag=t1&tap=7',
    );
  });

  test('adds a checklist item to a note', () {
    expect(
      _route('anchorwidget://note/abc?add=item'),
      '/widget/note/abc?add=item&tap=7',
    );
  });

  test('opens the notes with a tag', () {
    expect(
      _route('anchorwidget://notes?show=tag&tag=t1'),
      '${AppRoutes.widgetNotes}?tag=t1',
    );
    expect(_route('anchorwidget://notes?show=pinned'), AppRoutes.widgetNotes);
  });

  test('ignores links that are not from a widget', () {
    expect(_route('https://example.com/note/abc'), isNull);
    expect(widgetRouteFor(null, nonce: 1), isNull);
  });

  test('reads how a note starts', () {
    expect(NoteStart.of('voice'), NoteStart.voice);
    expect(NoteStart.of(null), NoteStart.text);
  });
}

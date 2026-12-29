import 'dart:async';
import 'dart:convert';

import 'package:anchor/app/router/app_routes.dart';
import 'package:anchor/core/network/connectivity_provider.dart';
import 'package:anchor/core/network/server_config_provider.dart';
import 'package:anchor/core/session/active_user_id_provider.dart';
import 'package:anchor/core/storage/preferences_repository.dart';
import 'package:anchor/core/theme/legacy_material_bridge.dart';
import 'package:anchor/core/widgets/app_snackbar.dart';
import 'package:anchor/core/widgets/grouped_list.dart';
import 'package:anchor/features/notes/data/repository/note_attachments_repository.dart';
import 'package:anchor/features/notes/data/repository/notes_repository.dart';
import 'package:anchor/features/notes/domain/note.dart';
import 'package:anchor/features/notes/domain/note_attachment.dart';
import 'package:anchor/features/notes/presentation/editor/document_lines.dart';
import 'package:anchor/features/notes/presentation/editor/editor_format.dart';
import 'package:anchor/features/notes/presentation/editor/editor_tool_button.dart';
import 'package:anchor/features/notes/presentation/editor/editor_toolbar.dart';
import 'package:anchor/features/notes/presentation/editor/line_kind.dart';
import 'package:anchor/features/notes/presentation/editor/link_bubble.dart';
import 'package:anchor/features/notes/presentation/editor/link_edit_sheet.dart';
import 'package:anchor/features/notes/presentation/editor/rich_text_editor.dart';
import 'package:anchor/features/notes/presentation/editor/slash_hint.dart';
import 'package:anchor/features/notes/presentation/editor/slash_menu.dart';
import 'package:anchor/features/notes/presentation/note_edit_screen.dart';
import 'package:anchor/features/notes/presentation/widgets/audio_card.dart';
import 'package:anchor/features/notes/presentation/widgets/note_chips.dart';
import 'package:anchor/features/notes/presentation/widgets/read_only_bottom_bar.dart';
import 'package:anchor/features/reminders/data/notification_gateway.dart';
import 'package:anchor/features/reminders/domain/reminder_schedule.dart';
import 'package:anchor/features/tags/data/repository/tags_repository.dart';
import 'package:anchor/features/tags/domain/tag.dart';
import 'package:anchor/features/tags/presentation/tags_controller.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'reminder_permissions_test.dart' show FakeGateway;

class MockNotesRepository extends Mock implements NotesRepository {}

class MockTagsRepository extends Mock implements TagsRepository {}

class MockAttachmentsRepository extends Mock
    implements NoteAttachmentsRepository {}

class MockPreferencesRepository extends Mock implements PreferencesRepository {}

class _TagFilter extends SelectedTagFilter {
  _TagFilter(this.tagId);

  final String? tagId;

  @override
  String? build() => tagId;
}

class FakeActiveUserId extends ActiveUserId {
  @override
  String? build() => 'user-1';
}

/// The 2s auto-save timer is driven with tester.pump.
void main() {
  late MockNotesRepository notesRepo;
  late MockTagsRepository tagsRepo;
  late MockAttachmentsRepository attachmentsRepo;
  late MockPreferencesRepository prefsRepo;
  late FakeGateway gateway;

  setUpAll(() {
    registerFallbackValue(const Note(id: 'fallback', title: ''));
  });

  setUp(() {
    notesRepo = MockNotesRepository();
    tagsRepo = MockTagsRepository();
    attachmentsRepo = MockAttachmentsRepository();
    prefsRepo = MockPreferencesRepository();

    when(() => notesRepo.createNote(any())).thenAnswer((_) async {});
    when(() => notesRepo.updateNote(any())).thenAnswer((_) async {});
    when(
      () => notesRepo.watchNote(any()),
    ).thenAnswer((_) => const Stream<Note?>.empty());
    when(
      () => tagsRepo.watchTags(),
    ).thenAnswer((_) => Stream.value(const <Tag>[]));
    when(
      () => attachmentsRepo.watchAttachments(any()),
    ).thenAnswer((_) => Stream.value(const []));
    when(() => prefsRepo.getSortChecklistItems()).thenAnswer((_) async => true);
    when(() => prefsRepo.getExactAlarmsOffered()).thenAnswer((_) async => true);
    when(
      () => prefsRepo.getNotificationsAsked(),
    ).thenAnswer((_) async => false);
    when(() => prefsRepo.setNotificationsAsked(any())).thenAnswer((_) async {});
    gateway = FakeGateway();
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    Note? note,
    bool isOnlyPage = false,
    bool opensFromList = false,
    String? tagFilter,
    String? noteId,
    bool addsChecklistItem = false,
    String? tagId,
    GoRouter? router,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notesRepositoryProvider.overrideWithValue(notesRepo),
          tagsRepositoryProvider.overrideWithValue(tagsRepo),
          noteAttachmentsRepositoryProvider.overrideWithValue(attachmentsRepo),
          preferencesRepositoryProvider.overrideWithValue(prefsRepo),
          serverUrlProvider.overrideWith((ref) => null),
          connectivityStreamProvider.overrideWith(
            (ref) => const Stream<List<ConnectivityResult>>.empty(),
          ),
          activeUserIdProvider.overrideWith(FakeActiveUserId.new),
          notificationGatewayProvider.overrideWithValue(gateway),
          selectedTagFilterProvider.overrideWith(() => _TagFilter(tagFilter)),
        ],
        child: MaterialApp.router(
          builder: (context, child) => LegacyMaterialBridge(child: child!),
          localizationsDelegates: const [
            ...GlobalMaterialLocalizations.delegates,
            FlutterQuillLocalizations.delegate,
          ],
          routerConfig:
              router ??
              GoRouter(
                initialLocation: isOnlyPage
                    ? '/only'
                    : opensFromList
                    ? '/'
                    : '/note',
                routes: [
                  GoRoute(
                    path: '/only',
                    builder: (_, _) =>
                        NoteEditScreen(note: note, noteId: note?.id),
                  ),
                  GoRoute(
                    path: '/',
                    builder: (_, _) => const Scaffold(body: Text('Notes')),
                    routes: [
                      GoRoute(
                        path: 'note',
                        builder: (_, _) => NoteEditScreen(
                          note: note,
                          noteId: noteId ?? note?.id,
                          addsChecklistItem: addsChecklistItem,
                          tagId: tagId,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
        ),
      ),
    );
    await tester.pump();
  }

  final titleField = find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.hintText == 'Title',
  );

  QuillController editorController(WidgetTester tester) =>
      tester.state<RichTextEditorState>(find.byType(RichTextEditor)).controller;

  testWidgets('a screen reader finds no unnamed button', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpScreen(
      tester,
      note: const Note(
        id: 'n1',
        title: 'Errands',
        content:
            '{"ops":[{"insert":"Milk"},'
            '{"insert":"\\n","attributes":{"list":"unchecked"}}]}',
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  Finder barButton(Pattern label) => find.bySemanticsLabel(label);

  Future<void> leaveNote(WidgetTester tester) async {
    await tester.tap(barButton('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Notes'), findsOneWidget);
  }

  Future<void> remindTomorrow(WidgetTester tester) async {
    await tester.tap(barButton('Add a reminder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tomorrow').first);
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  Future<void> pickFromMore(WidgetTester tester, String action) async {
    await tester.tap(barButton('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  Future<void> drainSnackbar(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 11));

  testWidgets('the title\'s caret waits for the note to open, then blinks '
      'a whole first blink', (tester) async {
    await pumpScreen(tester, opensFromList: true);
    GoRouter.of(tester.element(find.text('Notes'))).push('/note');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    tester.widget<TextField>(titleField).focusNode!.requestFocus();
    await tester.pump();

    EditableTextState caret() =>
        tester.state<EditableTextState>(find.byType(EditableText).first);
    expect(caret().widget.showCursor, isFalse);

    final route = ModalRoute.of(tester.element(titleField))!;
    while (route.animation!.status != AnimationStatus.completed) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump();
    expect(caret().widget.showCursor, isTrue);
    expect(caret().renderEditable.cursorColor!.a, 1);

    await tester.pump(const Duration(milliseconds: 450));
    expect(caret().renderEditable.cursorColor!.a, 1);
    await tester.pump(const Duration(milliseconds: 100));
    expect(caret().renderEditable.cursorColor!.a, 0);
  });

  testWidgets('a new note\'s title takes focus as soon as the note is drawn, '
      'so the keyboard comes up while it opens', (tester) async {
    await pumpScreen(tester, opensFromList: true);
    GoRouter.of(tester.element(find.text('Notes'))).push('/note');
    await tester.pump();
    await tester.pump();

    final route = ModalRoute.of(tester.element(titleField))!;
    expect(route.animation!.status, AnimationStatus.forward);
    expect(tester.widget<TextField>(titleField).focusNode!.hasFocus, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('on iPhone, Back on a note that is the only page opens the '
      'notes list', (tester) async {
    await pumpScreen(
      tester,
      note: const Note(id: 'n1', title: 'From the widget'),
      isOnlyPage: true,
    );
    await tester.pumpAndSettle();

    await tester.tap(barButton('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Notes'), findsOneWidget);
    expect(find.byType(NoteEditScreen), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('Back on a note that is the only page leaves the app', (
    tester,
  ) async {
    final calls = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await pumpScreen(
      tester,
      note: const Note(id: 'n1', title: 'From the widget'),
      isOnlyPage: true,
    );
    await tester.pumpAndSettle();

    await tester.tap(barButton('Back'));
    await tester.pumpAndSettle();

    expect(calls, contains('SystemNavigator.pop'));
  });

  testWidgets('typing in a new note autosaves it after the idle window', (
    tester,
  ) async {
    await pumpScreen(tester);

    editorController(tester).replaceText(0, 0, 'hello', null);
    await tester.pump();
    verifyNever(() => notesRepo.createNote(any()));

    await tester.pump(const Duration(seconds: 3));

    final captured = verify(() => notesRepo.createNote(captureAny())).captured;
    expect(captured, hasLength(1));
    final note = captured.single as Note;
    expect(note.content, contains('hello'));
    expect(note.title, isEmpty);
  });

  testWidgets('an untouched new note is never saved', (tester) async {
    await pumpScreen(tester);

    await tester.pump(const Duration(seconds: 3));

    verifyNever(() => notesRepo.createNote(any()));
    verifyNever(() => notesRepo.updateNote(any()));
  });

  testWidgets('a new note saved and then emptied is deleted on going back', (
    tester,
  ) async {
    when(() => notesRepo.deleteForever(any())).thenAnswer((_) async {});
    await pumpScreen(tester);
    final controller = editorController(tester);
    controller.replaceText(0, 0, 'hello', null);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    final created =
        verify(() => notesRepo.createNote(captureAny())).captured.single
            as Note;

    controller.replaceText(0, 5, '', null);
    await tester.pump();
    await tester.tap(barButton('Back'));
    await tester.pumpAndSettle();

    verify(() => notesRepo.deleteForever([created.id])).called(1);
    verifyNever(() => notesRepo.updateNote(any()));
    expect(find.text('Notes'), findsOneWidget);
  });

  group('a new note opened in a tag', () {
    setUp(() {
      when(
        () => tagsRepo.watchTags(),
      ).thenAnswer((_) => Stream.value(const [Tag(id: 't1', name: 'ideas')]));
    });

    testWidgets('shows the tag and its edited line at once, and nothing '
        'moves when it is first saved', (tester) async {
      await pumpScreen(tester, tagFilter: 't1');
      await tester.pump();
      expect(find.text('ideas'), findsOneWidget);
      expect(find.text('Edited today'), findsOneWidget);
      final bodyTop = tester.getTopLeft(find.byType(RichTextEditor)).dy;

      editorController(tester).replaceText(0, 0, 'hello', null);
      await tester.pump(const Duration(seconds: 3));

      final created =
          verify(() => notesRepo.createNote(captureAny())).captured.single
              as Note;
      expect(created.tagIds, ['t1']);
      expect(find.text('ideas'), findsOneWidget);
      expect(find.text('Edited today'), findsOneWidget);
      expect(tester.getTopLeft(find.byType(RichTextEditor)).dy, bodyTop);
    });

    testWidgets('a new note from a tag widget starts with that tag', (
      tester,
    ) async {
      await pumpScreen(tester, tagId: 't1');
      await tester.pump();
      expect(find.text('ideas'), findsOneWidget);

      editorController(tester).replaceText(0, 0, 'hello', null);
      await tester.pump(const Duration(seconds: 3));

      final created =
          verify(() => notesRepo.createNote(captureAny())).captured.single
              as Note;
      expect(created.tagIds, ['t1']);
    });

    testWidgets('lets the tag come off before it is saved', (tester) async {
      await pumpScreen(tester, tagFilter: 't1');
      await tester.pump();

      await tester.tap(find.bySemanticsLabel('Remove ideas'));
      await tester.pump();
      expect(find.text('ideas'), findsNothing);

      editorController(tester).replaceText(0, 0, 'hello', null);
      await tester.pump(const Duration(seconds: 3));
      final created =
          verify(() => notesRepo.createNote(captureAny())).captured.single
              as Note;
      expect(created.tagIds, isEmpty);
    });
  });

  testWidgets('typing a title autosaves a new note with that title', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.enterText(titleField, 'My title');
    await tester.pump(const Duration(seconds: 3));

    final captured = verify(() => notesRepo.createNote(captureAny())).captured;
    expect(captured, hasLength(1));
    expect((captured.single as Note).title, 'My title');
  });

  testWidgets('cursor movement alone never saves an existing note', (
    tester,
  ) async {
    const note = Note(
      id: 'n1',
      title: 'T',
      content: '{"ops":[{"insert":"hi\\n"}]}',
    );
    await pumpScreen(tester, note: note);

    editorController(tester).updateSelection(
      const TextSelection.collapsed(offset: 1),
      ChangeSource.local,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    verifyNever(() => notesRepo.updateNote(any()));
    verifyNever(() => notesRepo.createNote(any()));
  });

  testWidgets('leaving an untouched note with a spaced title saves nothing', (
    tester,
  ) async {
    const note = Note(
      id: 'n1',
      title: 'Renovierung ',
      content: '{"ops":[{"insert":"hi\\n"}]}',
    );
    await pumpScreen(tester, note: note);

    await leaveNote(tester);

    verifyNever(() => notesRepo.updateNote(any()));
  });

  testWidgets('a read-only note with no title shows Untitled, not a field', (
    tester,
  ) async {
    const note = Note(
      id: 'n1',
      title: '',
      content: '{"ops":[{"insert":"hi\\n"}]}',
      state: NoteState.trashed,
    );
    await pumpScreen(tester, note: note);

    expect(titleField, findsNothing);
    expect(find.text('Untitled'), findsOneWidget);
  });

  testWidgets('a trashed note shows the trash bar and no writing tools', (
    tester,
  ) async {
    const note = Note(
      id: 'n1',
      title: 'Old',
      content: '{"ops":[{"insert":"hi\\n"}]}',
      state: NoteState.trashed,
    );
    await pumpScreen(tester, note: note);

    expect(
      find.textContaining('In trash.', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Restore'), findsOneWidget);
    expect(find.text('Delete permanently'), findsOneWidget);
    expect(barButton('Version history'), findsOneWidget);
    expect(barButton('More'), findsNothing);
    expect(barButton('Background'), findsNothing);
    expect(barButton('Formatting'), findsNothing);
  });

  testWidgets('a note deleted for good shows no bar while it closes', (
    tester,
  ) async {
    const note = Note(
      id: 'n1',
      title: 'Old',
      content: '{"ops":[{"insert":"hi\\n"}]}',
      state: NoteState.deleted,
    );
    await pumpScreen(tester, note: note);

    expect(find.textContaining('View only.', findRichText: true), findsNothing);
    expect(find.text('Delete permanently'), findsNothing);
  });

  testWidgets('keeps a title exactly as typed', (tester) async {
    const note = Note(
      id: 'n1',
      title: 'T',
      content: '{"ops":[{"insert":"hi\\n"}]}',
    );
    await pumpScreen(tester, note: note);

    await tester.enterText(titleField, ' Shopping list ');
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    final saved =
        verify(() => notesRepo.updateNote(captureAny())).captured.last as Note;
    expect(saved.title, ' Shopping list ');
  });

  testWidgets('a title edit keeps the stored text exactly as it was', (
    tester,
  ) async {
    // Formatted differently from what the editor writes.
    const content = '{"ops": [{"insert": "milk"}, {"insert": ", eggs\\n"}]}';
    const note = Note(id: 'n1', title: 'Shopping', content: content);
    await pumpScreen(tester, note: note);

    await tester.enterText(titleField, 'Weekly shop');
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    final saved =
        verify(() => notesRepo.updateNote(captureAny())).captured.last as Note;
    expect(saved.title, 'Weekly shop');
    expect(saved.content, content);
  });

  testWidgets('saves a title of only spaces as no title', (tester) async {
    const note = Note(
      id: 'n1',
      title: 'T',
      content: '{"ops":[{"insert":"hi\\n"}]}',
    );
    await pumpScreen(tester, note: note);

    await tester.enterText(titleField, '   ');
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    final saved =
        verify(() => notesRepo.updateNote(captureAny())).captured.last as Note;
    expect(saved.title, isEmpty);
  });

  testWidgets('leaving an untouched imported note with a link saves nothing', (
    tester,
  ) async {
    const note = Note(
      id: 'n1',
      title: 'Birdhouse',
      content:
          '{"ops":[{"insert":"Build a birdhouse\\n"},{"insert":"\\n"},'
          '{"insert":"https://example.com","attributes":{"link":"https://example.com"}},'
          '{"insert":"\\n"}]}',
    );
    await pumpScreen(tester, note: note);

    await leaveNote(tester);

    verifyNever(() => notesRepo.updateNote(any()));
  });

  testWidgets('leaving an untouched note with no body saves nothing', (
    tester,
  ) async {
    const note = Note(id: 'n1', title: 'Just a title');
    await pumpScreen(tester, note: note);

    await leaveNote(tester);

    verifyNever(() => notesRepo.updateNote(any()));
  });

  testWidgets('restoring a trashed note makes it editable again', (
    tester,
  ) async {
    const trashed = Note(
      id: 'n1',
      title: 'T',
      content: '{"ops":[{"insert":"old content\\n"}]}',
      state: NoteState.trashed,
    );
    const restored = Note(
      id: 'n1',
      title: 'T',
      content: '{"ops":[{"insert":"fresh content\\n"}]}',
    );
    final stored = StreamController<Note?>();
    when(() => notesRepo.watchNote('n1')).thenAnswer((_) => stored.stream);
    when(() => notesRepo.restore(['n1'])).thenAnswer((_) async {
      stored.add(restored);
    });

    await pumpScreen(tester, note: trashed);
    expect(find.text('old content', findRichText: true), findsOneWidget);
    expect(titleField, findsNothing);

    await tester.tap(find.text('Restore'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    verify(() => notesRepo.restore(['n1'])).called(1);
    expect(find.text('fresh content', findRichText: true), findsOneWidget);
    expect(find.text('old content', findRichText: true), findsNothing);
    expect(titleField, findsOneWidget);
    expect(find.text('Note restored'), findsOneWidget);
    verifyNever(() => notesRepo.updateNote(any()));

    await drainSnackbar(tester);
    await stored.close();
  });

  testWidgets('a note changed elsewhere replaces what is on screen', (
    tester,
  ) async {
    const note = Note(
      id: 'n1',
      title: 'Mine',
      content: '{"ops":[{"insert":"mine\\n"}]}',
    );
    final stored = StreamController<Note?>();
    when(() => notesRepo.watchNote('n1')).thenAnswer((_) => stored.stream);

    await pumpScreen(tester, note: note);
    expect(find.text('mine', findRichText: true), findsOneWidget);

    stored.add(
      const Note(
        id: 'n1',
        title: 'Theirs',
        content: '{"ops":[{"insert":"theirs\\n"}]}',
      ),
    );
    // The change lands, then the editor takes the new text after the frame
    // that brings it.
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(find.text('theirs', findRichText: true), findsOneWidget);
    expect(find.text('mine', findRichText: true), findsNothing);
    verifyNever(() => notesRepo.updateNote(any()));

    await stored.close();
  });

  testWidgets('an unsaved edit outlives a note changed elsewhere', (
    tester,
  ) async {
    const note = Note(
      id: 'n1',
      title: 'T',
      content: '{"ops":[{"insert":"hi\\n"}]}',
    );
    final stored = StreamController<Note?>();
    when(() => notesRepo.watchNote('n1')).thenAnswer((_) => stored.stream);

    await pumpScreen(tester, note: note);
    editorController(tester).replaceText(0, 0, 'x', null);
    await tester.pump();

    stored.add(
      const Note(
        id: 'n1',
        title: 'T',
        content: '{"ops":[{"insert":"theirs\\n"}]}',
      ),
    );
    await tester.pump();

    expect(find.text('xhi', findRichText: true), findsOneWidget);
    expect(find.text('theirs', findRichText: true), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    final saved =
        verify(() => notesRepo.updateNote(captureAny())).captured.single
            as Note;
    expect(saved.content, contains('xhi'));

    await stored.close();
  });

  testWidgets('clearing an existing note saves it empty', (tester) async {
    const note = Note(
      id: 'n1',
      title: 'T',
      content: '{"ops":[{"insert":"hi\\n"}]}',
    );
    await pumpScreen(tester, note: note);

    await tester.enterText(titleField, '');
    final controller = editorController(tester);
    controller.replaceText(0, controller.document.length - 1, '', null);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    final captured = verify(() => notesRepo.updateNote(captureAny())).captured;
    final saved = captured.last as Note;
    expect(saved.id, 'n1');
    expect(saved.title, isEmpty);
    expect(saved.content, isNot(contains('hi')));
  });

  testWidgets('a widget\'s new item waits however long the note takes to '
      'load', (tester) async {
    const note = Note(
      id: 'n1',
      title: 'Groceries',
      content:
          '{"ops":[{"insert":"Milk"},{"insert":"\\n","attributes":'
          '{"list":"unchecked"}}]}',
    );
    final loaded = Completer<Note?>();
    when(() => notesRepo.getNote('n1')).thenAnswer((_) => loaded.future);
    await pumpScreen(tester, noteId: 'n1', addsChecklistItem: true);
    for (var frame = 0; frame < 150; frame++) {
      await tester.pump(const Duration(milliseconds: 8));
    }

    loaded.complete(note);
    await tester.pump();
    await tester.pump();

    final document = editorController(tester).document;
    expect(document.toPlainText(), 'Milk\n\n');
    expect(parseDocumentLines(document).last.listType, 'unchecked');
  });

  testWidgets('a widget\'s new item left empty changes nothing', (
    tester,
  ) async {
    const note = Note(
      id: 'n1',
      title: 'Groceries',
      content:
          '{"ops":[{"insert":"Milk"},{"insert":"\\n","attributes":'
          '{"list":"unchecked"}}]}',
    );
    when(() => notesRepo.getNote('n1')).thenAnswer((_) async => note);
    await pumpScreen(tester, noteId: 'n1', addsChecklistItem: true);
    for (var frame = 0; frame < 4; frame++) {
      await tester.pump();
    }
    expect(editorController(tester).document.toPlainText(), 'Milk\n\n');

    await tester.pump(const Duration(seconds: 3));
    await leaveNote(tester);

    verifyNever(() => notesRepo.updateNote(any()));
  });

  testWidgets('a widget\'s new item keeps a tick that came in meanwhile', (
    tester,
  ) async {
    String groceries(String milk) =>
        '{"ops":[{"insert":"Milk"},{"insert":"\\n","attributes":'
        '{"list":"$milk"}},{"insert":"Eggs"},{"insert":"\\n",'
        '"attributes":{"list":"unchecked"}}]}';
    var reads = 0;
    when(() => notesRepo.getNote('n1')).thenAnswer(
      (_) async => Note(
        id: 'n1',
        title: 'Groceries',
        content: groceries(reads++ == 0 ? 'unchecked' : 'checked'),
      ),
    );
    await pumpScreen(tester, noteId: 'n1', addsChecklistItem: true);
    await tester.pump();
    await tester.pump();
    await tester.pump();

    final document = editorController(tester).document;
    expect(document.toPlainText(), 'Milk\nEggs\n\n');
    expect(parseDocumentLines(document).map((line) => line.listType), [
      'checked',
      'unchecked',
      'unchecked',
    ]);
  });

  testWidgets('editing an existing note autosaves an update', (tester) async {
    const note = Note(
      id: 'n1',
      title: 'T',
      content: '{"ops":[{"insert":"hi\\n"}]}',
    );
    await pumpScreen(tester, note: note);

    editorController(tester).replaceText(0, 0, 'x', null);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    final captured = verify(() => notesRepo.updateNote(captureAny())).captured;
    expect(captured, hasLength(1));
    final saved = captured.single as Note;
    expect(saved.id, 'n1');
    expect(saved.content, contains('xhi'));
  });

  testWidgets('leaving with an unsaved edit saves it at once', (tester) async {
    const note = Note(
      id: 'n1',
      title: 'T',
      content: '{"ops":[{"insert":"hi\\n"}]}',
    );
    await pumpScreen(tester, note: note);

    editorController(tester).replaceText(0, 0, 'x', null);
    await tester.pump();
    await leaveNote(tester);

    final saved =
        verify(() => notesRepo.updateNote(captureAny())).captured.single
            as Note;
    expect(saved.content, contains('xhi'));
  });

  testWidgets('setting a reminder shows it on the note straight away', (
    tester,
  ) async {
    const note = Note(id: 'n1', title: 'Groceries');
    final stored = StreamController<Note?>();
    when(() => notesRepo.watchNote('n1')).thenAnswer((_) => stored.stream);
    when(() => notesRepo.setReminder(any(), any())).thenAnswer((
      invocation,
    ) async {
      stored.add(
        note.copyWith(
          reminder: invocation.positionalArguments[1] as NoteReminder?,
        ),
      );
    });

    await pumpScreen(tester, note: note);
    await tester.pumpAndSettle();
    expect(find.byType(ReminderChip), findsNothing);

    await remindTomorrow(tester);

    verify(() => notesRepo.setReminder('n1', any())).called(1);
    expect(find.byType(ReminderChip), findsOneWidget);
    expect(barButton('Add a reminder'), findsNothing);
    // The bar button and the chip under the title both name it.
    expect(barButton(RegExp(r'^Reminder: ')), findsNWidgets(2));
    expect(gateway.requests, 1);

    await stored.close();
  });

  testWidgets('moving a reminder asks for nothing', (tester) async {
    final note = Note(
      id: 'n1',
      title: 'Groceries',
      reminder: NoteReminder(
        remindAt: toWallClock(DateTime.now().add(const Duration(days: 3))),
      ),
    );
    when(() => notesRepo.watchNote('n1')).thenAnswer((_) => Stream.value(note));
    when(() => notesRepo.setReminder(any(), any())).thenAnswer((_) async {});

    await pumpScreen(tester, note: note);
    await tester.pumpAndSettle();

    await tester.tap(barButton(RegExp(r'^Reminder: ')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tomorrow').first);
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    verify(() => notesRepo.setReminder('n1', any())).called(1);
    expect(gateway.requests, 0);
    expect(find.textContaining('system settings'), findsNothing);
  });

  testWidgets('pinning saves only the pin', (tester) async {
    when(() => notesRepo.setPinned(any(), any())).thenAnswer((_) async => 1);

    await pumpScreen(
      tester,
      note: const Note(id: 'n1', title: 'Groceries'),
    );
    await tester.pumpAndSettle();

    await pickFromMore(tester, 'Pin');
    await tester.pump(const Duration(seconds: 3));

    verify(() => notesRepo.setPinned(['n1'], true)).called(1);
    verifyNever(() => notesRepo.updateNote(any()));
    await drainSnackbar(tester);
  });

  group('checked items', () {
    String checklist(List<(String, String)> items) => jsonEncode({
      'ops': [
        for (final (text, list) in items) ...[
          {'insert': text},
          {
            'insert': '\n',
            'attributes': {'list': list},
          },
        ],
      ],
    });

    final groceries = Note(
      id: 'n1',
      title: 'Groceries',
      content: checklist([
        ('Eggs', 'unchecked'),
        ('Milk', 'checked'),
        ('Bread', 'checked'),
      ]),
    );

    List<(String, String?)> itemsOf(WidgetTester tester) {
      final document = editorController(tester).document;
      final text = document.toPlainText();
      return [
        for (final line in parseDocumentLines(document))
          (
            text.substring(
              line.startOffset,
              line.startOffset + line.length - 1,
            ),
            line.listType,
          ),
      ];
    }

    Future<void> open(WidgetTester tester, Note note) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await pumpScreen(tester, note: note);
      await tester.pumpAndSettle();
    }

    Future<void> choose(WidgetTester tester, String action) async {
      await tester.tap(barButton('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Delta deltaOf(String? content) =>
        Document.fromJson(jsonDecode(content!)['ops'] as List).toDelta();

    testWidgets('More offers Uncheck all and Delete checked items', (
      tester,
    ) async {
      await open(tester, groceries);

      await tester.tap(barButton('More'));
      await tester.pumpAndSettle();

      expect(find.text('Uncheck all'), findsOneWidget);
      expect(find.text('Delete checked items'), findsOneWidget);
    });

    testWidgets('More dims them when nothing is checked, and they do nothing', (
      tester,
    ) async {
      await open(
        tester,
        Note(
          id: 'n1',
          title: 'Groceries',
          content: checklist([('Eggs', 'unchecked')]),
        ),
      );
      final before = editorController(tester).document.toDelta();

      await tester.tap(barButton('More'));
      await tester.pumpAndSettle();
      GroupedListTile row(String label) => tester.widget<GroupedListTile>(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(GroupedListTile),
        ),
      );

      expect(row('Uncheck all').enabled, isFalse);
      expect(row('Delete checked items').enabled, isFalse);
      await tester.tap(find.text('Delete checked items'));
      await tester.pumpAndSettle();
      expect(find.text('Archive'), findsOneWidget);
      expect(editorController(tester).document.toDelta(), before);
    });

    testWidgets('More leaves them out of a note with no checklist', (
      tester,
    ) async {
      await open(
        tester,
        const Note(
          id: 'n1',
          title: 'Codes',
          content: '{"ops":[{"insert":"Door 4471\\n"}]}',
        ),
      );

      await tester.tap(barButton('More'));
      await tester.pumpAndSettle();

      expect(find.text('Uncheck all'), findsNothing);
      expect(find.text('Delete checked items'), findsNothing);
    });

    testWidgets('More leaves them out of a note shared for viewing', (
      tester,
    ) async {
      await open(tester, groceries.copyWith(permission: NotePermission.viewer));

      await tester.tap(barButton('More'));
      await tester.pumpAndSettle();

      expect(find.text('Uncheck all'), findsNothing);
      expect(find.text('Delete checked items'), findsNothing);
    });

    testWidgets('Uncheck all unchecks every item, and Undo checks them again', (
      tester,
    ) async {
      await open(tester, groceries);
      final before = editorController(tester).document.toDelta();

      await choose(tester, 'Uncheck all');

      expect(itemsOf(tester), [
        ('Eggs', 'unchecked'),
        ('Milk', 'unchecked'),
        ('Bread', 'unchecked'),
      ]);
      expect(find.text('2 items unchecked'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(editorController(tester).document.toDelta(), before);
      await drainSnackbar(tester);
    });

    testWidgets('Delete checked items deletes them at once, and Undo puts '
        'them back as one step of the text\'s history', (tester) async {
      await open(tester, groceries);
      final controller = editorController(tester);
      final before = controller.document.toDelta();

      await choose(tester, 'Delete checked items');

      expect(itemsOf(tester), [('Eggs', 'unchecked')]);
      expect(find.textContaining('Milk', findRichText: true), findsNothing);
      expect(find.text('2 checked items deleted'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(controller.document.toDelta(), before);
      expect(controller.hasRedo, isTrue);
      controller.redo();
      expect(itemsOf(tester), [('Eggs', 'unchecked')]);
      controller.undo();
      expect(controller.document.toDelta(), before);
      await drainSnackbar(tester);
    });

    testWidgets('Undo keeps what was typed after Delete checked items', (
      tester,
    ) async {
      await open(tester, groceries);

      await choose(tester, 'Delete checked items');
      editorController(tester).replaceText(0, 0, 'Brown ', null);
      await tester.pump();
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(itemsOf(tester), [
        ('Brown Eggs', 'unchecked'),
        ('Milk', 'checked'),
        ('Bread', 'checked'),
      ]);
      await drainSnackbar(tester);
    });

    testWidgets('Undo keeps words typed at the end of the last item on that '
        'item', (tester) async {
      await open(tester, groceries);

      await choose(tester, 'Delete checked items');
      editorController(tester).replaceText(4, 0, ' today', null);
      await tester.pump();
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(itemsOf(tester), [
        ('Eggs today', 'unchecked'),
        ('Milk', 'checked'),
        ('Bread', 'checked'),
      ]);
      await drainSnackbar(tester);
    });

    testWidgets('Undo keeps words typed at the start of the line after a '
        'deleted item on that line', (tester) async {
      await open(
        tester,
        Note(
          id: 'n1',
          title: 'Groceries',
          content: checklist([
            ('Eggs', 'unchecked'),
            ('Milk', 'checked'),
            ('Bread', 'unchecked'),
          ]),
        ),
      );

      await choose(tester, 'Delete checked items');
      editorController(tester).replaceText(5, 0, 'Rye ', null);
      await tester.pump();
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(itemsOf(tester), [
        ('Eggs', 'unchecked'),
        ('Milk', 'checked'),
        ('Rye Bread', 'unchecked'),
      ]);
      await drainSnackbar(tester);
    });

    testWidgets('when every item was checked, Undo keeps what was typed in '
        'the empty item left as an item of its own, above them', (
      tester,
    ) async {
      final allChecked = Note(
        id: 'n1',
        title: 'Groceries',
        content: checklist([('Milk', 'checked'), ('Bread', 'checked')]),
      );
      await open(tester, allChecked);
      final before = editorController(tester).document.toDelta();

      await choose(tester, 'Delete checked items');
      expect(itemsOf(tester), [('', 'unchecked')]);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(editorController(tester).document.toDelta(), before);
      await drainSnackbar(tester);

      await choose(tester, 'Delete checked items');
      editorController(tester).replaceText(0, 0, 'Eggs', null);
      await tester.pump();
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(itemsOf(tester), [
        ('Eggs', 'unchecked'),
        ('Milk', 'checked'),
        ('Bread', 'checked'),
      ]);
      await drainSnackbar(tester);
    });

    testWidgets('Undo after leaving the note puts the items back in it', (
      tester,
    ) async {
      Note? saved;
      when(() => notesRepo.updateNote(any())).thenAnswer((invocation) async {
        saved = invocation.positionalArguments.first as Note;
      });
      when(() => notesRepo.getNote('n1')).thenAnswer((_) async => saved);
      await open(tester, groceries);

      await choose(tester, 'Delete checked items');
      await tester.tap(barButton('Back'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Notes'), findsOneWidget);
      expect(find.byType(RichTextEditor), findsNothing);
      expect(deltaOf(saved?.content), isNot(deltaOf(groceries.content)));

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(deltaOf(saved?.content), deltaOf(groceries.content));
      await drainSnackbar(tester);
    });
  });

  group('a tap in the margin beside the words', () {
    const trip = Note(
      id: 'n1',
      title: 'Lisbon trip',
      content: '{"ops":[{"insert":"Tram 28\\nCastle at 10\\n"}]}',
    );

    Offset besideLine(WidgetTester tester, int offset, {required bool left}) {
      final editor = tester.allRenderObjects.whereType<RenderEditor>().first;
      final caret = editor.getLocalRectForCaret(TextPosition(offset: offset));
      final y = editor.localToGlobal(caret.center).dy;
      final width = tester.getSize(find.byType(NoteEditScreen)).width;
      return Offset(left ? 4 : width - 4, y);
    }

    testWidgets('puts the caret at the start or the end of that line', (
      tester,
    ) async {
      await pumpScreen(tester, note: trip);
      await tester.pumpAndSettle();
      final controller = editorController(tester);

      await tester.tapAt(besideLine(tester, 8, left: true));
      await tester.pump();
      expect(controller.selection, const TextSelection.collapsed(offset: 8));
      expect(
        tester.state<RichTextEditorState>(find.byType(RichTextEditor)).hasFocus,
        isTrue,
      );

      await tester.tapAt(besideLine(tester, 0, left: false));
      await tester.pump();
      expect(controller.selection.isCollapsed, isTrue);
      expect(controller.selection.baseOffset, 7);
    });

    testWidgets('just under a short note puts the caret at its end', (
      tester,
    ) async {
      await pumpScreen(tester, note: trip);
      await tester.pumpAndSettle();
      final controller = editorController(tester);
      final editor = tester.allRenderObjects.whereType<RenderEditor>().first;
      final underText = editor.localToGlobal(
        Offset(editor.size.width / 2, editor.size.height + 24),
      );

      await tester.tapAt(underText);
      await tester.pump();

      expect(controller.selection, const TextSelection.collapsed(offset: 20));
      expect(
        tester.state<RichTextEditorState>(find.byType(RichTextEditor)).hasFocus,
        isTrue,
      );
    });

    testWidgets('beside the title puts the caret in the title', (tester) async {
      await pumpScreen(tester, note: trip);
      await tester.pumpAndSettle();

      await tester.tapAt(Offset(4, tester.getCenter(titleField).dy));
      await tester.pump();

      final title = tester.widget<TextField>(titleField);
      expect(title.focusNode!.hasFocus, isTrue);
      expect(
        title.controller!.selection,
        const TextSelection.collapsed(offset: 0),
      );
    });

    testWidgets('on a note you can only view, shows it can\'t be changed', (
      tester,
    ) async {
      final calls = PlatformCalls()..listen(tester);
      await pumpScreen(
        tester,
        note: trip.copyWith(permission: NotePermission.viewer),
      );
      await tester.pumpAndSettle();
      final controller = editorController(tester);

      await tester.tapAt(besideLine(tester, 8, left: true));
      await tester.pump();

      expect(
        tester.state<RichTextEditorState>(find.byType(RichTextEditor)).hasFocus,
        isFalse,
      );
      expect(controller.selection, const TextSelection.collapsed(offset: 0));
      expect(calls.haptics, ['HapticFeedbackType.warningNotification']);
      await tester.pumpAndSettle();
    });
  });

  group('a note shared for viewing', () {
    const note = Note(
      id: 'n1',
      title: 'Groceries',
      permission: NotePermission.viewer,
    );

    testWidgets('pins it for them without saving the note', (tester) async {
      when(() => notesRepo.setPinned(any(), any())).thenAnswer((_) async => 1);

      await pumpScreen(tester, note: note);
      await tester.pumpAndSettle();

      await pickFromMore(tester, 'Pin');

      verify(() => notesRepo.setPinned(['n1'], true)).called(1);
      verifyNever(() => notesRepo.updateNote(any()));
      await drainSnackbar(tester);
    });

    testWidgets('sets a reminder for them', (tester) async {
      when(() => notesRepo.getNote('n1')).thenAnswer((_) async => note);
      when(() => notesRepo.setReminder(any(), any())).thenAnswer((_) async {});

      await pumpScreen(tester, note: note);
      await tester.pumpAndSettle();

      await remindTomorrow(tester);

      verify(() => notesRepo.setReminder('n1', any())).called(1);
      verifyNever(() => notesRepo.updateNote(any()));
    });

    testWidgets('shows the view-only bar and no writing tools', (tester) async {
      await pumpScreen(tester, note: note);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('View only.', findRichText: true),
        findsOneWidget,
      );
      expect(titleField, findsNothing);
      expect(find.text('Groceries'), findsOneWidget);
      expect(barButton('Background'), findsNothing);
      expect(find.byType(EditorToolbar), findsNothing);
      expect(barButton('More'), findsOneWidget);
    });
  });

  group('writing tools', () {
    const note = Note(
      id: 'n1',
      title: 'T',
      content: '{"ops":[{"insert":"hi\\n"}]}',
    );

    RichTextEditorState editor(WidgetTester tester) =>
        tester.state<RichTextEditorState>(find.byType(RichTextEditor));

    void usePhone(WidgetTester tester, {double keyboard = 0}) {
      tester.view
        ..physicalSize = const Size(1170, 2532)
        ..devicePixelRatio = 3
        ..viewInsets = FakeViewPadding(bottom: keyboard * 3);
      addTearDown(tester.view.reset);
    }

    Future<void> settle(WidgetTester tester) async {
      for (var frame = 0; frame < 8; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> startWriting(WidgetTester tester, {Note note = note}) async {
      usePhone(tester);
      await pumpScreen(tester, note: note);
      editor(tester).focusEnd();
      usePhone(tester, keyboard: 300);
      await settle(tester);
    }

    Finder bar() => find.byType(EditorToolbar);

    Finder tool(String label) => find.byWidgetPredicate(
      (widget) => widget is EditorToolButton && widget.label == label,
    );

    List<String> toolsOnBar(WidgetTester tester) => [
      for (final tool in tester.widgetList<EditorToolButton>(
        find.descendant(of: bar(), matching: find.byType(EditorToolButton)),
      ))
        tool.label,
    ];

    void select(WidgetTester tester, int from, int to) =>
        editorController(tester).updateSelection(
          TextSelection(baseOffset: from, extentOffset: to),
          ChangeSource.local,
        );

    const listNote = Note(
      id: 'n1',
      title: 'T',
      content:
          '{"ops":[{"insert":"buy milk\\n"},{"insert":"eggs"},'
          '{"insert":"\\n","attributes":{"list":"unchecked"}}]}',
    );

    testWidgets('reading shows no bar, and nothing floats over the note', (
      tester,
    ) async {
      usePhone(tester);
      await pumpScreen(tester, note: note);
      await settle(tester);

      expect(barButton('Formatting'), findsNothing);
      expect(tool('Text styles'), findsNothing);
      expect(tool('Checklist'), findsNothing);
    });

    testWidgets('writing shows the typing tools on the keyboard', (
      tester,
    ) async {
      await startWriting(tester);

      expect(barButton('Formatting'), findsOneWidget);
      expect(toolsOnBar(tester), [
        'Text styles',
        'Checklist',
        'Bullet list',
        'Add picture or audio',
        'Undo',
        'Redo',
        'Hide keyboard',
      ]);
      expect(tester.getRect(bar()).bottom, 844 - 300);
      expect(tester.getRect(bar()).height, 52);
      expect(tester.getSemantics(tool('Undo')), isSemantics(isEnabled: false));
    });

    testWidgets('a list line swaps Add for Outdent and Indent, and selected '
        'words show the text tools without Undo', (tester) async {
      await startWriting(tester, note: listNote);

      expect(barButton('List'), findsOneWidget);
      expect(toolsOnBar(tester), [
        'Text styles',
        'Checklist',
        'Bullet list',
        'Outdent',
        'Indent',
        'Undo',
        'Redo',
        'Hide keyboard',
      ]);
      expect(
        tester.getSemantics(tool('Checklist')),
        isSemantics(isToggled: true),
      );

      select(tester, 0, 3);
      await settle(tester);

      expect(barButton('Selected text'), findsOneWidget);
      expect(toolsOnBar(tester), [
        'Text styles',
        'Bold',
        'Italic',
        'Underline',
        'Strikethrough',
        'Highlight',
        'Link',
        'Hide keyboard',
      ]);
    });

    testWidgets('tools that stay keep their place', (tester) async {
      await startWriting(tester, note: listNote);
      final checklist = tester.getRect(tool('Checklist'));

      editorController(tester).updateSelection(
        const TextSelection.collapsed(offset: 2),
        ChangeSource.local,
      );
      await settle(tester);

      expect(tool('Add picture or audio'), findsOneWidget);
      expect(tester.getRect(tool('Checklist')), checklist);
    });

    testWidgets('typing that leaves the tools as they were keeps the bar, '
        'and its tools still act', (tester) async {
      await startWriting(tester);
      editorController(tester).replaceText(2, 0, 'a', null);
      await settle(tester);
      final before = tester.widget(bar());

      editorController(tester).replaceText(3, 0, 'b', null);
      await settle(tester);

      expect(identical(tester.widget(bar()), before), isTrue);
      await tester.tap(tool('Undo'));
      await settle(tester);
      expect(editorController(tester).document.toPlainText(), 'hi\n');

      select(tester, 0, 2);
      await settle(tester);
      expect(identical(tester.widget(bar()), before), isFalse);
      expect(barButton('Selected text'), findsOneWidget);
    });

    testWidgets('Aa opens the line styles above the bar with the keyboard '
        'still up, and moving the caret closes them', (tester) async {
      await startWriting(tester);

      await tester.tap(tool('Text styles'));
      await settle(tester);

      expect(barButton('Line styles'), findsOneWidget);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(tester.getRect(bar()).height, 96);
      expect(tester.getRect(bar()).bottom, 844 - 300);
      expect(
        tester.getSemantics(tool('Text styles')),
        isSemantics(isToggled: true),
      );
      expect(toolsOnBar(tester), [
        'Heading 1',
        'Heading 2',
        'Heading 3',
        'Checklist',
        'Bullet list',
        'Numbered list',
        'Quote',
        'Code block',
        'Text styles',
        'Bold',
        'Italic',
        'Underline',
        'Strikethrough',
        'Inline code',
        'Clear formatting',
        'Hide keyboard',
      ]);

      editorController(tester).updateSelection(
        const TextSelection.collapsed(offset: 0),
        ChangeSource.local,
      );
      await settle(tester);

      expect(barButton('Line styles'), findsNothing);
      expect(tester.getRect(bar()).height, 52);
    });

    testWidgets('Bold on a bare caret is for the words typed next and keeps '
        'the row open; a line style applies and closes it', (tester) async {
      await startWriting(tester);
      await tester.tap(tool('Text styles'));
      await settle(tester);

      await tester.tap(tool('Bold'));
      await settle(tester);
      expect(barButton('Line styles'), findsOneWidget);
      expect(tester.getSemantics(tool('Bold')), isSemantics(isToggled: true));

      await tester.tap(tool('Heading 2'));
      await settle(tester);
      expect(editorController(tester).lineKind, LineKind.h2);
      expect(barButton('Line styles'), findsNothing);
    });

    testWidgets('in code, Aa holds no text tools', (tester) async {
      await startWriting(
        tester,
        note: const Note(
          id: 'n1',
          title: 'T',
          content:
              '{"ops":[{"insert":"x = 1"},'
              '{"insert":"\\n","attributes":{"code-block":true}}]}',
        ),
      );
      select(tester, 0, 3);
      await settle(tester);
      expect(barButton('Formatting'), findsOneWidget);

      await tester.tap(tool('Text styles'));
      await settle(tester);

      expect(toolsOnBar(tester), [
        'Heading 1',
        'Heading 2',
        'Heading 3',
        'Checklist',
        'Bullet list',
        'Numbered list',
        'Quote',
        'Code block',
        'Text styles',
        'Hide keyboard',
      ]);
    });

    testWidgets('Highlight paints the words in the last color and keeps them '
        'selected; again, it shows the colors', (tester) async {
      await startWriting(tester);
      select(tester, 0, 2);
      await settle(tester);

      await tester.tap(tool('Highlight'));
      await settle(tester);
      expect(editor(tester).getContent(), contains('"highlight":"yellow"'));
      expect(
        editor(tester).selection,
        const TextSelection(baseOffset: 0, extentOffset: 2),
      );
      expect(
        tester.getSemantics(tool('Highlight')),
        isSemantics(isToggled: true),
      );

      await tester.tap(tool('Highlight'));
      await settle(tester);
      expect(barButton('Highlight colors'), findsOneWidget);
      expect(toolsOnBar(tester), [
        'Back',
        'Yellow',
        'Green',
        'Blue',
        'Pink',
        'Purple',
        'Remove highlight',
        'Hide keyboard',
      ]);
      expect(tester.getSemantics(tool('Yellow')), isSemantics(isToggled: true));

      await tester.tap(tool('Green'));
      await settle(tester);
      expect(editor(tester).getContent(), contains('"highlight":"green"'));
      expect(barButton('Selected text'), findsOneWidget);

      await tester.tap(tool('Highlight'));
      await settle(tester);
      await tester.tap(tool('Remove highlight'));
      await settle(tester);
      expect(editor(tester).getContent(), isNot(contains('highlight')));
      expect(barButton('Selected text'), findsOneWidget);

      await tester.tap(tool('Highlight'));
      await settle(tester);
      expect(editor(tester).getContent(), contains('"highlight":"green"'));
    });

    testWidgets('in the title, Aa rests and Checklist starts a line at the '
        'top of the text', (tester) async {
      usePhone(tester);
      await pumpScreen(tester, note: note);
      await tester.tap(titleField);
      usePhone(tester, keyboard: 300);
      await settle(tester);

      expect(barButton('Formatting'), findsOneWidget);
      expect(
        tester.getSemantics(tool('Text styles')),
        isSemantics(isEnabled: false),
      );

      await tester.tap(tool('Checklist'));
      await settle(tester);

      expect(editor(tester).hasFocus, isTrue);
      expect(editorController(tester).document.toPlainText(), '\nhi\n');
      expect(
        editor(tester).selection,
        const TextSelection.collapsed(offset: 0),
      );
      expect(editorController(tester).lineKind, LineKind.checklist);
    });

    testWidgets('in the title, Undo and Redo act on the title', (tester) async {
      usePhone(tester);
      await pumpScreen(tester, note: note);
      await tester.tap(titleField);
      usePhone(tester, keyboard: 300);
      await settle(tester);
      expect(tester.getSemantics(tool('Undo')), isSemantics(isEnabled: false));

      await tester.enterText(titleField, 'Trip');
      await settle(tester);
      await tester.tap(tool('Undo'));
      await settle(tester);

      expect(find.text('T'), findsOneWidget);
      expect(editorController(tester).document.toPlainText(), 'hi\n');

      await tester.tap(tool('Redo'));
      await settle(tester);
      expect(find.text('Trip'), findsOneWidget);
    });

    group('riding the keyboard', () {
      Future<void> frame(WidgetTester tester, double keyboard) async {
        usePhone(tester, keyboard: keyboard);
        await tester.pump(const Duration(milliseconds: 16));
      }

      double expectedBottom(double keyboard) {
        final shown = (keyboard / 104).clamp(0.0, 1.0);
        return 844 - keyboard + 52 * (1 - shown);
      }

      testWidgets('comes up with the keyboard, frame by frame', (tester) async {
        usePhone(tester);
        await pumpScreen(tester, note: note);
        editor(tester).focusEnd();
        await tester.pump();

        for (final keyboard in [8.0, 30.0, 70.0, 130.0, 210.0, 280.0, 300.0]) {
          await frame(tester, keyboard);
          expect(
            tester.getRect(bar()).bottom,
            moreOrLessEquals(expectedBottom(keyboard), epsilon: 0.01),
            reason: 'keyboard $keyboard',
          );
        }
      });

      testWidgets('moves without rebuilding the note', (tester) async {
        usePhone(tester);
        await pumpScreen(tester, note: note);
        editor(tester).focusEnd();
        await tester.pump();
        final quill = tester.widget(find.byType(QuillEditor));
        final tools = tester.widget(
          find.byType(EditorToolbar, skipOffstage: false),
        );

        for (final keyboard in [30.0, 130.0, 260.0, 300.0]) {
          await frame(tester, keyboard);
        }

        expect(tester.widget(find.byType(QuillEditor)), same(quill));
        expect(tester.widget(find.byType(EditorToolbar)), same(tools));
      });

      testWidgets('moves smoothly when the keyboard changes height in one '
          'step', (tester) async {
        await startWriting(tester);

        await frame(tester, 340);
        final first = tester.getRect(bar()).bottom;
        await frame(tester, 340);
        final second = tester.getRect(bar()).bottom;
        expect(first, greaterThan(844 - 340.0));
        expect(second, lessThan(first));
        expect(second, greaterThan(844 - 340.0));

        await settle(tester);
        expect(tester.getRect(bar()).bottom, 844 - 340);
      });

      testWidgets('goes down with the keyboard and never floats above it', (
        tester,
      ) async {
        await startWriting(tester);

        await tester.tap(tool('Hide keyboard'));
        await tester.pump();
        expect(editor(tester).hasFocus, isFalse);

        final shown = <double>[];
        for (final keyboard in [298.0, 290.0, 250.0, 170.0, 90.0, 30.0]) {
          await frame(tester, keyboard);
          if (bar().evaluate().isEmpty) continue;
          shown.add(keyboard);
          expect(
            tester.getRect(bar()).bottom,
            greaterThanOrEqualTo(844 - keyboard - 0.01),
            reason: 'keyboard $keyboard',
          );
        }
        expect(shown, containsAll([298.0, 290.0, 250.0]));
        await frame(tester, 0);
        expect(barButton('Formatting'), findsNothing);
        await settle(tester);
        expect(barButton('Formatting'), findsNothing);
      });

      testWidgets('follows a keyboard that slides shorter, never above it, '
          'and settles on it', (tester) async {
        await startWriting(tester);

        for (final keyboard in [296.0, 288.0, 279.0, 272.0, 270.0]) {
          await frame(tester, keyboard);
          expect(
            tester.getRect(bar()).bottom,
            greaterThanOrEqualTo(844 - keyboard - 0.01),
            reason: 'keyboard $keyboard',
          );
        }
        await settle(tester);

        expect(tester.getRect(bar()).bottom, 844 - 270);
      });

      testWidgets('leaves when the keyboard goes down with the text still '
          'focused', (tester) async {
        await startWriting(tester);
        await tester.tap(tool('Text styles'));
        await settle(tester);

        for (final keyboard in [280.0, 160.0, 40.0, 0.0]) {
          await frame(tester, keyboard);
        }
        await settle(tester);

        expect(editor(tester).hasFocus, isTrue);
        expect(barButton('Formatting'), findsNothing);
        expect(barButton('Line styles'), findsNothing);
      });

      testWidgets('hides behind the keyboard when another field takes it', (
        tester,
      ) async {
        await startWriting(tester);

        FocusManager.instance.primaryFocus!.unfocus();
        await settle(tester);

        expect(barButton('Formatting'), findsNothing);
      });
    });

    testWidgets('a slash at the start of a line opens the menu, and a pick '
        'turns the line into it', (tester) async {
      await pumpScreen(tester, note: note);
      editor(tester).focusEnd();
      await tester.pump();

      editorController(
        tester,
      ).replaceText(2, 0, '\n', const TextSelection.collapsed(offset: 3));
      await tester.pump();
      editorController(
        tester,
      ).replaceText(3, 0, '/', const TextSelection.collapsed(offset: 4));
      await tester.pump();
      editorController(
        tester,
      ).replaceText(4, 0, 'che', const TextSelection.collapsed(offset: 7));
      await tester.pump();

      final menu = find.byType(SlashMenu);
      expect(menu, findsOneWidget);
      expect(tester.getTopLeft(menu).dx, 16);
      await tester.tap(
        find.descendant(of: menu, matching: find.text('Checklist')),
      );
      await tester.pump();

      expect(find.byType(SlashMenu), findsNothing);
      expect(editorController(tester).document.toPlainText(), 'hi\n\n');
      expect(editorController(tester).lineKind, LineKind.checklist);
    });

    testWidgets('a slash after a word opens the menu, and a pick turns the '
        'line into it and keeps its other words', (tester) async {
      await pumpScreen(
        tester,
        note: const Note(
          id: 'n1',
          title: 'T',
          content: '{"ops":[{"insert":"buy milk\\n"}]}',
        ),
      );
      editor(tester).focusEnd();
      await tester.pump();

      for (final (index, character) in ' /ch'.split('').indexed) {
        editorController(tester).replaceText(
          3 + index,
          0,
          character,
          TextSelection.collapsed(offset: 4 + index),
        );
        await tester.pump();
      }

      final menu = find.byType(SlashMenu);
      expect(menu, findsOneWidget);
      expect(editor(tester).slashQuery.value, 'ch');
      await tester.tap(
        find.descendant(of: menu, matching: find.text('Checklist')),
      );
      await tester.pump();

      expect(find.byType(SlashMenu), findsNothing);
      expect(editorController(tester).document.toPlainText(), 'buy milk\n');
      expect(editorController(tester).lineKind, LineKind.checklist);
    });

    testWidgets('the slash menu closes when the keyboard goes down', (
      tester,
    ) async {
      await startWriting(tester);
      editorController(
        tester,
      ).replaceText(2, 0, ' ', const TextSelection.collapsed(offset: 3));
      await tester.pump();
      editorController(
        tester,
      ).replaceText(3, 0, '/', const TextSelection.collapsed(offset: 4));
      await settle(tester);
      expect(find.byType(SlashMenu), findsOneWidget);

      usePhone(tester);
      await settle(tester);

      expect(find.byType(SlashMenu), findsNothing);
      expect(editor(tester).hasFocus, isTrue);
      expect(editorController(tester).document.toPlainText(), 'hi /\n');

      usePhone(tester, keyboard: 300);
      await settle(tester);
      expect(find.byType(SlashMenu), findsNothing);
    });

    testWidgets('a pick of the kind the line already has keeps it', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        note: const Note(
          id: 'n1',
          title: 'T',
          content:
              '{"ops":[{"insert":"eggs"},'
              '{"insert":"\\n","attributes":{"list":"unchecked"}}]}',
        ),
      );
      editor(tester).focusEnd();
      await tester.pump();

      for (final (index, character) in ' /todo'.split('').indexed) {
        editorController(tester).replaceText(
          4 + index,
          0,
          character,
          TextSelection.collapsed(offset: 5 + index),
        );
        await tester.pump();
      }
      await tester.tap(
        find.descendant(
          of: find.byType(SlashMenu),
          matching: find.text('Checklist'),
        ),
      );
      await tester.pump();

      expect(editorController(tester).document.toPlainText(), 'eggs\n');
      expect(editorController(tester).lineKind, LineKind.checklist);
    });

    testWidgets('a pasted line that starts with a slash stays plain text', (
      tester,
    ) async {
      await pumpScreen(tester, note: note);
      editor(tester).focusEnd();
      await tester.pump();

      // A paste lands as one edit.
      editorController(tester).replaceText(
        2,
        0,
        '\n/usr/bin',
        const TextSelection.collapsed(offset: 11),
      );
      await tester.pump();

      expect(find.byType(SlashMenu), findsNothing);
      expect(editorController(tester).document.toPlainText(), 'hi\n/usr/bin\n');
    });

    for (final (linesBelow, isMotionReduced) in [
      (0, false),
      (2, false),
      (0, true),
    ]) {
      testWidgets('the slash menu keeps clear of the line being typed, '
          'with $linesBelow lines below it'
          '${isMotionReduced ? ' and reduced motion' : ''}', (tester) async {
        // A phone with the keyboard up.
        tester.view
          ..physicalSize = const Size(1170, 2532)
          ..devicePixelRatio = 3
          ..viewInsets = const FakeViewPadding(bottom: 900);
        addTearDown(tester.view.reset);
        if (isMotionReduced) {
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(reduceMotion: true);
          addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
          );
        }
        final items = [
          for (var i = 1; i <= 30; i++) ...[
            {'insert': 'Item $i'},
            {
              'insert': '\n',
              'attributes': {'list': 'unchecked'},
            },
          ],
        ];
        await pumpScreen(
          tester,
          note: Note(id: 'n1', title: 'T', content: jsonEncode({'ops': items})),
        );
        final scroll = Scrollable.of(
          tester.element(find.byType(RichTextEditor)),
        ).position;

        Future<void> settle() async {
          for (var frame = 0; frame < 8; frame++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
        }

        editor(tester).focusEnd();
        await settle();
        final text = editorController(tester).document.toPlainText();
        final lineEnds = [
          for (var i = 0; i < text.length; i++)
            if (text[i] == '\n') i,
        ];
        editorController(tester).updateSelection(
          TextSelection.collapsed(
            offset: lineEnds[lineEnds.length - 1 - linesBelow],
          ),
          ChangeSource.local,
        );
        await settle();
        final toolbarTop = tester.getTopLeft(find.byType(EditorToolbar)).dy;
        expect(
          editor(tester).caretRect()!.bottom,
          inInclusiveRange(toolbarTop - 100, toolbarTop),
        );

        for (final character in ' /'.split('')) {
          final at = editorController(tester).selection.baseOffset;
          editorController(tester).replaceText(
            at,
            0,
            character,
            TextSelection.collapsed(offset: at + 1),
          );
          await tester.pump();
        }
        if (isMotionReduced) {
          await tester.pump();
        } else {
          await settle();
        }

        final menu = find.byType(SlashMenu);
        expect(menu, findsOneWidget);
        expect(
          editor(tester).caretRect()!.bottom,
          lessThan(tester.getTopLeft(menu).dy - SlashMenu.caretGap + 1),
        );

        final offset = scroll.pixels;
        await tester.tap(
          find.descendant(of: menu, matching: find.text('Checklist')),
        );
        await settle();
        expect(find.byType(SlashMenu), findsNothing);
        expect(scroll.pixels, moreOrLessEquals(offset, epsilon: 1));
      });
    }

    testWidgets('Link on words that are a link edits that link', (
      tester,
    ) async {
      const linkNote = Note(
        id: 'n1',
        title: 'T',
        content:
            '{"ops":[{"insert":"see "},{"insert":"our site","attributes":'
            '{"link":"https://example.com"}},{"insert":" end\\n"}]}',
      );
      await startWriting(tester, note: linkNote);
      select(tester, 4, 7);
      await settle(tester);
      await tester.tap(tool('Link'));
      await tester.pumpAndSettle();

      final sheet = tester.widget<LinkEditSheet>(find.byType(LinkEditSheet));
      expect(sheet.initialText, 'our site');
      expect(sheet.initialUrl, 'https://example.com');
      expect(sheet.onRemove, isNotNull);

      sheet.onSubmit('our site', 'https://example.org');
      expect(editorController(tester).document.toDelta().toJson()[1], {
        'insert': 'our site',
        'attributes': {'link': 'https://example.org'},
      });
    });

    testWidgets('Link on words selected with a space leaves the space', (
      tester,
    ) async {
      const plainNote = Note(
        id: 'n1',
        title: 'T',
        content: '{"ops":[{"insert":"buy milk now\\n"}]}',
      );
      await startWriting(tester, note: plainNote);
      select(tester, 3, 9);
      await settle(tester);
      await tester.tap(tool('Link'));
      await tester.pumpAndSettle();

      final sheet = tester.widget<LinkEditSheet>(find.byType(LinkEditSheet));
      expect(sheet.initialText, 'milk');
      sheet.onSubmit('oat milk', 'https://example.com');
      expect(editorController(tester).document.toDelta().toJson(), [
        {'insert': 'buy '},
        {
          'insert': 'oat milk',
          'attributes': {'link': 'https://example.com'},
        },
        {'insert': ' now\n'},
      ]);
    });

    group('while a link\'s bubble is open', () {
      const linkNote = Note(
        id: 'n1',
        title: 'T',
        content:
            '{"ops":[{"insert":"site","attributes":'
            '{"link":"https://example.com"}},{"insert":" end\\n"}]}',
      );

      Future<void> openBubble(WidgetTester tester) async {
        await startWriting(tester, note: linkNote);
        editorController(
          tester,
        ).replaceText(8, 0, '!', const TextSelection.collapsed(offset: 9));
        await settle(tester);
        final words = find.text('site end!', findRichText: true);
        await tester.tapAt(tester.getTopLeft(words) + const Offset(8, 10));
        await settle(tester);
        expect(find.byType(LinkBubble), findsOneWidget);
      }

      testWidgets('one tap on Undo undoes and closes it', (tester) async {
        await openBubble(tester);

        await tester.tap(tool('Undo'));
        await settle(tester);

        expect(editorController(tester).document.toPlainText(), 'site end\n');
        expect(find.byType(LinkBubble), findsNothing);
      });

      testWidgets('a tap elsewhere in the text closes it and moves the '
          'caret there', (tester) async {
        await openBubble(tester);

        final words = find.text('site end!', findRichText: true);
        await tester.tapAt(tester.getTopRight(words) + const Offset(-4, 10));
        await settle(tester);

        expect(find.byType(LinkBubble), findsNothing);
        expect(editor(tester).selection.baseOffset, 9);
      });

      testWidgets('typing closes it', (tester) async {
        await openBubble(tester);

        editorController(
          tester,
        ).replaceText(9, 0, '?', const TextSelection.collapsed(offset: 10));
        await settle(tester);

        expect(find.byType(LinkBubble), findsNothing);
      });

      testWidgets('a double tap on the link selects the word and closes it', (
        tester,
      ) async {
        await openBubble(tester);

        final words = find.text('site end!', findRichText: true);
        final onLink = tester.getTopLeft(words) + const Offset(8, 10);
        await tester.tapAt(onLink);
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tapAt(onLink);
        await settle(tester);

        expect(editor(tester).selection.textInside('site end!'), 'site');
        expect(find.byType(LinkBubble), findsNothing);
      });
    });

    testWidgets('a tapped link opens its bubble, and Copy copies it', (
      tester,
    ) async {
      final copied = <String?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String?);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      // View only: the wide test font fits the bubble's two actions, not four.
      await pumpScreen(
        tester,
        note: const Note(
          id: 'n1',
          title: 'T',
          content:
              '{"ops":[{"insert":"site","attributes":{"link":"https://example.com"}},'
              '{"insert":" end\\n"}]}',
          permission: NotePermission.viewer,
        ),
      );

      final text = tester.getTopLeft(find.text('site end', findRichText: true));
      await tester.tapAt(text + const Offset(8, 10));
      await tester.pump();
      // Lets the bubble pop in.
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('https://example.com'), findsOneWidget);
      expect(barButton('Edit'), findsNothing);

      await tester.tap(barButton('Copy'));
      await tester.pump();

      expect(copied, ['https://example.com']);
      expect(find.text('https://example.com'), findsNothing);
      expect(find.text('Link copied'), findsOneWidget);
      await drainSnackbar(tester);
    });
  });

  group('the title as the first line', () {
    const note = Note(
      id: 'n1',
      title: 'Weekend plan',
      content: '{"ops":[{"insert":"hi\\n"}]}',
    );

    TextEditingController title(WidgetTester tester) =>
        tester.widget<TextField>(titleField).controller!;

    RichTextEditorState editor(WidgetTester tester) =>
        tester.state<RichTextEditorState>(find.byType(RichTextEditor));

    Future<void> settle(WidgetTester tester) async {
      for (var frame = 0; frame < 6; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> openNew(WidgetTester tester) async {
      await pumpScreen(tester);
      await settle(tester);
    }

    Finder emptyNoteActions() => find.text('Picture or audio');

    Finder slashHint() => find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is SlashHint,
    );

    testWidgets('Enter splits the title at the caret, and the rest starts '
        'the text', (tester) async {
      await pumpScreen(tester, note: note);
      await tester.tap(titleField);
      await settle(tester);
      title(tester).selection = const TextSelection.collapsed(offset: 7);

      await tester.testTextInput.receiveAction(TextInputAction.next);
      await settle(tester);

      expect(title(tester).text, 'Weekend');
      expect(editor(tester).hasFocus, isTrue);
      expect(editorController(tester).document.toPlainText(), ' plan\nhi\n');
      expect(
        editor(tester).selection,
        const TextSelection.collapsed(offset: 0),
      );
      expect(editorController(tester).lineKind, LineKind.text);
    });

    testWidgets('Enter in a new note moves to its empty first line, which '
        'offers "Type / for more"', (tester) async {
      await openNew(tester);
      await tester.enterText(titleField, 'Trip');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await settle(tester);

      expect(title(tester).text, 'Trip');
      expect(editor(tester).hasFocus, isTrue);
      expect(editorController(tester).document.toPlainText(), '\n');
      expect(tester.renderObject(slashHint()), paints..paragraph());
      expect(emptyNoteActions(), findsNothing);
    });

    testWidgets('a line break typed into the title splits it too', (
      tester,
    ) async {
      await pumpScreen(tester, note: note);
      await tester.tap(titleField);
      await settle(tester);

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'Weekend\n plan',
          selection: TextSelection.collapsed(offset: 8),
        ),
      );
      await settle(tester);

      expect(title(tester).text, 'Weekend');
      expect(editorController(tester).document.toPlainText(), ' plan\nhi\n');
    });

    testWidgets('lines pasted into the title join with a space', (
      tester,
    ) async {
      await pumpScreen(tester, note: note);
      await tester.tap(titleField);
      await settle(tester);

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'Weekend plan\n  for\r\n\nLisbon',
          selection: TextSelection.collapsed(offset: 27),
        ),
      );
      await settle(tester);

      expect(title(tester).text, 'Weekend plan for Lisbon');
      expect(
        title(tester).selection,
        const TextSelection.collapsed(offset: 23),
      );
      expect(editorController(tester).document.toPlainText(), 'hi\n');
    });

    testWidgets('Backspace at the start of the text joins its first line '
        'onto the title', (tester) async {
      final calls = PlatformCalls()..listen(tester);
      await pumpScreen(
        tester,
        note: note.copyWith(content: '{"ops":[{"insert":"next\\nmore\\n"}]}'),
      );
      editor(tester).focusEnd();
      await settle(tester);
      editorController(tester).updateSelection(
        const TextSelection.collapsed(offset: 0),
        ChangeSource.local,
      );
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await settle(tester);

      expect(title(tester).text, 'Weekend plannext');
      expect(
        title(tester).selection,
        const TextSelection.collapsed(offset: 12),
      );
      expect(tester.widget<TextField>(titleField).focusNode!.hasFocus, isTrue);
      expect(editorController(tester).document.toPlainText(), 'more\n');
      expect(calls.haptics, contains('HapticFeedbackType.lightImpact'));
    });

    group('Undo and Redo of words moved between the title and the text', () {
      void usePhone(WidgetTester tester, {double keyboard = 0}) {
        tester.view
          ..physicalSize = const Size(1170, 2532)
          ..devicePixelRatio = 3
          ..viewInsets = FakeViewPadding(bottom: keyboard * 3);
        addTearDown(tester.view.reset);
      }

      Finder tool(String label) => find.byWidgetPredicate(
        (widget) => widget is EditorToolButton && widget.label == label,
      );

      String text(WidgetTester tester) =>
          editorController(tester).document.toPlainText();

      bool isTitleFocused(WidgetTester tester) =>
          tester.widget<TextField>(titleField).focusNode!.hasFocus;

      Future<void> split(WidgetTester tester) async {
        usePhone(tester);
        await pumpScreen(tester, note: note);
        await tester.tap(titleField);
        usePhone(tester, keyboard: 300);
        await settle(tester);
        title(tester).selection = const TextSelection.collapsed(offset: 7);
        await tester.testTextInput.receiveAction(TextInputAction.next);
        await settle(tester);
        expect(title(tester).text, 'Weekend');
        expect(text(tester), ' plan\nhi\n');
      }

      Future<void> join(WidgetTester tester) async {
        usePhone(tester);
        await pumpScreen(
          tester,
          note: note.copyWith(content: '{"ops":[{"insert":"next\\nmore\\n"}]}'),
        );
        editor(tester).focusEnd();
        usePhone(tester, keyboard: 300);
        await settle(tester);
        editorController(tester).updateSelection(
          const TextSelection.collapsed(offset: 0),
          ChangeSource.local,
        );
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await settle(tester);
        expect(title(tester).text, 'Weekend plannext');
        expect(text(tester), 'more\n');
      }

      Future<void> use(WidgetTester tester, String label) async {
        await tester.tap(tool(label));
        await settle(tester);
      }

      testWidgets('Undo after Enter in the title gives the title its words '
          'back, and Redo splits it again', (tester) async {
        await split(tester);

        await use(tester, 'Undo');

        expect(title(tester).text, 'Weekend plan');
        expect(
          title(tester).selection,
          const TextSelection.collapsed(offset: 7),
        );
        expect(text(tester), 'hi\n');
        expect(isTitleFocused(tester), isTrue);

        await use(tester, 'Redo');

        expect(title(tester).text, 'Weekend');
        expect(text(tester), ' plan\nhi\n');
        expect(editor(tester).hasFocus, isTrue);
        expect(
          editor(tester).selection,
          const TextSelection.collapsed(offset: 0),
        );
      });

      testWidgets('a second Undo goes on with the title\'s own changes', (
        tester,
      ) async {
        usePhone(tester);
        await pumpScreen(tester, note: note);
        await tester.tap(titleField);
        usePhone(tester, keyboard: 300);
        await settle(tester);
        await tester.enterText(titleField, 'Weekend plans');
        await settle(tester);
        title(tester).selection = const TextSelection.collapsed(offset: 7);
        await tester.testTextInput.receiveAction(TextInputAction.next);
        await settle(tester);
        expect(title(tester).text, 'Weekend');

        await use(tester, 'Undo');
        expect(title(tester).text, 'Weekend plans');
        expect(text(tester), 'hi\n');

        await use(tester, 'Undo');
        expect(title(tester).text, 'Weekend plan');
        expect(text(tester), 'hi\n');
      });

      testWidgets('Undo from the title after Enter takes the words out of '
          'the text', (tester) async {
        await split(tester);
        await tester.tap(titleField);
        await settle(tester);
        expect(isTitleFocused(tester), isTrue);

        await use(tester, 'Undo');

        expect(title(tester).text, 'Weekend plan');
        expect(text(tester), 'hi\n');
      });

      testWidgets('Undo after Enter keeps a title changed since, with the '
          'words at its end', (tester) async {
        await split(tester);
        title(tester).text = 'Saturday';
        await settle(tester);

        editorController(tester).undo();
        await settle(tester);

        expect(title(tester).text, 'Saturday plan');
        expect(text(tester), 'hi\n');
      });

      testWidgets('Undo after Backspace at the start of the text gives the '
          'text its first line back, and Redo joins it again', (tester) async {
        await join(tester);
        expect(isTitleFocused(tester), isTrue);

        await use(tester, 'Undo');

        expect(title(tester).text, 'Weekend plan');
        expect(text(tester), 'next\nmore\n');
        expect(editor(tester).hasFocus, isTrue);
        expect(
          editor(tester).selection,
          const TextSelection.collapsed(offset: 0),
        );

        await use(tester, 'Redo');

        expect(title(tester).text, 'Weekend plannext');
        expect(text(tester), 'more\n');
        expect(isTitleFocused(tester), isTrue);
      });

      testWidgets('Undo from the text after Backspace takes the words off '
          'the title', (tester) async {
        await join(tester);
        editor(tester).focusEnd();
        await settle(tester);

        await use(tester, 'Undo');

        expect(title(tester).text, 'Weekend plan');
        expect(text(tester), 'next\nmore\n');
      });

      testWidgets('Undo from a keyboard in the title after Backspace gives '
          'the text its first line back', (tester) async {
        await join(tester);
        expect(isTitleFocused(tester), isTrue);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
        await settle(tester);

        expect(title(tester).text, 'Weekend plan');
        expect(text(tester), 'next\nmore\n');
      });

      testWidgets('Undo from a keyboard in the title takes back what was '
          'typed there', (tester) async {
        usePhone(tester);
        await pumpScreen(tester, note: note);
        await tester.tap(titleField);
        usePhone(tester, keyboard: 300);
        await settle(tester);
        await tester.enterText(titleField, 'Weekend plans');
        await settle(tester);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
        await settle(tester);

        expect(title(tester).text, 'Weekend plan');
        expect(text(tester), 'hi\n');
      });

      testWidgets('Enter at the end of the title ties nothing to Undo', (
        tester,
      ) async {
        usePhone(tester);
        await pumpScreen(tester, note: note);
        await tester.tap(titleField);
        usePhone(tester, keyboard: 300);
        await settle(tester);
        title(tester).selection = const TextSelection.collapsed(offset: 12);
        await tester.testTextInput.receiveAction(TextInputAction.next);
        await settle(tester);
        expect(text(tester), '\nhi\n');

        await use(tester, 'Undo');

        expect(title(tester).text, 'Weekend plan');
        expect(text(tester), 'hi\n');
        expect(editor(tester).hasFocus, isTrue);
      });
    });

    testWidgets('a new note shows its starters until the title or the text '
        'holds something', (tester) async {
      await openNew(tester);
      expect(emptyNoteActions(), findsOneWidget);
      expect(slashHint(), findsOneWidget);

      await tester.enterText(titleField, 'Trip');
      await tester.pump();
      expect(emptyNoteActions(), findsNothing);

      await tester.enterText(titleField, '  ');
      await tester.pump();
      expect(emptyNoteActions(), findsOneWidget);

      editorController(tester).replaceText(0, 0, 'a', null);
      await tester.pump();
      expect(emptyNoteActions(), findsNothing);

      editorController(tester).replaceText(0, 1, '', null);
      await tester.pump();
      expect(emptyNoteActions(), findsOneWidget);

      await tester.tap(find.text('Checklist'));
      await settle(tester);
      expect(emptyNoteActions(), findsNothing);
      expect(editorController(tester).lineKind, LineKind.checklist);
    });

    testWidgets('a note opened from the list has no starters or "Type / '
        'for more"', (tester) async {
      await pumpScreen(
        tester,
        note: note.copyWith(title: '', content: '{"ops":[{"insert":"\\n"}]}'),
      );
      editor(tester).focusEnd();
      await settle(tester);

      expect(emptyNoteActions(), findsNothing);
      expect(slashHint(), findsNothing);
    });
  });

  group('room under the text', () {
    void usePhone(WidgetTester tester, {double keyboard = 0}) {
      tester.view
        ..physicalSize = const Size(1170, 2532)
        ..devicePixelRatio = 3
        ..viewInsets = FakeViewPadding(bottom: keyboard * 3);
      addTearDown(tester.view.reset);
    }

    Future<void> settle(WidgetTester tester) async {
      for (var frame = 0; frame < 8; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    String longText(int lines) => jsonEncode({
      'ops': [
        for (var i = 1; i <= lines; i++) {'insert': 'Line $i\n'},
      ],
    });

    testWidgets('a tap anywhere below a short note goes on at its end', (
      tester,
    ) async {
      usePhone(tester);
      await pumpScreen(
        tester,
        note: const Note(
          id: 'n1',
          title: 'T',
          content: '{"ops":[{"insert":"hi\\n"}]}',
        ),
      );
      await settle(tester);

      await tester.tapAt(const Offset(200, 800));
      await settle(tester);

      final editor = tester.state<RichTextEditorState>(
        find.byType(RichTextEditor),
      );
      expect(editor.hasFocus, isTrue);
      expect(editor.selection, const TextSelection.collapsed(offset: 2));
    });

    testWidgets('reading, the last line rests 48 above the screen edge', (
      tester,
    ) async {
      usePhone(tester);
      await pumpScreen(
        tester,
        note: Note(id: 'n1', title: 'T', content: longText(60)),
      );
      await settle(tester);
      final scroll = Scrollable.of(
        tester.element(find.byType(RichTextEditor)),
      ).position;

      scroll.jumpTo(scroll.maxScrollExtent);
      await settle(tester);

      // No home indicator in tests: the inset is 4.
      expect(
        tester.getRect(find.byType(RichTextEditor)).bottom,
        moreOrLessEquals(844 - 4 - 48, epsilon: 0.5),
      );
    });

    testWidgets('writing, the last line can rise above the bar and Aa\'s row', (
      tester,
    ) async {
      usePhone(tester);
      await pumpScreen(
        tester,
        note: Note(id: 'n1', title: 'T', content: longText(60)),
      );
      tester.state<RichTextEditorState>(find.byType(RichTextEditor)).focusEnd();
      usePhone(tester, keyboard: 300);
      await settle(tester);
      final scroll = Scrollable.of(
        tester.element(find.byType(RichTextEditor)),
      ).position;

      scroll.jumpTo(scroll.maxScrollExtent);
      await settle(tester);

      expect(
        tester.getRect(find.byType(RichTextEditor)).bottom,
        moreOrLessEquals(844 - 300 - 2 * 44 - 32, epsilon: 0.5),
      );
    });

    testWidgets('opening Aa keeps the line being typed above its row', (
      tester,
    ) async {
      usePhone(tester);
      await pumpScreen(
        tester,
        note: Note(id: 'n1', title: 'T', content: longText(60)),
      );
      final editor = tester.state<RichTextEditorState>(
        find.byType(RichTextEditor),
      );
      editor.focusEnd();
      usePhone(tester, keyboard: 300);
      await settle(tester);
      expect(
        editor.caretRect()!.bottom,
        greaterThan(844 - 300 - 96 - 12),
        reason: 'the caret starts where the row will cover it',
      );

      await tester.tap(
        find.byWidgetPredicate(
          (widget) =>
              widget is EditorToolButton && widget.label == 'Text styles',
        ),
      );
      await settle(tester);

      final row = tester.getRect(find.byType(EditorToolbar));
      expect(row.height, 96);
      expect(editor.caretRect()!.bottom, lessThanOrEqualTo(row.top - 12 + 0.5));
    });

    testWidgets('a note you can only view rests clear of its bar, which '
        'sits 16 from the sides and shakes when the title is tapped', (
      tester,
    ) async {
      final calls = PlatformCalls()..listen(tester);
      usePhone(tester);
      await pumpScreen(
        tester,
        note: Note(
          id: 'n1',
          title: 'Groceries',
          content: longText(60),
          state: NoteState.trashed,
        ),
      );
      await settle(tester);
      final bottomBar = tester.getRect(find.byType(ReadOnlyBottomBar));
      expect(bottomBar.left, 16);
      expect(bottomBar.right, 390 - 16);
      expect(bottomBar.bottom, 844 - 12);
      final scroll = Scrollable.of(
        tester.element(find.byType(RichTextEditor)),
      ).position;

      scroll.jumpTo(scroll.maxScrollExtent);
      await settle(tester);
      expect(
        tester.getRect(find.byType(RichTextEditor)).bottom,
        moreOrLessEquals(bottomBar.top - 24, epsilon: 0.5),
      );

      scroll.jumpTo(0);
      await settle(tester);
      await tester.tap(find.text('Groceries'));
      await tester.pump();
      expect(calls.haptics, ['HapticFeedbackType.warningNotification']);
    });

    testWidgets('a selection dragged down in a note you can only view stays '
        'above its bar while the note scrolls', (tester) async {
      usePhone(tester);
      await pumpScreen(
        tester,
        note: Note(
          id: 'n1',
          title: 'Groceries',
          content: longText(60),
          state: NoteState.trashed,
        ),
      );
      await settle(tester);
      final bottomBar = tester.getRect(find.byType(ReadOnlyBottomBar));
      final scroll = Scrollable.of(
        tester.element(find.byType(RichTextEditor)),
      ).position;
      final editor = tester.state<RichTextEditorState>(
        find.byType(RichTextEditor),
      );
      final text = tester.getTopLeft(find.byType(RichTextEditor));
      await tester.longPressAt(text + const Offset(12, 12));
      await settle(tester);
      expect(editor.hasSelection, isTrue);

      final gesture = await tester.startGesture(
        editor.caretRect()!.bottomRight + const Offset(10, 10),
      );
      await gesture.moveBy(const Offset(0, 8));
      await tester.pump();
      await gesture.moveTo(const Offset(100, 842));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(editor.caretRect()!.bottom, lessThanOrEqualTo(bottomBar.top));
      }
      expect(scroll.pixels, greaterThan(200));
      await gesture.up();
      await settle(tester);
    });

    testWidgets('a snackbar sits 12 above the bar while writing', (
      tester,
    ) async {
      usePhone(tester);
      await pumpScreen(
        tester,
        note: const Note(
          id: 'n1',
          title: 'T',
          content: '{"ops":[{"insert":"hi\\n"}]}',
        ),
      );
      tester.state<RichTextEditorState>(find.byType(RichTextEditor)).focusEnd();
      usePhone(tester, keyboard: 300);
      await settle(tester);

      AppSnackbar.show(tester.element(find.byType(EditorToolbar)), 'Saved');
      await settle(tester);

      final snack = find.ancestor(
        of: find.text('Saved'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container && widget.constraints?.minHeight == 52,
        ),
      );
      expect(
        tester.getRect(snack.first).bottom,
        moreOrLessEquals(
          tester.getRect(find.byType(EditorToolbar)).top - 12,
          epsilon: 1,
        ),
      );
      await drainSnackbar(tester);
    });
  });

  group('a link', () {
    const linkContent =
        '{"ops":[{"insert":"site","attributes":{"link":"https://example.com"}},'
        '{"insert":" end\\n"}]}';
    const editable = Note(id: 'n1', title: 'T', content: linkContent);
    const viewOnly = Note(
      id: 'n1',
      title: 'T',
      content: linkContent,
      permission: NotePermission.viewer,
    );

    Offset onLink(WidgetTester tester) =>
        tester.getTopLeft(find.text('site end', findRichText: true)) +
        const Offset(8, 10);

    Future<void> settleBubble(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    Future<void> startWriting(WidgetTester tester) async {
      tester.state<RichTextEditorState>(find.byType(RichTextEditor)).focusEnd();
      await tester.pump();
    }

    testWidgets('tapped while writing shows its bubble with every action', (
      tester,
    ) async {
      final calls = PlatformCalls()..listen(tester);
      await pumpScreen(tester, note: editable);
      await startWriting(tester);

      await tester.tapAt(onLink(tester));
      await settleBubble(tester);

      expect(find.byType(LinkBubble), findsOneWidget);
      for (final action in ['Open', 'Copy', 'Edit', 'Remove']) {
        expect(barButton(action), findsOneWidget, reason: action);
      }
      expect(calls.haptics, ['HapticFeedbackType.selectionClick']);
    });

    testWidgets('tapped before writing shows its bubble and leaves the '
        'keyboard down', (tester) async {
      PlatformCalls().listen(tester);
      await pumpScreen(tester, note: editable);

      await tester.tapAt(onLink(tester));
      await settleBubble(tester);

      expect(find.byType(LinkBubble), findsOneWidget);
      expect(
        tester.state<RichTextEditorState>(find.byType(RichTextEditor)).hasFocus,
        isFalse,
      );
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('long-pressed while writing shows its bubble, not the stock '
        'link menu', (tester) async {
      final calls = PlatformCalls()..listen(tester);
      await pumpScreen(tester, note: editable);
      await startWriting(tester);

      await tester.longPressAt(onLink(tester));
      await settleBubble(tester);

      expect(find.byType(LinkBubble), findsOneWidget);
      expect(barButton('Edit'), findsOneWidget);
      expect(find.byIcon(Icons.language_sharp), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      expect(calls.haptics, ['HapticFeedbackType.selectionClick']);
      expect(calls.launched, isEmpty);
    });

    testWidgets('tapped in a note you can only view shows Open and Copy, '
        'and opens only from Open', (tester) async {
      final calls = PlatformCalls()..listen(tester);
      await pumpScreen(tester, note: viewOnly);

      await tester.tapAt(onLink(tester));
      await settleBubble(tester);

      expect(find.byType(LinkBubble), findsOneWidget);
      expect(barButton('Open'), findsOneWidget);
      expect(barButton('Copy'), findsOneWidget);
      expect(barButton('Edit'), findsNothing);
      expect(barButton('Remove'), findsNothing);
      expect(calls.launched, isEmpty);
      expect(calls.haptics, ['HapticFeedbackType.selectionClick']);

      await tester.tap(barButton('Open'));
      await tester.pump();

      expect(calls.launched, ['https://example.com']);
      expect(find.byType(LinkBubble), findsNothing);
    });

    testWidgets('long-pressed in a note you can only view shows its bubble', (
      tester,
    ) async {
      final calls = PlatformCalls()..listen(tester);
      await pumpScreen(tester, note: viewOnly);

      await tester.longPressAt(onLink(tester));
      await settleBubble(tester);

      expect(find.byType(LinkBubble), findsOneWidget);
      expect(barButton('Open'), findsOneWidget);
      expect(barButton('Edit'), findsNothing);
      expect(calls.launched, isEmpty);
      expect(calls.haptics, ['HapticFeedbackType.selectionClick']);
    });
  });
  group('Make a copy', () {
    const packing = Note(
      id: 'n1',
      title: 'Packing list',
      content: '{"ops":[{"insert":"Sunscreen\\n"}]}',
    );
    const copy = Note(
      id: 'c1',
      title: 'Packing list',
      content: '{"ops":[{"insert":"Sunscreen\\n"}]}',
    );

    GoRouter routerFor(Note note) => GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('Notes')),
          routes: [
            GoRoute(
              path: 'note/:id',
              pageBuilder: (_, state) {
                final extra = state.extra;
                final copied = extra is CopiedNote ? extra : null;
                final id = state.pathParameters['id']!;
                return MaterialPage(
                  key: ValueKey('note/$id'),
                  child: NoteEditScreen(
                    noteId: id,
                    note: copied?.copy ?? (id == note.id ? note : null),
                    copiedFromId: copied?.originalId,
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );

    String location(GoRouter router) =>
        router.routerDelegate.currentConfiguration.uri.toString();

    Future<GoRouter> open(WidgetTester tester, Note note) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final router = routerFor(note);
      when(() => notesRepo.getNote(any())).thenAnswer((_) async => null);
      await pumpScreen(tester, router: router);
      router.go(AppRoutes.note(note.id));
      await tester.pumpAndSettle();
      return router;
    }

    Future<void> makeCopy(WidgetTester tester) async {
      await tester.tap(barButton('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Make a copy'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('More offers Make a copy, also on a note shared for viewing', (
      tester,
    ) async {
      await open(tester, packing.copyWith(permission: NotePermission.viewer));

      await tester.tap(barButton('More'));
      await tester.pumpAndSettle();

      expect(find.text('Make a copy'), findsOneWidget);
    });

    testWidgets('a note with nothing in it has no Make a copy', (tester) async {
      await open(
        tester,
        const Note(id: 'n1', title: '', content: '{"ops":[]}'),
      );

      await tester.tap(barButton('More'));
      await tester.pumpAndSettle();

      expect(find.text('Version history'), findsOneWidget);
      expect(find.text('Make a copy'), findsNothing);
    });

    testWidgets('a note with only a file still has Make a copy', (
      tester,
    ) async {
      await open(
        tester,
        const Note(
          id: 'n1',
          title: '',
          content: '{"ops":[]}',
          attachmentCount: 1,
        ),
      );

      await tester.tap(barButton('More'));
      await tester.pumpAndSettle();

      expect(find.text('Make a copy'), findsOneWidget);
    });

    testWidgets('opens the copy in place of the note and offers Undo', (
      tester,
    ) async {
      when(() => notesRepo.copyNote('n1')).thenAnswer((_) async => copy);
      final router = await open(tester, packing);

      await makeCopy(tester);

      verify(() => notesRepo.copyNote('n1')).called(1);
      expect(location(router), AppRoutes.note('c1'));
      expect(find.text('Copy created'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);

      await tester.tap(barButton('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Notes'), findsOneWidget);
      await drainSnackbar(tester);
    });

    testWidgets('Undo deletes the copy and opens the note again', (
      tester,
    ) async {
      when(() => notesRepo.copyNote('n1')).thenAnswer((_) async => copy);
      when(() => notesRepo.deleteForever(any())).thenAnswer((_) async {});
      final router = await open(tester, packing);
      await makeCopy(tester);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      verify(() => notesRepo.deleteForever(['c1'])).called(1);
      expect(location(router), AppRoutes.note('n1'));
      verifyNever(
        () => notesRepo.updateNote(
          any(that: isA<Note>().having((note) => note.id, 'id', 'c1')),
        ),
      );
      await drainSnackbar(tester);
    });

    testWidgets('a copy that fails says so and stays on the note', (
      tester,
    ) async {
      when(() => notesRepo.copyNote('n1')).thenThrow(Exception('disk full'));
      final router = await open(tester, packing);

      await makeCopy(tester);

      expect(find.text('Couldn’t make a copy'), findsOneWidget);
      expect(location(router), AppRoutes.note('n1'));
      await drainSnackbar(tester);
    });
  });
  // iPhone Duo open: the status bar takes an 84 wide column on the right.
  testWidgets('the attachments scroll under a side inset and the words stay '
      'clear of it', (tester) async {
    tester.view
      ..physicalSize = const Size(951 * 3, 669 * 3)
      ..devicePixelRatio = 3
      ..padding = const FakeViewPadding(right: 84 * 3, bottom: 34 * 3);
    addTearDown(tester.view.reset);
    when(() => attachmentsRepo.watchAttachments(any())).thenAnswer(
      (_) => Stream.value(const [
        NoteAttachment(
          id: 'a1',
          noteId: 'n1',
          type: AttachmentType.audio,
          originalFilename: 'Tram.m4a',
          mimeType: 'audio/mp4',
          fileSize: 1000,
        ),
      ]),
    );
    await pumpScreen(
      tester,
      note: const Note(
        id: 'n1',
        title: 'Lisbon trip',
        content: '{"ops":[{"insert":"Tram 28\\n"}]}',
        attachmentCount: 1,
      ),
      isOnlyPage: true,
    );
    await tester.pumpAndSettle();

    final strip = tester.getRect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ListView && widget.scrollDirection == Axis.horizontal,
      ),
    );
    expect([strip.left, strip.right], [0, 951]);
    expect(tester.getRect(find.byType(AudioCard)).left, 16);
    expect(tester.getRect(find.byType(RichTextEditor)).right, 951 - 84 - 16);
    expect(tester.getRect(titleField).right, 951);
  });
}

class PlatformCalls {
  final haptics = <String>[];
  final copied = <String?>[];
  final launched = <String>[];

  static const _launcher = MethodChannel('plugins.flutter.io/url_launcher');

  void listen(WidgetTester tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      switch (call.method) {
        case 'HapticFeedback.vibrate':
          haptics.add(call.arguments as String);
        case 'Clipboard.setData':
          copied.add((call.arguments as Map)['text'] as String?);
      }
      return null;
    });
    messenger.setMockMethodCallHandler(_launcher, (call) async {
      if (call.method == 'launch') {
        launched.add((call.arguments as Map)['url'] as String);
      }
      return true;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      messenger.setMockMethodCallHandler(_launcher, null);
    });
  }
}

import 'dart:io';
import 'package:booktok/core/settings.dart';
import 'package:booktok/core/theme.dart';
import 'package:booktok/core/ui.dart';
import 'package:booktok/models/book.dart';
import 'package:booktok/screens/ai_sheets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:omni_ai/omni_ai.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
  });
  final book = Book(id: 'ai-completion', title: 'Reading together', format: BookFormat.epub, path: '');
  Widget app(Widget child) => MaterialApp(theme: buildTheme(Brightness.dark, Settings.i), home: child);

  testWidgets('chat without a key shows guidance, book context and no model in title', (tester) async {
    await tester.pumpWidget(app(AiChatScreen(book: book, passage: 'A selected passage')));
    expect(find.text('Companion'), findsOneWidget);
    expect(find.text('Add a key in Settings › AI'), findsOneWidget);
    expect(find.text('Reading together'), findsWidgets);
    expect(find.text('A selected passage'), findsNothing);
    await tester.tap(find.text('Book context'));
    await tester.pumpAndSettle();
    expect(find.text('A selected passage'), findsOneWidget);
  });

  testWidgets('confirmation uses full-width sheet and returns cancel/confirm', (tester) async {
    bool? result;
    await tester.pumpWidget(app(Scaffold(body: Builder(builder: (ctx) => TextButton(
      onPressed: () async => result = await ConfirmX.show(ctx, title: 'Remove item', message: 'This cannot be undone.'),
      child: const Text('Open confirm'))))));
    await tester.tap(find.text('Open confirm'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sheet_drag_handle')), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
    await tester.tap(find.text('Open confirm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  test('offline AI failures are readable and provider details stay private', () {
    expect(aiFailureMessage(const SocketException('sensitive-provider-detail')), contains('offline'));
    expect(aiFailureMessage(Exception('sensitive-provider-detail')), isNot(contains('sensitive-provider-detail')));
  });

  testWidgets('text prompts use sheets and preserve their initial value', (tester) async {
    String? result;
    await tester.pumpWidget(app(Scaffold(body: Builder(builder: (ctx) => TextButton(
      onPressed: () async => result = await PromptX.show(ctx, title: 'Rename', initial: 'Original'),
      child: const Text('Open prompt'))))));
    await tester.tap(find.text('Open prompt'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sheet_drag_handle')), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Changed');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(result, 'Changed');
  });

  testWidgets('chat recovers from offline errors without adding failed answers to context', (tester) async {
    final requests = <List<Message>>[];
    await tester.pumpWidget(app(AiChatScreen(book: book, reply: (messages) {
      requests.add(messages);
      return requests.length == 1
        ? Stream<String>.error(const SocketException('offline'))
        : Stream<String>.value('Ready to continue.');
    })));
    await tester.enterText(find.byType(TextField), 'First question');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(find.textContaining('You’re offline'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Try again');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(requests.last.map((m) => m.role), [Role.user, Role.user]);
    expect(find.text('Ready to continue.'), findsOneWidget);
  });
}

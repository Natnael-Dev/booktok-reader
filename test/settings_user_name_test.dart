import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:booktok/core/settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.i.load();
  });

  group('userName additive setting and greeting fallback', () {
    test('defaults to empty string', () {
      expect(Settings.i.userName, equals(''));
    });

    test('updates and trims userName', () {
      Settings.i.userName = '  Alice  ';
      expect(Settings.i.userName, equals('Alice'));
    });

    test('fallback greeting produces time-of-day greeting when userName is empty', () {
      Settings.i.userName = '';
      final morning = DateTime(2026, 11, 7, 9, 0);
      final afternoon = DateTime(2026, 11, 7, 14, 0);
      final evening = DateTime(2026, 11, 7, 20, 0);

      expect(Settings.i.greeting(morning), equals('Good morning'));
      expect(Settings.i.greeting(afternoon), equals('Good afternoon'));
      expect(Settings.i.greeting(evening), equals('Good evening'));
    });

    test('greeting appends userName when set', () {
      Settings.i.userName = 'Sara';
      final morning = DateTime(2026, 11, 7, 9, 0);
      final afternoon = DateTime(2026, 11, 7, 14, 0);
      final evening = DateTime(2026, 11, 7, 20, 0);

      expect(Settings.i.greeting(morning), equals('Good morning, Sara'));
      expect(Settings.i.greeting(afternoon), equals('Good afternoon, Sara'));
      expect(Settings.i.greeting(evening), equals('Good evening, Sara'));
    });

    test('exportJson and importJson round-trips userName cleanly', () {
      Settings.i.userName = 'BookWorm';
      final exported = Settings.i.exportJson();
      expect(exported['userName'], equals('BookWorm'));

      Settings.i.userName = '';
      expect(Settings.i.userName, equals(''));

      Settings.i.importJson(exported);
      expect(Settings.i.userName, equals('BookWorm'));
    });
  });
}

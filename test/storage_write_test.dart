import 'dart:io';

import 'package:booktok/services/storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('booktok_storage_write');
    Storage.data = dir;
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('saves of one file that overlap all finish, and the last one wins', () async {
    await Future.wait([for (var i = 0; i < 20; i++) Storage.writeJson('books', {'n': i})]);
    expect(await Storage.readJson('books'), {'n': 19});
    expect(dir.listSync().length, 1);
  });

  test('a failed save does not block the next one', () async {
    final clash = Directory('${dir.path}/books.json.tmp')..createSync();
    await expectLater(Storage.writeJson('books', {'n': 1}), throwsA(isA<FileSystemException>()));
    clash.deleteSync();
    await Storage.writeJson('books', {'n': 2});
    expect(await Storage.readJson('books'), {'n': 2});
  });
}

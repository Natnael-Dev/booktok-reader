import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('unit test suite contains no wall-clock benchmarks or timing assertions', () {
    final testDir = Directory('test');
    expect(testDir.existsSync(), isTrue);

    final forbiddenPatterns = [
      RegExp(['Stop', 'watch'].join('')),
      RegExp(['elapsed', 'Milliseconds'].join('')),
    ];

    final violations = <String>[];

    for (final entity in testDir.listSync(recursive: true)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        if (entity.path.endsWith('benchmark_guard_test.dart')) continue;

        final content = entity.readAsStringSync();
        for (final pattern in forbiddenPatterns) {
          if (pattern.hasMatch(content)) {
            violations.add('${entity.path}: matched pattern ${pattern.pattern}');
          }
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'Wall-clock benchmarks found in unit test suite. See test/README.md.',
    );
  });
}

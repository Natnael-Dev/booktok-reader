import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Matches common UTF-8-as-Latin-1/CP1252 mojibake sequences such as
/// `Â·` (`\u00C2\u00B7`), `â€”` (`\u00E2\u20AC\u2014`), `â€¦` (`\u00E2\u20AC\u2026`),
/// and `â€™` (`\u00E2\u20AC\u2122`), without false-positiving on legitimate
/// standalone `€`, `â`, `Â`, or accented characters.
final RegExp mojibakePattern = RegExp(r'\u00C2[\u0080-\u00BF]|\u00E2\u20AC');

const Set<String> _binaryExtensions = {
  '.png',
  '.jpg',
  '.jpeg',
  '.webp',
  '.gif',
  '.ico',
  '.ttf',
  '.otf',
  '.woff',
  '.woff2',
  '.pdf',
  '.epub',
  '.mp3',
  '.m4a',
  '.ogg',
  '.wav',
  '.zip',
  '.gz',
  '.db',
  '.sqlite',
  '.so',
  '.dll',
  '.exe',
};

bool _isBinaryFile(File file, List<int> bytes) {
  final lower = file.path.toLowerCase();
  for (final ext in _binaryExtensions) {
    if (lower.endsWith(ext)) return true;
  }
  final sampleLen = bytes.length < 1024 ? bytes.length : 1024;
  for (var i = 0; i < sampleLen; i++) {
    if (bytes[i] == 0) return true;
  }
  return false;
}

/// Guard test against UTF-8 encoding regressions / mojibake (e.g., Â· or â€¦ or â€”).
///
/// The allowlist must stay empty.
void main() {
  test('encoding guard pattern: matches real mojibake sequences and allows valid Unicode', () {
    // Valid standalone symbols and accented words must NOT match
    expect(mojibakePattern.hasMatch('Price: 12€'), isFalse);
    expect(mojibakePattern.hasMatch('château'), isFalse);
    expect(mojibakePattern.hasMatch('Âge'), isFalse);
    expect(mojibakePattern.hasMatch('café · résumé — naïve…'), isFalse);
    expect(mojibakePattern.hasMatch('€ â Â é ü ñ ç'), isFalse);

    // Real mojibake sequences MUST match
    expect(mojibakePattern.hasMatch('12m \u00C2\u00B7 4 pages'), isTrue);
    expect(mojibakePattern.hasMatch('Hello \u00E2\u20AC\u2014 world'), isTrue);
    expect(mojibakePattern.hasMatch('Loading\u00E2\u20AC\u2026'), isTrue);
    expect(mojibakePattern.hasMatch('don\u00E2\u20AC\u2122t'), isTrue);
    expect(mojibakePattern.hasMatch('90\u00C2\u00B0'), isTrue);
  });

  test('encoding guard: no unexpected mojibake sequences in text files under lib/', () {
    const Map<String, String> allowlist = {
    };

    final libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue, reason: 'lib directory must exist');

    final files = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .toList();

    final actualHits = <String>[];

    for (final file in files) {
      final bytes = file.readAsBytesSync();
      if (_isBinaryFile(file, bytes)) continue;

      final normalizedPath = file.path.replaceAll(r'\', '/');
      final content = utf8.decode(bytes);
      final lines = const LineSplitter().convert(content);

      for (var i = 0; i < lines.length; i++) {
        final lineNum = i + 1;
        final line = lines[i];

        if (mojibakePattern.hasMatch(line)) {
          final hitKey = '$normalizedPath:$lineNum';
          actualHits.add(hitKey);

          expect(
            allowlist.containsKey(hitKey),
            isTrue,
            reason: 'Unexpected mojibake found at $hitKey: "$line". '
                'If this is an intentional legacy hit, allowlist it with the reason.',
          );
        }
      }
    }

    // Verify all allowlist entries still match (no stale entries)
    for (final expectedKey in allowlist.keys) {
      expect(
        actualHits,
        contains(expectedKey),
        reason: 'Allowlist entry $expectedKey (${allowlist[expectedKey]}) did not match any file. '
            'Remove it from allowlist if fixed.',
      );
    }

    expect(
      allowlist.length,
      equals(0),
      reason: 'Allowlist must be empty: every mojibake exception has been removed',
    );
  });
}

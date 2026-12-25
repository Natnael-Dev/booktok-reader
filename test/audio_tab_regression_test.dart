import 'package:flutter_test/flutter_test.dart';
import 'package:booktok/models/audiobook.dart';
import 'package:booktok/services/downloads.dart';

void main() {
  group('Audio Tab Regression Tests', () {
    test('Audiobook persists position, trackIndex and speed across serialization', () {
      final book = Audiobook(
        id: 'audio-test-1',
        title: 'Frankenstein',
        author: 'Mary Shelley',
        tracks: [
          AudioTrack(title: 'Chapter 1', path: '/audio/1.mp3', ms: 120000),
          AudioTrack(title: 'Chapter 2', path: '/audio/2.mp3', ms: 180000),
        ],
        trackIndex: 1,
        positionMs: 60000,
        speed: 1.25,
      );

      final json = book.toJson();
      expect(json['trackIndex'], 1);
      expect(json['positionMs'], 60000);
      expect(json['speed'], 1.25);

      final restored = Audiobook.fromJson(json);
      expect(restored.id, 'audio-test-1');
      expect(restored.trackIndex, 1);
      expect(restored.positionMs, 60000);
      expect(restored.speed, 1.25);
      expect(restored.tracks.length, 2);
    });

    test('AudioTrack remote and downloaded predicates function correctly', () {
      final remoteTrack = AudioTrack(title: 'Stream', path: 'https://archive.org/stream.mp3');
      expect(remoteTrack.remote, isTrue);
      expect(remoteTrack.downloaded, isFalse);

      final localTrack = AudioTrack(title: 'Local', path: '/storage/local.mp3');
      expect(localTrack.remote, isFalse);
      expect(localTrack.downloaded, isFalse);

      final downloadedTrack = AudioTrack(title: 'Downloaded', path: '/storage/cached.mp3', url: 'https://archive.org/file.mp3');
      expect(downloadedTrack.remote, isFalse);
      expect(downloadedTrack.downloaded, isTrue);
    });

    test('Downloads service instantiates and exposes progress and labels', () {
      final d = Downloads.i;
      expect(d.progress, isNotNull);
      expect(d.progress, isEmpty);
      expect(d.labels, isNotNull);
      expect(d.labels, isEmpty);
    });
  });
}

import 'package:booktok/models/audiobook.dart';
import 'package:booktok/services/audio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('opening a legacy now-playing state with source radio is discarded without error', () async {
    final legacyRadio = Audiobook(
      id: 'radio_station_1',
      title: 'Legacy Radio Station',
      tracks: [AudioTrack(title: 'Live Stream', path: 'https://stream.example.com/live')],
      source: 'radio',
      sourceKey: 'legacy_station_1',
    );

    await Player.i.open(legacyRadio, play: false);

    expect(Player.i.book, isNull);
  });
}

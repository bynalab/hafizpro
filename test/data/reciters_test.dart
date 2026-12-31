import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/data/reciters.dart';
import 'package:hafiz_test/services/tarteel_audio_resolver.dart';

void main() {
  test('every reciter has audio', () {
    final silent = [
      for (final reciter in reciters)
        if (TarteelAudioResolver.modeFor(reciter.identifier) ==
            TarteelMode.none)
          reciter.englishName,
    ];

    expect(silent, isEmpty);
  });
}

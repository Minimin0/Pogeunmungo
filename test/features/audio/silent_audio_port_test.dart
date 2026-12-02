import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/features/audio/data/silent_audio_port.dart';

void main() {
  test('unlicensed audio cannot be reported as playable', () async {
    const port = SilentAudioPort();
    expect(port.playing, isFalse);
    await expectLater(port.load('unapproved', loop: true), throwsStateError);
    await expectLater(port.play(), throwsStateError);
  });
}

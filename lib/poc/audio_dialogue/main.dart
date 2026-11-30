import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';

import '../audio/audio_coordinator.dart';
import '../audio/just_audio_port.dart';
import '../librarian/dialogue_controller.dart';
import '../librarian/dialogue_machine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final session = await AudioSession.instance;
  await session.configure(const AudioSessionConfiguration.music());
  runApp(MaterialApp(home: AudioDialoguePocPage(session: session)));
}

class AudioDialoguePocPage extends StatefulWidget {
  const AudioDialoguePocPage({super.key, required this.session});

  final AudioSession session;

  @override
  State<AudioDialoguePocPage> createState() => _AudioDialoguePocPageState();
}

class _AudioDialoguePocPageState extends State<AudioDialoguePocPage>
    with WidgetsBindingObserver {
  late final AudioCoordinator audio;
  late final DialogueController dialogue;
  StreamSubscription<AudioInterruptionEvent>? interruptions;
  StreamSubscription<void>? noisy;
  Timer? restTimer;
  String status = 'Ready. Audio output requires listening verification.';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    audio = AudioCoordinator({
      for (final channel in AudioChannel.values) channel: JustAudioPort(),
    });
    dialogue = DialogueController(
      playSpeech: () =>
          audio.playEffect(AudioChannel.voice, 'assets/poc/audio/speech.wav'),
      stopSpeech: () => audio.stop(AudioChannel.voice),
      playPage: () =>
          audio.playEffect(AudioChannel.effects, 'assets/poc/audio/page.wav'),
    );
    interruptions = widget.session.interruptionEventStream.listen((event) {
      if (event.begin) _perform('Interrupted; paused', audio.pauseAll);
    });
    noisy = widget.session.becomingNoisyEventStream.listen((_) {
      _perform('Output changed; paused', audio.pauseAll);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _perform('App inactive; paused', audio.pauseAll);
    }
  }

  Future<void> _perform(String message, Future<void> Function() action) async {
    try {
      await action();
      if (mounted) setState(() => status = message);
    } catch (error) {
      if (mounted) setState(() => status = 'Audio error: ${error.runtimeType}');
    }
  }

  void _startRestTimer() {
    restTimer?.cancel();
    restTimer = Timer(const Duration(seconds: 10), () {
      _perform('Rest timer ended; layers paused', () async {
        await Future.wait([
          audio.fade(AudioChannel.music, 0, const Duration(milliseconds: 500)),
          audio.fade(AudioChannel.nature, 0, const Duration(milliseconds: 500)),
        ]);
        await audio.pauseAll();
      });
    });
    setState(() => status = 'Rest timer: 10 seconds');
  }

  @override
  void dispose() {
    restTimer?.cancel();
    interruptions?.cancel();
    noisy?.cancel();
    dialogue.dispose();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(audio.dispose());
    super.dispose();
  }

  Widget _button(String label, VoidCallback onPressed) => Padding(
    padding: const EdgeInsets.only(right: 8, bottom: 8),
    child: OutlinedButton(onPressed: onPressed, child: Text(label)),
  );

  Widget _volume(AudioChannel channel) => Row(
    children: [
      SizedBox(width: 65, child: Text(channel.name)),
      Expanded(
        child: Slider(
          value: audio.volumeOf(channel),
          onChanged: (value) {
            setState(() {});
            _perform(
              'Volume: ${channel.name}',
              () => audio.setVolume(channel, value),
            );
          },
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Audio + Librarian POC')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(status, key: const Key('audioStatus')),
          const SizedBox(height: 12),
          Wrap(
            children: [
              _button(
                'Start music + nature',
                () => _perform('Two layers playing', () async {
                  await Future.wait([
                    audio.playLoop(
                      AudioChannel.music,
                      'assets/poc/audio/music.wav',
                    ),
                    audio.playLoop(
                      AudioChannel.nature,
                      'assets/poc/audio/nature.wav',
                    ),
                  ]);
                  if (!audio.playing(AudioChannel.music) ||
                      !audio.playing(AudioChannel.nature)) {
                    throw StateError('Both audio layers did not start');
                  }
                }),
              ),
              _button('Pause', () => _perform('Paused', audio.pauseAll)),
              _button('Resume', () => _perform('Resumed', audio.resumeLoops)),
              _button(audio.muted ? 'Unmute' : 'Mute', () {
                final next = !audio.muted;
                _perform('Mute: $next', () => audio.setMuted(next));
                dialogue.setMuted(next);
                setState(() {});
              }),
              _button(
                'Fade out',
                () => _perform('Faded out', () async {
                  await Future.wait([
                    audio.fade(
                      AudioChannel.music,
                      0,
                      const Duration(seconds: 1),
                    ),
                    audio.fade(
                      AudioChannel.nature,
                      0,
                      const Duration(seconds: 1),
                    ),
                  ]);
                }),
              ),
              _button(
                'Page SFX',
                () => _perform(
                  'Page effect requested',
                  () => audio.playEffect(
                    AudioChannel.effects,
                    'assets/poc/audio/page.wav',
                  ),
                ),
              ),
              _button('Rest timer', _startRestTimer),
            ],
          ),
          _volume(AudioChannel.music),
          _volume(AudioChannel.nature),
          _volume(AudioChannel.effects),
          _volume(AudioChannel.voice),
          const Divider(),
          AnimatedBuilder(
            animation: dialogue,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(radius: 26, child: Text('몽')),
                Text('Expression: ${dialogue.state.name}'),
                const SizedBox(height: 12),
                Text(dialogue.visibleText, key: const Key('dialogueText')),
                const SizedBox(height: 12),
                Wrap(
                  children: [
                    _button('Skip text', dialogue.skip),
                    _button(
                      'Next',
                      () => dialogue.choose(_nextChoice(dialogue.state)),
                    ),
                    _button(
                      'Another book',
                      () => dialogue.choose(DialogueChoice.anotherBook),
                    ),
                    _button(
                      'Safety guidance',
                      () => dialogue.choose(DialogueChoice.safetyHelp),
                    ),
                    _button(
                      'Close dialogue',
                      () => dialogue.choose(DialogueChoice.close),
                    ),
                    _button(
                      dialogue.reducedMotion ? 'Motion on' : 'Reduce motion',
                      () => dialogue.setReducedMotion(!dialogue.reducedMotion),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  DialogueChoice _nextChoice(DialogueState state) => switch (state) {
    DialogueState.greeting => DialogueChoice.begin,
    DialogueState.purposeSelection => DialogueChoice.talk,
    DialogueState.emotionInput => DialogueChoice.tired,
    DialogueState.clarification ||
    DialogueState.retry => DialogueChoice.continueToBook,
    DialogueState.recommendation => DialogueChoice.accept,
    _ => DialogueChoice.close,
  };
}

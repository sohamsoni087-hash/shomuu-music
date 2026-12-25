import 'dart:math';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'main.dart';

Widget current(Widget Function(MediaItem) build) => StreamBuilder(
    stream: player.sequenceStateStream,
    builder: (_, __) {
      final tag = player.sequenceState?.currentSource?.tag;
      return tag is MediaItem ? build(tag) : const SizedBox.shrink();
    });

Widget playButton(double size) => StreamBuilder(
    stream: player.playerStateStream,
    builder: (_, __) => IconButton.filled(
        iconSize: size,
        tooltip: player.playing ? 'Pause' : 'Play',
        onPressed: () => player.playing ? player.pause() : player.play(),
        icon: Icon(player.playing ? Icons.pause : Icons.play_arrow)));

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});
  @override
  Widget build(BuildContext context) => current((m) => ListTile(
      title: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(m.artist ?? ''),
      trailing: playButton(24),
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const NowPlaying()))));
}

class NowPlaying extends StatefulWidget {
  const NowPlaying({super.key});
  @override
  State<NowPlaying> createState() => _NowPlayingState();
}

class _NowPlayingState extends State<NowPlaying>
    with SingleTickerProviderStateMixin {
  late final spin =
      AnimationController(vsync: this, duration: const Duration(seconds: 12));
  late final sub = player.playingStream.listen((_) => sync());

  void sync() {
    if (!mounted) return;
    player.playing && !MediaQuery.of(context).disableAnimations
        ? spin.repeat()
        : spin.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    sub;
    sync();
  }

  @override
  void dispose() {
    sub.cancel();
    spin.dispose();
    super.dispose();
  }

  String time(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => DecoratedBox(
      decoration: const BoxDecoration(color: Color(0xFF0A0B24)),
      child: Scaffold(
          appBar: AppBar(backgroundColor: Colors.transparent),
          body: current((m) => Center(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(children: [
                    AnimatedBuilder(
                        animation: spin,
                        builder: (_, child) => Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.001)
                              ..rotateX(-0.25)
                              ..rotateZ(spin.value * 2 * pi),
                            child: child),
                        child: Container(
                            width: 240,
                            height: 240,
                            decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: SweepGradient(colors: [
                                  Color(0xFF7B5CFF),
                                  Color(0xFF2979FF),
                                  Color(0xFF00E5FF),
                                  Color(0xFF7B5CFF)
                                ]),
                                boxShadow: [
                                  BoxShadow(
                                      color: Color(0x667B5CFF), blurRadius: 50)
                                ]),
                            child: const Icon(Icons.music_note, size: 90))),
                    const SizedBox(height: 32),
                    Text(m.title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall),
                    Text('${m.artist}, ${m.album}'),
                    StreamBuilder(
                        stream: player.positionStream,
                        builder: (_, __) {
                          final total = player.duration ?? Duration.zero;
                          final pos = player.position;
                          final max = total.inMilliseconds.toDouble();
                          return Column(children: [
                            Slider(
                                max: max,
                                value: pos.inMilliseconds
                                    .toDouble()
                                    .clamp(0, max),
                                onChanged: (v) => player.seek(
                                    Duration(milliseconds: v.round()))),
                            Text('${time(pos)} / ${time(total)}'),
                          ]);
                        }),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      StreamBuilder(
                          stream: player.shuffleModeEnabledStream,
                          builder: (_, __) => IconButton(
                              tooltip: 'Shuffle',
                              isSelected: player.shuffleModeEnabled,
                              icon: const Icon(Icons.shuffle),
                              onPressed: () async {
                                final on = !player.shuffleModeEnabled;
                                if (on) await player.shuffle();
                                await player.setShuffleModeEnabled(on);
                              })),
                      IconButton(
                          tooltip: 'Previous',
                          icon: const Icon(Icons.skip_previous),
                          onPressed: player.seekToPrevious),
                      playButton(40),
                      IconButton(
                          tooltip: 'Next',
                          icon: const Icon(Icons.skip_next),
                          onPressed: player.seekToNext),
                      StreamBuilder(
                          stream: player.loopModeStream,
                          builder: (_, __) => IconButton(
                              tooltip: 'Repeat',
                              isSelected: player.loopMode != LoopMode.off,
                              icon: Icon(player.loopMode == LoopMode.one
                                  ? Icons.repeat_one
                                  : Icons.repeat),
                              onPressed: () => player.setLoopMode(LoopMode
                                  .values[(player.loopMode.index + 1) % 3]))),
                    ]),
                    for (final c in [
                      ('Volume', player.volumeStream, () => player.volume,
                          player.setVolume, 0.0, 1.0),
                      ('Speed', player.speedStream, () => player.speed,
                          player.setSpeed, 0.5, 2.0),
                    ])
                      StreamBuilder(
                          stream: c.$2,
                          builder: (_, __) => Row(children: [
                                SizedBox(width: 60, child: Text(c.$1)),
                                Expanded(
                                    child: Slider(
                                        min: c.$5,
                                        max: c.$6,
                                        value: c.$3(),
                                        onChanged: c.$4))
                              ])),
                  ]))))));
}

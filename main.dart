import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'library.dart';
import 'now_playing.dart';

final library = Library();
late final AudioPlayer player;
final messenger = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  JustAudioMediaKit.ensureInitialized();
  if (Platform.isAndroid) {
    await JustAudioBackground.init(
        androidNotificationChannelId: 'com.shom.music.playback',
        androidNotificationChannelName: 'Playback',
        androidNotificationOngoing: true);
  }
  player = AudioPlayer();
  await library.load();
  runApp(MaterialApp(
    title: 'SHOM MUSIC',
    debugShowCheckedModeBanner: false,
    scaffoldMessengerKey: messenger,
    theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF7B5CFF),
            brightness: Brightness.dark),
        scaffoldBackgroundColor: Colors.transparent),
    builder: (_, child) => DecoratedBox(
        decoration: const BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2A1466), Color(0xFF060A1F), Colors.black])),
        child: child),
    home: const Home(),
  ));
}

void say(String text) =>
    messenger.currentState?.showSnackBar(SnackBar(content: Text(text)));

Future<void> play(List<Track> queue, int index) async {
  try {
    await player.setAudioSource(
        ConcatenatingAudioSource(children: [
          for (final t in queue)
            AudioSource.file(t.path,
                tag: MediaItem(
                    id: t.path,
                    title: t.title,
                    artist: t.artist,
                    album: t.album))
        ]),
        initialIndex: index);
    player.play();
  } catch (_) {
    say('Could not play this file. Its format may be unsupported.');
  }
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  String query = '';

  Future<void> add() async {
    try {
      final failed = await library.import();
      if (failed > 0) say('$failed file(s) could not be imported.');
    } catch (_) {
      say('Import failed. Check file access and free storage.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: const Text('SHOM MUSIC'),
            backgroundColor: Colors.transparent),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: add,
            icon: const Icon(Icons.add),
            label: const Text('Add music')),
        body: Column(children: [
          Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                  onChanged: (v) => setState(() => query = v.toLowerCase()),
                  decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search your songs, artists, albums'))),
          Expanded(
              child: ListenableBuilder(
                  listenable: library,
                  builder: (_, __) {
                    final list = library.tracks
                        .where((t) =>
                            (tab == 0 || t.favorite) &&
                            '${t.title} ${t.artist} ${t.album}'
                                .toLowerCase()
                                .contains(query))
                        .toList();
                    if (list.isEmpty) {
                      return const Center(child: Text('No songs here yet'));
                    }
                    return ListView.builder(
                        padding: const EdgeInsets.only(bottom: 90),
                        itemCount: list.length,
                        itemBuilder: (_, i) {
                          final t = list[i];
                          return Card(
                              color: Colors.white10,
                              child: ListTile(
                                title: Text(t.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                                subtitle: Text('${t.artist}, ${t.album}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                                onTap: () => play(list, i),
                                onLongPress: () async {
                                  await player.stop();
                                  await library.remove(t);
                                  say('Removed ${t.title}');
                                },
                                trailing: IconButton(
                                    tooltip: 'Favorite',
                                    icon: Icon(t.favorite
                                        ? Icons.favorite
                                        : Icons.favorite_border),
                                    onPressed: () =>
                                        library.toggleFavorite(t)),
                              ));
                        });
                  }))
        ]),
        bottomNavigationBar: ClipRect(
            child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const MiniPlayer(),
                  NavigationBar(
                      backgroundColor: Colors.white10,
                      selectedIndex: tab,
                      onDestinationSelected: (i) => setState(() => tab = i),
                      destinations: const [
                        NavigationDestination(
                            icon: Icon(Icons.library_music), label: 'Library'),
                        NavigationDestination(
                            icon: Icon(Icons.favorite), label: 'Favorites'),
                      ])
                ]))),
      );
}

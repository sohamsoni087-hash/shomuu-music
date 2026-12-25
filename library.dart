import 'dart:convert';
import 'dart:io';
import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Track {
  Track(this.path, this.title, this.artist, this.album, [this.favorite = false]);
  final String path, title, artist, album;
  bool favorite;
  Map<String, dynamic> toJson() =>
      {'p': path, 't': title, 'a': artist, 'l': album, 'f': favorite};
  factory Track.fromJson(Map<String, dynamic> j) =>
      Track(j['p'], j['t'], j['a'], j['l'], j['f']);
}

class Library extends ChangeNotifier {
  final tracks = <Track>[];

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    for (final s in prefs.getStringList('tracks') ?? <String>[]) {
      final t = Track.fromJson(jsonDecode(s));
      if (File(t.path).existsSync()) tracks.add(t);
    }
    notifyListeners();
  }

  Future<void> _save() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        'tracks', [for (final t in tracks) jsonEncode(t.toJson())]);
  }

  /// Copies picked files into app storage. Returns how many failed.
  Future<int> import() async {
    final picked = await FilePicker.platform
        .pickFiles(type: FileType.audio, allowMultiple: true);
    if (picked == null) return 0;
    final dir = Directory(
        '${(await getApplicationSupportDirectory()).path}/music');
    await dir.create(recursive: true);
    var failed = 0;
    for (final f in picked.files) {
      try {
        final dest = '${dir.path}/${f.name}';
        if (tracks.any((t) => t.path == dest)) continue;
        await File(f.path!).copy(dest);
        String? title, artist, album;
        try {
          final m = readMetadata(File(dest), getImage: false);
          title = m.title;
          artist = m.artist;
          album = m.album;
        } catch (_) {} // Missing or unreadable tags: use fallbacks.
        String or(String? v, String d) =>
            v == null || v.trim().isEmpty ? d : v;
        tracks.add(Track(
            dest,
            or(title, f.name.replaceAll(RegExp(r'\.[^.]+$'), '')),
            or(artist, 'Unknown artist'),
            or(album, 'Unknown album')));
      } catch (_) {
        failed++;
      }
    }
    await _save();
    return failed;
  }

  Future<void> toggleFavorite(Track t) {
    t.favorite = !t.favorite;
    return _save();
  }

  Future<void> remove(Track t) async {
    tracks.remove(t);
    await _save();
    try {
      await File(t.path).delete();
    } catch (_) {}
  }
}

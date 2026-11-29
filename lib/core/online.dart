import 'dart:convert';
import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'providers.dart';

class OnlineTrack {
  final String id, title, artist, streamUrl;
  final String? art;
  final int seconds;
  final bool downloadable;
  OnlineTrack(this.id, this.title, this.artist, this.streamUrl, this.art, this.seconds, this.downloadable);
  MediaItem toItem() => MediaItem(
      id: streamUrl, title: title, artist: artist, duration: Duration(seconds: seconds),
      artUri: art == null ? null : Uri.parse(art!), extras: {'art': art});
}

class DlTrack {
  final String id, title, artist, path;
  final String? art;
  DlTrack(this.id, this.title, this.artist, this.art, this.path);
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'artist': artist, 'art': art, 'path': path};
  factory DlTrack.fromJson(Map<String, dynamic> j) => DlTrack(j['id'], j['title'], j['artist'], j['art'], j['path']);
  MediaItem toItem() => MediaItem(
      id: Uri.file(path).toString(), title: title, artist: artist,
      artUri: art == null ? null : Uri.parse(art!), extras: {'art': art});
}

/// Audius = free, legal catalog with full-length streaming. Swap/add Jamendo later.
class OnlineApi {
  static const _base = 'https://api.audius.co/v1';
  static const _app = 'app_name=AuraPlay';

  static Future<List<OnlineTrack>> search(String q) async {
    final r = await http.get(Uri.parse('$_base/tracks/search?query=${Uri.encodeQueryComponent(q)}&limit=25&$_app'))
        .timeout(const Duration(seconds: 12));
    if (r.statusCode != 200) throw Exception('Server ${r.statusCode}');
    final data = (jsonDecode(r.body)['data'] as List?) ?? [];
    return [
      for (final t in data)
        if (t['is_streamable'] != false)
          OnlineTrack(
            '${t['id']}', '${t['title']}', '${t['user']?['name'] ?? 'Unknown'}',
            '$_base/tracks/${t['id']}/stream?$_app',
            (t['artwork']?['480x480'] ?? t['artwork']?['150x150']) as String?,
            (t['duration'] ?? 0) as int,
            t['access']?['download'] == true || t['is_downloadable'] == true,
          )
    ];
  }

  /// Typo-tolerant search: retries with fragments, then ranks by fuzzy similarity.
  static Future<List<OnlineTrack>> smartSearch(String q) async {
    final out = <String, OnlineTrack>{};
    Future<void> run(String s) async {
      for (final t in await search(s)) { out.putIfAbsent(t.id, () => t); }
    }
    await run(q);
    if (out.length < 6) {
      for (final tok in q.split(' ').where((e) => e.length > 2)) { await run(tok); }
      if (q.length > 4) await run(q.substring(0, q.length - 1));
    }
    final list = out.values.toList();
    list.sort((a, b) => _score(q, b).compareTo(_score(q, a)));
    return list;
  }

  static String _n(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\u0980-\u09FF ]'), '');
  static Set<String> _tri(String s) { s = '  $s '; return {for (var i = 0; i < s.length - 2; i++) s.substring(i, i + 3)}; }
  static double _jac(String a, String b) {
    final x = _tri(a), y = _tri(b);
    return x.intersection(y).length / x.union(y).length;
  }
  static double _score(String q, OnlineTrack t) {
    q = _n(q);
    double best = 0;
    for (final f in [_n(t.title), _n('${t.title} ${t.artist}'), _n(t.artist)]) {
      final s = f.contains(q) ? 1 + q.length / (f.length + 1) : _jac(q, f);
      if (s > best) best = s;
    }
    return best;
  }
}

class DownloadsNotifier extends Notifier<List<DlTrack>> {
  @override
  List<DlTrack> build() {
    final raw = ref.read(prefsProvider).getStringList('dl') ?? [];
    return [for (final e in raw) DlTrack.fromJson(jsonDecode(e))];
  }

  Future<void> download(OnlineTrack t) async {
    final prog = ref.read(dlProgressProvider.notifier);
    prog.update((m) => {...m, t.id: 0.0});
    try {
      final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/downloads')..createSync(recursive: true);
      final file = File('${dir.path}/${t.id}.mp3');
      final res = await http.Client().send(http.Request('GET', Uri.parse(t.streamUrl)));
      final total = res.contentLength ?? 0;
      var got = 0;
      final sink = file.openWrite();
      await for (final c in res.stream) {
        sink.add(c);
        got += c.length;
        if (total > 0) prog.update((m) => {...m, t.id: got / total});
      }
      await sink.close();
      state = [...state, DlTrack(t.id, t.title, t.artist, t.art, file.path)];
      await ref.read(prefsProvider).setStringList('dl', [for (final d in state) jsonEncode(d.toJson())]);
    } finally {
      prog.update((m) => {...m}..remove(t.id));
    }
  }
}

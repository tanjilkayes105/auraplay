import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'audio_handler.dart';
import 'online.dart';

final prefsProvider = Provider<SharedPreferences>((_) => throw UnimplementedError());
final handlerProvider = Provider<AuraHandler>((_) => throw UnimplementedError());
final mediaItemProvider = StreamProvider<MediaItem?>((r) => r.watch(handlerProvider).mediaItem);
final playbackProvider = StreamProvider<PlaybackState>((r) => r.watch(handlerProvider).playbackState);

final songsProvider = FutureProvider<List<SongModel>>((ref) async {
  final q = OnAudioQuery();
  if (!await q.permissionsStatus() && !await q.permissionsRequest()) return [];
  final all = await q.querySongs(
      sortType: SongSortType.TITLE, uriType: UriType.EXTERNAL, ignoreCase: true);
  const ok = {'mp3', 'wav', 'flac', 'm4a'};
  return all.where((s) => ok.contains(s.fileExtension.toLowerCase())).toList();
});

/// Saved customization value (survives app restarts).
class IntPref extends Notifier<int> {
  final String key;
  IntPref(this.key);
  @override
  int build() => ref.read(prefsProvider).getInt(key) ?? 0;
  void set(int v) { state = v; ref.read(prefsProvider).setInt(key, v); }
}
final themeIndexProvider = NotifierProvider<IntPref, int>(() => IntPref('theme'));
final wallpaperIndexProvider = NotifierProvider<IntPref, int>(() => IntPref('wallpaper'));
final glowIndexProvider = NotifierProvider<IntPref, int>(() => IntPref('glow'));
final progressStyleProvider = NotifierProvider<IntPref, int>(() => IntPref('bar'));

final favoritesProvider = StateProvider<Set<int>>((_) => {});
final playlistsProvider = StateProvider<Map<String, List<int>>>((_) => {});
final downloadsProvider = NotifierProvider<DownloadsNotifier, List<DlTrack>>(DownloadsNotifier.new);
final dlProgressProvider = StateProvider<Map<String, double>>((_) => {});

Color themeAccent(int i) => HSLColor.fromAHSL(1, (i * 3.6) % 360, .72, .58).toColor();
List<Color> wallpaper(int i) => [
      HSLColor.fromAHSL(1, (i * 7.0) % 360, .55, .20).toColor(),
      HSLColor.fromAHSL(1, (i * 7.0 + 70) % 360, .6, .07).toColor(),
    ];

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/providers.dart';
import 'glass.dart';
import 'home.dart';
import 'search.dart';

class PlaylistScreen extends ConsumerWidget {
  const PlaylistScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(playlistsProvider);
    final favs = ref.watch(favoritesProvider);
    final auto = {'Favorites': favs.toList(), 'Recently Played': <int>[], 'Most Played': <int>[], 'Downloaded': ref.watch(downloadsProvider).map((e) => 0).toList()};
    Widget tile(String name, List<int> ids, {bool custom = false}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Jelly(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _Detail(name))),
            child: Glass(child: Row(children: [
              const Icon(Icons.queue_music_rounded, size: 32), const SizedBox(width: 14),
              Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700))),
              Text('${ids.length}'),
              if (custom) PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'delete') ref.read(playlistsProvider.notifier).update((m) => {...m}..remove(name));
                  if (v == 'rename') _ask(context, (n) => ref.read(playlistsProvider.notifier).update((m) {
                        final c = {...m}; final v = c.remove(name)!; c[n] = v; return c; }));
                },
                itemBuilder: (_) => const [PopupMenuItem(value: 'rename', child: Text('Rename')), PopupMenuItem(value: 'delete', child: Text('Delete'))]),
            ])),
          ),
        );
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 170), children: [
      Row(children: [
        const Expanded(child: Text('Your library', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800))),
        IconButton.filled(icon: const Icon(Icons.add), onPressed: () => _ask(context,
            (n) => ref.read(playlistsProvider.notifier).update((m) => {...m, n: []}))),
      ]),
      const SizedBox(height: 12),
      for (final e in auto.entries) tile(e.key, e.value),
      for (final e in lists.entries) tile(e.key, e.value, custom: true),
    ]);
  }

  void _ask(BuildContext ctx, void Function(String) done) {
    final c = TextEditingController();
    showDialog(context: ctx, builder: (_) => AlertDialog(
        title: const Text('Playlist name'), content: TextField(controller: c, autofocus: true),
        actions: [TextButton(onPressed: () { if (c.text.trim().isNotEmpty) done(c.text.trim()); Navigator.pop(ctx); }, child: const Text('Save'))]));
  }
}

class _Detail extends ConsumerWidget {
  final String name;
  const _Detail(this.name);
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (name == 'Downloaded') return const DownloadedPage();
    final ids = name == 'Favorites' ? ref.watch(favoritesProvider).toList() : ref.watch(playlistsProvider)[name] ?? [];
    final all = ref.watch(songsProvider).value ?? [];
    final list = all.where((s) => ids.contains(s.id)).toList();
    return Container(
      decoration: BoxDecoration(gradient: LinearGradient(colors: wallpaper(ref.watch(wallpaperIndexProvider)))),
      child: Scaffold(appBar: AppBar(title: Text(name), backgroundColor: Colors.transparent),
          body: ListView.builder(padding: const EdgeInsets.all(16), itemCount: list.length,
              itemBuilder: (_, i) => SongTile(list[i], list, i))),
    );
  }
}

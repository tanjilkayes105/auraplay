import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../core/providers.dart';
import 'glass.dart';
import 'oneui.dart';

String fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

class SongTile extends ConsumerWidget {
  final SongModel song; final List<SongModel> list; final int index;
  const SongTile(this.song, this.list, this.index, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Jelly(
          onTap: () => ref.read(handlerProvider).playSongs(list, index),
          onLongPress: () => _menu(context, ref),
          child: Glass(
            radius: 20, padding: const EdgeInsets.all(8),
            child: Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(12),
                  child: QueryArtworkWidget(id: song.id, type: ArtworkType.AUDIO, size: 200,
                      artworkWidth: 52, artworkHeight: 52, artworkBorder: BorderRadius.zero)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('${song.artist ?? 'Unknown'} • ${song.album ?? ''}', maxLines: 1,
                    overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 12)),
              ])),
              Text(fmt(Duration(milliseconds: song.duration ?? 0)),
                  style: const TextStyle(color: Colors.white60, fontSize: 12)),
            ]),
          ),
        ),
      );

  void _menu(BuildContext ctx, WidgetRef ref) => showModalBottomSheet(
      context: ctx, backgroundColor: Colors.black54,
      builder: (_) => Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.queue_music), title: const Text('Add to queue'),
            onTap: () { ref.read(handlerProvider).addToQueue(song); Navigator.pop(ctx); }),
        ListTile(leading: const Icon(Icons.favorite_border), title: const Text('Add to Favorites'),
            onTap: () { ref.read(favoritesProvider.notifier).update((s) => {...s, song.id}); Navigator.pop(ctx); }),
        for (final p in ref.read(playlistsProvider).keys)
          ListTile(leading: const Icon(Icons.playlist_add), title: Text('Add to $p'), onTap: () {
            ref.read(playlistsProvider.notifier).update((m) => {...m, p: [...m[p]!, song.id]});
            Navigator.pop(ctx);
          }),
      ]));
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.read(handlerProvider);
    return ref.watch(songsProvider).when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (list) => OneUiPage(
            title: 'AuraPlay',
            actions: [IconButton(icon: const Icon(Icons.shuffle_rounded),
                onPressed: list.isEmpty ? null : () { h.setShuffle(true); h.playSongs(list, 0); })],
            children: list.isEmpty
                ? [Center(child: FilledButton(onPressed: () => ref.invalidate(songsProvider), child: const Text('Grant access & scan music')))]
                : null,
            delegate: list.isEmpty ? null : SliverChildBuilderDelegate((_, i) => SongTile(list[i], list, i), childCount: list.length),
          ),
        );
  }
}

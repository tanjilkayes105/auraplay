import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

/// One UI-style page: big collapsing title + rounded content area.
class OneUiPage extends StatelessWidget {
  final String title; final List<Widget>? actions, children; final SliverChildDelegate? delegate;
  const OneUiPage({super.key, required this.title, this.actions, this.children, this.delegate});
  @override
  Widget build(BuildContext context) => CustomScrollView(slivers: [
        SliverAppBar.large(
            backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent,
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)), actions: actions),
        SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 170),
            sliver: SliverList(delegate: delegate ?? SliverChildListDelegate(children ?? const []))),
      ]);
}

/// Cover for local files (device artwork) or online tracks (network image).
class Artwork extends StatelessWidget {
  final MediaItem item; final double size;
  const Artwork({super.key, required this.item, this.size = 300});
  @override
  Widget build(BuildContext context) {
    final art = item.extras?['art'] as String?;
    if (art != null) {
      return Image.network(art, width: size, height: size, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => SizedBox(width: size, height: size, child: const Icon(Icons.music_note_rounded, size: 80)));
    }
    return QueryArtworkWidget(id: item.extras?['id'] ?? 0, type: ArtworkType.AUDIO, size: 800,
        artworkWidth: size, artworkHeight: size, artworkBorder: BorderRadius.zero, artworkFit: BoxFit.cover, keepOldArtwork: true);
  }
}

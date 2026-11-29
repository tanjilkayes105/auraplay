import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/online.dart';
import '../core/providers.dart';
import 'glass.dart';
import 'home.dart';
import 'oneui.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override ConsumerState<SearchScreen> createState() => _SearchState();
}
class _SearchState extends ConsumerState<SearchScreen> {
  final ctl = TextEditingController();
  int mode = 1; // 0 = on device, 1 = online
  Timer? deb;
  List<OnlineTrack> results = [];
  bool loading = false;
  String? error;

  void _changed(String v) {
    setState(() {});
    deb?.cancel();
    if (mode == 1) deb = Timer(const Duration(milliseconds: 400), () => _search(v));
  }

  Future<void> _search(String q) async {
    if (q.trim().length < 2) { setState(() => results = []); return; }
    setState(() { loading = true; error = null; });
    try {
      final r = await OnlineApi.smartSearch(q.trim());
      if (mounted && ctl.text.trim() == q.trim()) setState(() => results = r);
    } catch (_) {
      if (mounted) setState(() => error = 'No internet or server busy. Try again.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() { deb?.cancel(); ctl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final h = ref.read(handlerProvider);
    final prog = ref.watch(dlProgressProvider);
    final dls = ref.watch(downloadsProvider).map((e) => e.id).toSet();
    final all = ref.watch(songsProvider).value ?? [];
    final q = ctl.text.toLowerCase();
    final local = all.where((s) => '${s.title} ${s.artist} ${s.album}'.toLowerCase().contains(q)).toList();
    return OneUiPage(title: 'Search', children: [
      SegmentedButton<int>(
        segments: const [ButtonSegment(value: 0, label: Text('On device')), ButtonSegment(value: 1, label: Text('Online'))],
        selected: {mode},
        onSelectionChanged: (s) => setState(() { mode = s.first; if (mode == 1) _search(ctl.text); }),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: ctl, onChanged: _changed, onSubmitted: (v) => mode == 1 ? _search(v) : null,
        decoration: InputDecoration(
            hintText: mode == 1 ? 'Search any song online' : 'Songs, artists, albums',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: loading ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))) : null,
            filled: true, fillColor: Colors.white12,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none)),
      ),
      const SizedBox(height: 12),
      if (error != null) Padding(padding: const EdgeInsets.all(12), child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
      if (mode == 0)
        for (var i = 0; i < local.length; i++) SongTile(local[i], local, i)
      else ...[
        if (results.isNotEmpty)
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final t in results.take(5))
              ActionChip(label: Text(t.title, overflow: TextOverflow.ellipsis),
                  onPressed: () { ctl.text = t.title; _search(t.title); }),
          ]),
        const SizedBox(height: 8),
        for (var i = 0; i < results.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Jelly(
              onTap: () => h.playItems([for (final t in results) t.toItem()], i),
              child: Glass(radius: 22, padding: const EdgeInsets.all(8), child: Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(14),
                    child: results[i].art == null
                        ? const SizedBox(width: 54, height: 54, child: Icon(Icons.music_note))
                        : Image.network(results[i].art!, width: 54, height: 54, fit: BoxFit.cover)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(results[i].title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(results[i].artist, maxLines: 1, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                ])),
                if (prog.containsKey(results[i].id))
                  SizedBox(width: 28, height: 28, child: CircularProgressIndicator(value: prog[results[i].id], strokeWidth: 3))
                else if (dls.contains(results[i].id))
                  const Icon(Icons.download_done_rounded, color: Colors.greenAccent)
                else if (results[i].downloadable)
                  IconButton(icon: const Icon(Icons.download_rounded), onPressed: () async {
                    final ms = ScaffoldMessenger.of(context);
                    try { await ref.read(downloadsProvider.notifier).download(results[i]); }
                    catch (_) { ms.showSnackBar(const SnackBar(content: Text('Download failed'))); }
                  })
                else
                  const Tooltip(message: 'Artist has not allowed download', child: Icon(Icons.lock_outline, size: 18, color: Colors.white38)),
              ])),
            ),
          ),
        if (!loading && results.isEmpty && ctl.text.length > 1 && error == null)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No results'))),
      ],
    ]);
  }
}

class DownloadedPage extends ConsumerWidget {
  const DownloadedPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(downloadsProvider);
    final h = ref.read(handlerProvider);
    return Container(
      decoration: BoxDecoration(gradient: LinearGradient(colors: wallpaper(ref.watch(wallpaperIndexProvider)))),
      child: Scaffold(
        appBar: AppBar(title: const Text('Downloaded'), backgroundColor: Colors.transparent),
        body: ListView.builder(
          padding: const EdgeInsets.all(16), itemCount: list.length,
          itemBuilder: (_, i) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Jelly(
            onTap: () => h.playItems([for (final d in list) d.toItem()], i),
            child: Glass(radius: 20, child: Row(children: [
              const Icon(Icons.download_done_rounded), const SizedBox(width: 12),
              Expanded(child: Text('${list[i].title} • ${list[i].artist}', maxLines: 1, overflow: TextOverflow.ellipsis)),
            ])))),
        ),
      ),
    );
  }
}

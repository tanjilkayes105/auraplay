import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/providers.dart';
import 'package:permission_handler/permission_handler.dart';
import 'glass.dart';
import 'home.dart';
import 'player.dart';
import 'playlists.dart';
import 'search.dart';
import 'settings.dart';

class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});
  @override ConsumerState<Shell> createState() => _ShellState();
}
class _ShellState extends ConsumerState<Shell> {
  int tab = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Permission.notification.request();
      await Permission.ignoreBatteryOptimizations.request(); // keeps music alive with screen off
    });
  }
  @override
  Widget build(BuildContext context) {
    final colors = wallpaper(ref.watch(wallpaperIndexProvider));
    final item = ref.watch(mediaItemProvider).value;
    final playing = ref.watch(playbackProvider).value?.playing ?? false;
    final h = ref.read(handlerProvider);
    const pages = [HomeScreen(), SearchScreen(), PlaylistScreen(), SettingsScreen()];
    return Container(
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors)),
      child: Scaffold(
        extendBody: true,
        body: SafeArea(child: IndexedStack(index: tab, children: pages)),
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (item != null)
              Jelly(
                onTap: () => Navigator.push(context, PageRouteBuilder(
                    pageBuilder: (_, __, ___) => const PlayerScreen(),
                    transitionsBuilder: (_, a, __, c) => SlideTransition(
                        position: Tween(begin: const Offset(0, 1), end: Offset.zero)
                            .animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
                        child: c))),
                child: Glass(
                  radius: 24,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Row(children: [
                    Expanded(child: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    IconButton(icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                        onPressed: () => playing ? h.pause() : h.play()),
                    IconButton(icon: const Icon(Icons.skip_next_rounded), onPressed: h.skipToNext),
                  ]),
                ),
              ),
            const SizedBox(height: 8),
            Glass(
              radius: 30,
              padding: EdgeInsets.zero,
              child: NavigationBar(
                backgroundColor: Colors.transparent,
                selectedIndex: tab,
                onDestinationSelected: (i) => setState(() => tab = i),
                destinations: const [
                  NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
                  NavigationDestination(icon: Icon(Icons.search_rounded), label: 'Search'),
                  NavigationDestination(icon: Icon(Icons.library_music_rounded), label: 'Playlists'),
                  NavigationDestination(icon: Icon(Icons.palette_rounded), label: 'Customize'),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/providers.dart';
import 'glass.dart';
import 'oneui.dart';
import 'progress_bar.dart';

Widget _grid(int selected, Widget Function(int) cell, void Function(int) pick) => GridView.builder(
    shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, mainAxisSpacing: 10, crossAxisSpacing: 10),
    itemCount: 100,
    itemBuilder: (_, i) => Jelly(onTap: () => pick(i),
        child: Container(
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: i == selected ? Colors.white : Colors.transparent, width: 3)),
            child: cell(i))));

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = themeAccent(ref.watch(themeIndexProvider));
    final bar = ref.watch(progressStyleProvider);
    Widget section(String t, Widget c) => Padding(padding: const EdgeInsets.only(bottom: 16),
        child: Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)), const SizedBox(height: 12), c])));
    return OneUiPage(title: 'Customize', children: [
      section('Progress bar ($kBarStyles styles)', Column(children: [
        AuraProgressBar(style: bar, progress: .6, color: accent),
        const SizedBox(height: 8),
        FilledButton.tonal(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProgressStylePage())),
            child: Text('Style ${bar + 1} • Change')),
      ])),
      section('Theme (100)', _grid(ref.watch(themeIndexProvider),
          (i) => Container(decoration: BoxDecoration(shape: BoxShape.circle, color: themeAccent(i))),
          (i) => ref.read(themeIndexProvider.notifier).set(i))),
      section('Wallpaper (100)', _grid(ref.watch(wallpaperIndexProvider),
          (i) => Container(decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: wallpaper(i)))),
          (i) => ref.read(wallpaperIndexProvider.notifier).set(i))),
      section('Aura glow (100: speed x intensity)', _grid(ref.watch(glowIndexProvider),
          (i) => Center(child: Text('${i + 1}', style: const TextStyle(fontSize: 12))),
          (i) => ref.read(glowIndexProvider.notifier).set(i))),
    ]);
  }
}

class ProgressStylePage extends ConsumerWidget {
  const ProgressStylePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sel = ref.watch(progressStyleProvider);
    final accent = themeAccent(ref.watch(themeIndexProvider));
    return Container(
      decoration: BoxDecoration(gradient: LinearGradient(colors: wallpaper(ref.watch(wallpaperIndexProvider)))),
      child: Scaffold(
        appBar: AppBar(title: const Text('Progress bar styles'), backgroundColor: Colors.transparent),
        body: GridView.builder(
          padding: const EdgeInsets.all(12), itemCount: kBarStyles,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 2.4, mainAxisSpacing: 10, crossAxisSpacing: 10),
          itemBuilder: (_, i) => Jelly(
            onTap: () => ref.read(progressStyleProvider.notifier).set(i),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: i == sel ? accent : Colors.white12, width: 2)),
              child: Center(child: AuraProgressBar(style: i, progress: .6, color: accent, height: 30)),
            ),
          ),
        ),
      ),
    );
  }
}

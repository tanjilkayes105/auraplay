import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../core/audio_handler.dart';
import '../core/providers.dart';
import 'glass.dart';
import 'oneui.dart';
import 'progress_bar.dart';
import 'home.dart';

class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key});
  @override ConsumerState<PlayerScreen> createState() => _PlayerState();
}
class _PlayerState extends ConsumerState<PlayerScreen> with SingleTickerProviderStateMixin {
  late final glow = AnimationController(vsync: this, duration: Duration(milliseconds: 500 + (ref.read(glowIndexProvider) % 10) * 150))..repeat(reverse: true);
  @override void dispose() { glow.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final h = ref.read(handlerProvider);
    final accent = themeAccent(ref.watch(themeIndexProvider));
    final item = ref.watch(mediaItemProvider).value;
    final playing = ref.watch(playbackProvider).value?.playing ?? false;
    final colors = wallpaper(ref.watch(wallpaperIndexProvider));
    if (item == null) return const SizedBox();
    return Container(
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors)),
      child: Scaffold(
        appBar: AppBar(backgroundColor: Colors.transparent,
            leading: IconButton(icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32), onPressed: () => Navigator.pop(context)),
            actions: [_SleepButton(h)]),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            AnimatedBuilder(
              animation: glow,
              builder: (_, child) => Container(
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(36), boxShadow: [
                  BoxShadow(color: accent.withOpacity(.35 + .3 * glow.value), blurRadius: (30 + 40 * glow.value) * (1 + (ref.read(glowIndexProvider) ~/ 10) * .15), spreadRadius: 4 * glow.value)]),
                child: child),
              child: ClipRRect(borderRadius: BorderRadius.circular(36),
                  child: Artwork(item: item)),
            ),
            const Spacer(),
            Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            Text(item.artist ?? 'Unknown artist', style: const TextStyle(color: Colors.white60)),
            const SizedBox(height: 16),
            StreamBuilder<Duration>(
              stream: h.player.positionStream,
              builder: (_, s) {
                final pos = s.data ?? Duration.zero;
                final dur = item.duration ?? h.player.duration ?? Duration.zero;
                return Column(children: [
                  AuraProgressBar(style: ref.watch(progressStyleProvider), color: accent,
                      progress: dur.inMilliseconds == 0 ? 0 : pos.inMilliseconds / dur.inMilliseconds,
                      onSeek: (f) => h.seek(dur * f)),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(fmt(pos)), Text(fmt(dur))]),
                ]);
              }),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              StreamBuilder<bool>(stream: h.player.shuffleModeEnabledStream, builder: (_, s) =>
                  IconButton(icon: Icon(Icons.shuffle, color: s.data == true ? accent : null), onPressed: () => h.setShuffle(!(s.data ?? false)))),
              Jelly(onTap: h.skipToPrevious, child: const Icon(Icons.skip_previous_rounded, size: 44)),
              Jelly(onTap: () => playing ? h.pause() : h.play(),
                  child: CircleAvatar(radius: 36, backgroundColor: accent, child: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 44, color: Colors.white))),
              Jelly(onTap: h.skipToNext, child: const Icon(Icons.skip_next_rounded, size: 44)),
              StreamBuilder<LoopMode>(stream: h.player.loopModeStream, builder: (_, s) {
                final m = s.data ?? LoopMode.off;
                return IconButton(
                    icon: Icon(m == LoopMode.one ? Icons.repeat_one : Icons.repeat, color: m == LoopMode.off ? null : accent),
                    onPressed: () => h.setRepeat(LoopMode.values[(m.index + 1) % 3]));
              }),
            ]),
            const SizedBox(height: 24),
          ]),
        ),
      ),
    );
  }
}

class _SleepButton extends StatelessWidget {
  final AuraHandler h;
  const _SleepButton(this.h);
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Duration?>(
        valueListenable: h.sleepRemaining,
        builder: (_, left, __) => ValueListenableBuilder<bool>(
          valueListenable: h.sleepEndOfTrack,
          builder: (_, eot, __) {
            final active = left != null || eot;
            return IconButton(
              onPressed: () => showSleepSheet(context, h),
              icon: active
                  ? Stack(alignment: Alignment.center, children: [
                      SizedBox(width: 32, height: 32, child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          value: left == null ? null : left.inMilliseconds / h.sleepTotal.inMilliseconds)),
                      Text(eot ? '⏭' : '${left!.inMinutes + 1}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    ])
                  : const Icon(Icons.bedtime_outlined),
            );
          },
        ),
      );
}

void showSleepSheet(BuildContext context, AuraHandler h) {
  const opts = <String, int>{'5 minutes': 5, '10 minutes': 10, '20 minutes': 20, '25 minutes': 25,
    '30 minutes': 30, '45 minutes': 45, '1 hour': 60};
  showModalBottomSheet(
    context: context, backgroundColor: const Color(0xE61C1C22), isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Padding(padding: EdgeInsets.all(18), child: Text('Sleep timer', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
      for (final e in opts.entries)
        ListTile(title: Text(e.key), onTap: () { h.startSleep(Duration(minutes: e.value)); Navigator.pop(ctx); }),
      ListTile(title: const Text('End of track'), onTap: () { h.sleepAtEndOfTrack(); Navigator.pop(ctx); }),
      ListTile(title: const Text('Custom time'), trailing: const Icon(Icons.chevron_right), onTap: () {
        Navigator.pop(ctx);
        _customSheet(context, h);
      }),
      if (h.sleepRemaining.value != null || h.sleepEndOfTrack.value)
        ListTile(title: const Text('Cancel timer', style: TextStyle(color: Colors.redAccent)),
            onTap: () { h.cancelSleep(); Navigator.pop(ctx); }),
    ]))),
  );
}

void _customSheet(BuildContext context, AuraHandler h) {
  double mins = 15;
  showModalBottomSheet(
    context: context, backgroundColor: const Color(0xE61C1C22),
    builder: (ctx) => StatefulBuilder(builder: (ctx, set) => Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${mins.round()} min', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800)),
        Slider(value: mins, min: 1, max: 180, divisions: 179, onChanged: (v) => set(() => mins = v)),
        FilledButton(onPressed: () { h.startSleep(Duration(minutes: mins.round())); Navigator.pop(ctx); }, child: const Text('Start')),
      ]),
    )),
  );
}

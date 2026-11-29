import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';

class AuraHandler extends BaseAudioHandler with SeekHandler {
  final player = AudioPlayer();
  final sleepRemaining = ValueNotifier<Duration?>(null);
  final sleepEndOfTrack = ValueNotifier<bool>(false);
  Duration sleepTotal = Duration.zero;
  Timer? _ticker;
  static const _fade = Duration(seconds: 8);

  AuraHandler() {
    player.playbackEventStream.map(_state).pipe(playbackState);
    player.currentIndexStream.listen((i) {
      final q = queue.value;
      if (i != null && i < q.length) mediaItem.add(q[i]);
    });
    player.positionStream.listen((p) {
      final d = player.duration;
      if (sleepEndOfTrack.value && d != null && d - p < const Duration(milliseconds: 400)) {
        cancelSleep();
        player.pause();
      }
    });
  }

  PlaybackState _state(PlaybackEvent e) => PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          player.playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {MediaAction.seek},
        androidCompactActionIndices: const [0, 1, 2],
        processingState: const {
          ProcessingState.idle: AudioProcessingState.idle,
          ProcessingState.loading: AudioProcessingState.loading,
          ProcessingState.buffering: AudioProcessingState.buffering,
          ProcessingState.ready: AudioProcessingState.ready,
          ProcessingState.completed: AudioProcessingState.completed,
        }[player.processingState]!,
        playing: player.playing,
        updatePosition: player.position,
        bufferedPosition: player.bufferedPosition,
        speed: player.speed,
        queueIndex: e.currentIndex,
      );

  MediaItem toItem(SongModel s) => MediaItem(
        id: s.uri ?? s.data,
        title: s.title,
        artist: s.artist,
        album: s.album,
        duration: Duration(milliseconds: s.duration ?? 0),
        extras: {'id': s.id},
      );

  Future<void> playItems(List<MediaItem> items, int index) async {
    queue.add(items);
    await player.setAudioSource(
      ConcatenatingAudioSource(children: [for (final i in items) AudioSource.uri(Uri.parse(i.id))]),
      initialIndex: index,
    );
    mediaItem.add(items[index]);
    await player.play();
  }

  Future<void> playSongs(List<SongModel> songs, int index) => playItems(songs.map(toItem).toList(), index);

  Future<void> addToQueue(SongModel s) async {
    final src = player.audioSource;
    if (src is ConcatenatingAudioSource) {
      final it = toItem(s);
      queue.add([...queue.value, it]);
      await src.add(AudioSource.uri(Uri.parse(it.id)));
    }
  }

  @override Future<void> play() => player.play();
  @override Future<void> pause() => player.pause();
  @override Future<void> seek(Duration p) => player.seek(p);
  @override Future<void> skipToNext() => player.seekToNext();
  @override Future<void> skipToPrevious() => player.seekToPrevious();
  @override Future<void> stop() async { await player.stop(); await super.stop(); }

  Future<void> setRepeat(LoopMode m) => player.setLoopMode(m);
  Future<void> setShuffle(bool on) => player.setShuffleModeEnabled(on);

  // Sleep timer: counts down, fades out over the last 8s, then pauses.
  void startSleep(Duration d) {
    cancelSleep();
    sleepTotal = d;
    final end = DateTime.now().add(d);
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final left = end.difference(DateTime.now());
      if (left <= Duration.zero) {
        player.pause();
        cancelSleep();
        return;
      }
      sleepRemaining.value = left;
      if (left <= _fade) player.setVolume(left.inMilliseconds / _fade.inMilliseconds);
    });
    sleepRemaining.value = d;
  }

  void sleepAtEndOfTrack() {
    cancelSleep();
    sleepEndOfTrack.value = true;
  }

  void cancelSleep() {
    _ticker?.cancel();
    _ticker = null;
    sleepRemaining.value = null;
    sleepEndOfTrack.value = false;
    player.setVolume(1);
  }
}

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/audio_handler.dart';
import 'core/providers.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final handler = await AudioService.init(
    builder: () => AuraHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.auraplay.audio',
      androidNotificationChannelName: 'AuraPlay',
      androidNotificationOngoing: false,
      androidStopForegroundOnPause: false, // keep playing/notification when app is swiped away
    ),
  );
  runApp(ProviderScope(
      overrides: [handlerProvider.overrideWithValue(handler), prefsProvider.overrideWithValue(prefs)],
      child: const AuraApp()));
}

class AuraApp extends ConsumerWidget {
  const AuraApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = themeAccent(ref.watch(themeIndexProvider));
    return MaterialApp(
      title: 'AuraPlay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, brightness: Brightness.dark, colorSchemeSeed: accent,
          scaffoldBackgroundColor: Colors.transparent),
      home: const Shell(),
    );
  }
}

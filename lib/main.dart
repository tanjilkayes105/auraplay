import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/audio_handler.dart';
import 'core/providers.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ১. আগে UI খুলবে, তারপর Audio আসবে। এইটাই ফিক্স।
  // তাই আগে খালি prefs নিবো, Audio পরে।
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (_) {
    prefs = null;
  }

  runApp(ProviderScope(
    overrides: [
      if (prefs != null) prefsProvider.overrideWithValue(prefs),
    ],
    child: const AuraApp(),
  ));

  // ২. App খোলার PORE AudioService চালু হবে background এ
  // এইটা আটকে গেলেও App কালো হবে না
  try {
    final handler = await AudioService.init(
      builder: () => AuraHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.auraplay.audio',
        androidNotificationChannelName: 'AuraPlay',
        androidNotificationOngoing: false,
        androidStopForegroundOnPause: false,
      ),
    );
    // ignore: unused_local_variable
    final _ = handler;
  } catch (_) {
    // Audio fail করলেও App চলবে
  }
}

class AuraApp extends ConsumerWidget {
  const AuraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = themeAccent(ref.watch(themeIndexProvider));
    return MaterialApp(
      title: 'AuraPlay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: accent,
        scaffoldBackgroundColor: const Color(0xFF0A0A0A), // আগে transparent ছিল, এখন কালো দিলাম
      ),
      home: const Shell(),
    );
  }
}

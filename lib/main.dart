import 'package:audio_service/audio_service.dart';
import 'package:audiobooks/resources/audio_helper.dart';
import 'package:audiobooks/resources/notifiers/audio_books_notifier.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'pages/home_page.dart';
import 'widgets/mini_player.dart';

late AudioHandler audioHandler;
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  audioHandler = await initAudioService();
  runApp(const AudioBooksApp());
}

class AudioBooksApp extends StatefulWidget {
  const AudioBooksApp({Key? key}) : super(key: key);

  @override
  AudioBooksAppState createState() => AudioBooksAppState();
}

class AudioBooksAppState extends State<AudioBooksApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    connect();
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    disconnect();
    super.dispose();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        connect();
        break;
      case AppLifecycleState.paused:
        disconnect();
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AudioBooksNotifier(),
      child: MaterialApp(
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.system,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: Colors.deepPurple,
          brightness: Brightness.light,
          textTheme: const TextTheme(
            titleLarge:
                TextStyle(fontFamily: "Aleo", fontWeight: FontWeight.bold),
            titleMedium: TextStyle(fontFamily: "Slabo", fontSize: 16.0),
          ),
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: Colors.deepPurple,
          brightness: Brightness.dark,
          textTheme: const TextTheme(
            titleLarge:
                TextStyle(fontFamily: "Aleo", fontWeight: FontWeight.bold),
            titleMedium: TextStyle(fontFamily: "Slabo", fontSize: 16.0),
          ),
        ),
        home: const HomePage(),
        builder: (context, child) {
          return Column(
            children: [
              Expanded(child: child!),
              const MiniPlayer(),
            ],
          );
        },
      ),
    );
  }

  void connect() async {
    // await AudioService.connect();
  }

  void disconnect() {
    // AudioService.disconnect();
  }
}

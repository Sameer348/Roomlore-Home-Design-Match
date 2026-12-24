import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'art.dart';
import 'audio.dart';
import 'legal.dart';
import 'store.dart';
import 'ui/home.dart';
import 'ui/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Fredoka', 'Plus Jakarta Sans'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  final store = Store(await SharedPreferences.getInstance()), sound = Sound(store);
  sound.init().ignore();
  AppLifecycleListener(onHide: () => sound.away(true), onShow: () => sound.away(false));
  runApp(Roomlore(store: store, sound: sound));
}

class Roomlore extends StatelessWidget {
  const Roomlore({super.key, required this.store, required this.sound, this.home = const Home()});
  final Store store;
  final Sound sound;
  final Widget home;
  @override
  Widget build(BuildContext context) => Game(store: store, sound: sound, child: MaterialApp(
    title: appTitle, debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: leaf, surface: paper), fontFamily: 'Jakarta', scaffoldBackgroundColor: paper, splashFactory: NoSplash.splashFactory),
    // Large text is honoured up to a size that still fits the puzzle screen.
    builder: (c, child) => AnnotatedRegion(value: SystemUiOverlayStyle.dark, child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.25, child: child!)),
    home: home));
}

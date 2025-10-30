import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:memory_match_game/services/ad_service.dart';
import 'screens/home_screen.dart';
import 'screens/game_screen.dart';
import 'services/audio_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('user_box');

  // ✅ AdMob başlat
  await MobileAds.instance.initialize();
  await AdService.loadAppOpenAd();
  // ✅ Cihazını test cihazı olarak tanıt (aşağıya cihaz ID’sini yazacağız)
  RequestConfiguration configuration = RequestConfiguration(
    testDeviceIds: ['5C965EA5426031CEB36FE3EF39BB9452'],
  );
  MobileAds.instance.updateRequestConfiguration(configuration);

  // ✅ Arka plan müziğini başlat
  await AudioService.playBackgroundMusic();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Memory Match',
      home: const HomeScreen(),
      routes: {
        '/game': (context) => const GameScreen(),
      },
    );
  }
}

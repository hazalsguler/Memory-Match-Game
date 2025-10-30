import 'package:flutter/material.dart';
import 'dart:math';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../services/ad_service.dart';
import '../services/user_data_service.dart';
import '../services/streak_service.dart';
import '../services/audio_service.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int streak = 0;
  int coins = 0;
  int level = 1;

  late final AnimationController _controller;
  late final Animation<double> _fadeTitle;
  late final Animation<Offset> _slideTitle;
  late final Animation<double> _fadeCards;
  late final Animation<double> _fadeButton;

  bool _pressing = false;
  List<AnimationController> _bgControllers = [];
  List<Animation<double>> _bgRotations = [];

  final List<String> gameEmojis = [
    '🐶','🐱','🍕','🎯','🎉','🔥','☂️','🎁','🚀','🍀','🌸','🧠','🦊','🍔','🎃','🍓'
  ];

  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AdService.showAppOpenAd(); // 🔹 Uygulama açılışında reklam göster
    });
    StreakService.updateStreak();
    _loadUserData();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );

    _fadeTitle = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
    );
    _slideTitle = Tween(begin: const Offset(0, -0.3), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.5, curve: Curves.easeOutCubic)),
    );
    _fadeCards = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.3, 0.8, curve: Curves.easeOut),
    );
    _fadeButton = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.6, 1.0, curve: Curves.easeOut),
    );

    _controller.forward();

    // 🎬 Arka plan kart animasyonları
    final bgCardCount = 12;
    _bgControllers = List.generate(
      bgCardCount,
          (_) => AnimationController(
        vsync: this,
        duration: Duration(seconds: 18 + Random().nextInt(12)),
      )..repeat(),
    );
    _bgRotations = _bgControllers
        .map((c) => Tween<double>(begin: 0, end: 2 * pi)
        .animate(CurvedAnimation(parent: c, curve: Curves.linear)))
        .toList();

    // 📢 Reklam yükle
    _loadBannerAd();
  }

  void _loadUserData() {
    if (!mounted) return;
    setState(() {
      streak = UserDataService.getStreak();
      coins = UserDataService.getCoins();
      level = UserDataService.getLevel();
    });
  }

  /// 📢 Banner reklamı yükleme (test ID ile)
  void _loadBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111', // ✅ Google test ID
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          setState(() => _isBannerLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner yüklenemedi: $error');
          ad.dispose();
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _controller.dispose();
    for (var c in _bgControllers) {
      c.dispose();
    }
    _bannerAd?.dispose();
    super.dispose();
  }

  Widget _buildAnimatedInfoCard(String label, String value, IconData icon, Color color, int delayMs) {
    return ScaleTransition(
      scale: CurvedAnimation(
        parent: _controller,
        curve: Interval(delayMs / 1000, 1.0, curve: Curves.elasticOut),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.25),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.4)),
          boxShadow: [
            BoxShadow(
              blurRadius: 8,
              color: Colors.black.withOpacity(0.15),
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 26),
            const SizedBox(width: 10),
            Text(
              "$label: $value",
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                shadows: [
                  Shadow(
                    blurRadius: 10,
                    color: Colors.black38,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackgroundCard(int index) {
    final rotation = _bgRotations[index];
    final random = Random(index);
    final size = 50 + random.nextInt(70);
    final screenSize = MediaQuery.of(context).size;
    final top = random.nextDouble() * (screenSize.height - size);
    final left = random.nextDouble() * (screenSize.width - size);
    final emoji = gameEmojis[index % gameEmojis.length];

    return Positioned(
      top: top,
      left: left,
      child: AnimatedBuilder(
        animation: rotation,
        builder: (_, __) {
          return Transform.rotate(
            angle: rotation.value,
            child: Container(
              width: size.toDouble(),
              height: size.toDouble(),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.07),
                border: Border.all(color: Colors.white.withOpacity(0.15)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 28)),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      body: Stack(
        children: [
          Container(
            width: size.width,
            height: size.height,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFa8e063), Color(0xFF56ab2f)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          ...List.generate(_bgControllers.length, (i) => _buildBackgroundCard(i)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(height: 30),
                  FadeTransition(
                    opacity: _fadeTitle,
                    child: SlideTransition(
                      position: _slideTitle,
                      child: const Text(
                        '🧠 Memory Match',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1.2,
                          shadows: [
                            Shadow(
                              blurRadius: 18,
                              color: Colors.black26,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  FadeTransition(
                    opacity: _fadeCards,
                    child: Column(
                      children: [
                        _buildAnimatedInfoCard('Seviye', level.toString(), Icons.stacked_line_chart, Colors.brown, 300),
                        const SizedBox(height: 12),
                        _buildAnimatedInfoCard('Coin', coins.toString(), Icons.monetization_on, Colors.amber[800]!, 400),
                        const SizedBox(height: 12),
                        _buildAnimatedInfoCard('Streak', "$streak gün", Icons.local_fire_department, Colors.redAccent, 500),
                      ],
                    ),
                  ),
                  FadeTransition(
                    opacity: _fadeButton,
                    child: GestureDetector(
                      onTapDown: (_) => setState(() => _pressing = true),
                      onTapCancel: () => setState(() => _pressing = false),
                      onTapUp: (_) {
                        setState(() => _pressing = false);
                        Navigator.pushReplacementNamed(context, '/game');
                      },
                      child: AnimatedScale(
                        scale: _pressing ? 0.95 : 1,
                        duration: const Duration(milliseconds: 150),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: const [
                              BoxShadow(blurRadius: 18, color: Colors.black26, offset: Offset(0, 8)),
                            ],
                          ),
                          child: const Center(
                            child: Text('🕹️ Oyuna Başla',
                                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF2d5a27))),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      children: [
                        if (_isBannerLoaded)
                          SizedBox(
                            width: _bannerAd!.size.width.toDouble(),
                            height: _bannerAd!.size.height.toDouble(),
                            child: AdWidget(ad: _bannerAd!),
                          ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                          },
                          icon: const Icon(Icons.settings, color: Colors.white),
                          label: const Text('Ayarlar', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

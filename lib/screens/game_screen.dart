import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import '../models/card_model.dart';
import '../widgets/game_card.dart';
import '../services/user_data_service.dart';
import '../services/audio_service.dart';
import '../services/ad_service.dart';
import 'home_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late List<GameCardModel> cards;
  GameCardModel? firstSelected;
  int score = 0;
  int timeLeft = 60;
  Timer? timer;
  bool gameOver = false;
  bool isChecking = false;
  bool autoMatchUsed = false;
  int extraTimeCost = 50;
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
    _generateCards();
    _resetTimeForLevel();
    _showAllCardsTemporarily();

    // ✅ Reklam yükleme
    AdService.loadRewardedAd();
    AdService.loadInterstitialAd();
  }

  void _generateCards() {
    final level = UserDataService.getLevel();
    final baseEmojis = [
      '🐶','🐱','🍕','🎯','🎉','🔥','☂️','🎁','🚀','🍀','🌸','🧠','🦊','🍔','🎃','🍓'
    ];
    int pairCount = 4 + (level - 1);
    if (pairCount > baseEmojis.length) pairCount = baseEmojis.length;
    final emojis = baseEmojis.take(pairCount).toList();
    cards = [];
    for (var i = 0; i < emojis.length; i++) {
      cards.add(GameCardModel(id: i * 2, emoji: emojis[i]));
      cards.add(GameCardModel(id: i * 2 + 1, emoji: emojis[i]));
    }
    cards.shuffle();
  }

  void _resetTimeForLevel() {
    final level = UserDataService.getLevel();
    if (level <= 5) {
      timeLeft = 60 - ((level - 1) * 5);
    } else {
      timeLeft = 40;
    }
  }

  void _showAllCardsTemporarily() {
    setState(() => cards.forEach((c) => c.isFlipped = true));
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() => cards.forEach((c) => c.isFlipped = false));
      _startTimer();
    });
  }

  void _startTimer() {
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        if (timeLeft > 0) {
          timeLeft--;
        } else {
          gameOver = true;
          timer?.cancel();
          _showGameOverDialog();
          AdService.showInterstitialAd(); // ⛔ Süre bitince geçiş reklamı
        }
      });
    });
  }

  void _onCardTap(GameCardModel card) {
    if (gameOver || isChecking || card.isFlipped || card.isMatched) return;

    setState(() {
      card.isFlipped = true;
      if (firstSelected == null) {
        firstSelected = card;
      } else {
        isChecking = true;
        if (firstSelected!.emoji == card.emoji) {
          firstSelected!.isMatched = true;
          card.isMatched = true;
          score += 10;
          UserDataService.addCoins(5);
          AudioService.playEffect('win');
          isChecking = false;
          firstSelected = null;
        } else {
          AudioService.playEffect('fail');
          Future.delayed(const Duration(seconds: 1), () {
            if (!mounted) return;
            setState(() {
              firstSelected!.isFlipped = false;
              card.isFlipped = false;
              isChecking = false;
              firstSelected = null;
            });
          });
        }
      }

      if (cards.every((c) => c.isMatched)) {
        timer?.cancel();
        _confettiController.play();
        _showWinDialog();
      }
    });
  }

  Future<void> _goHome() async {
    if (!mounted) return;
    final rootNav = Navigator.of(context, rootNavigator: true);
    if (rootNav.canPop()) rootNav.pop();
    await Future.delayed(const Duration(milliseconds: 50));
    if (!mounted) return;
    rootNav.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
          (_) => false,
    );
  }

  Future<void> _retryLevel() async {
    if (!mounted) return;
    final rootNav = Navigator.of(context, rootNavigator: true);
    if (rootNav.canPop()) rootNav.pop();
    await Future.delayed(const Duration(milliseconds: 50));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const GameScreen()),
    );
  }

  void _buyExtraTime() {
    final coins = UserDataService.getCoins();
    if (coins >= extraTimeCost) {
      UserDataService.addCoins(-extraTimeCost);
      setState(() {
        timeLeft += 10;
        gameOver = false;
        extraTimeCost = 100;
      });
      _startTimer();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("+10 saniye eklendi ⏱️ (−$extraTimeCost💰)")),
      );
      AudioService.playEffect('win');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Yetersiz coin 💰"),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _buyAutoMatch() {
    if (autoMatchUsed) return;
    final coins = UserDataService.getCoins();
    if (coins >= 100) {
      UserDataService.addCoins(-100);
      final unmatched = cards.where((c) => !c.isMatched).toList();
      if (unmatched.length >= 2) {
        final random = Random();
        final chosen = unmatched[random.nextInt(unmatched.length)];
        final match = unmatched.firstWhere(
              (c) => c != chosen && c.emoji == chosen.emoji,
          orElse: () => unmatched.first,
        );
        setState(() {
          chosen.isMatched = true;
          match.isMatched = true;
          chosen.isFlipped = true;
          match.isFlipped = true;
          score += 10;
          autoMatchUsed = true;
          gameOver = false;
        });
        AudioService.playEffect('win');
        if (cards.every((c) => c.isMatched)) {
          timer?.cancel();
          _confettiController.play();
          _showWinDialog();
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Yetersiz coin 💰 (100 coin gerekli)"),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _showGameOverDialog() {
    Future.microtask(() {
      if (!mounted) return;
      AudioService.playEffect('fail');
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: Colors.red.shade50,
          title: const Text('⏳ Süre Doldu!', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Skorun: $score\nCoin: ${UserDataService.getCoins()}',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                icon: const Icon(Icons.add_alarm),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orangeAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _buyExtraTime,
                label: Text("+10 saniye ($extraTimeCost💰)"),
              ),
              const SizedBox(height: 8),
              if (!autoMatchUsed)
                ElevatedButton.icon(
                  icon: const Icon(Icons.bolt),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _buyAutoMatch,
                  label: const Text("Otomatik Eşleş (100💰)"),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: _goHome,
              child: const Text('🏠 Ana Menü', style: TextStyle(fontSize: 16)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _retryLevel,
              child: const Text('🔁 Tekrar Dene'),
            ),
          ],
        ),
      );
    });
  }

  void _showWinDialog() {
    UserDataService.increaseLevel();
    Future.microtask(() {
      if (!mounted) return;
      AudioService.playEffect('win');
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: Colors.green.shade50,
          title: const Text('🏆 Tebrikler!', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Tüm kartları eşleştirdin!\n'
                    'Skor: $score\n'
                    'Coin: ${UserDataService.getCoins()}\n'
                    'Yeni Seviye: ${UserDataService.getLevel()}',
                style: const TextStyle(fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.play_circle_fill),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {
                  AdService.showRewardedAd(onRewardEarned: () {
                    UserDataService.addCoins(20);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("🎁 20 coin kazandın!")),
                    );
                  });
                },
                label: const Text("Ek Coin Kazan (Reklam İzle) 💰"),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: _goHome,
              child: const Text('🏠 Ana Menü', style: TextStyle(fontSize: 16)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[600],
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _retryLevel,
              child: const Text('➡️ Sonraki Seviye'),
            ),
          ],
        ),
      );

      // ✅ Otomatik geçiş reklamı tetikle
      AdService.showInterstitialAd();
    });
  }


  @override
  void dispose() {
    timer?.cancel();
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final level = UserDataService.getLevel();

    return Stack(
      children: [
        Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFa8e063), Color(0xFF56ab2f)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // ✅ OVERFLOW DÜZELTİLDİ
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          flex: 1,
                          child: Text('⭐ Seviye $level',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 18)),
                        ),
                        Flexible(
                          flex: 2,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('⏱️ $timeLeft sn',
                                    style: const TextStyle(color: Colors.white, fontSize: 18)),
                                const SizedBox(width: 8),
                                _powerUpButton(Icons.add_alarm, "+10s", Colors.orange, _buyExtraTime),
                                const SizedBox(width: 6),
                                _powerUpButton(Icons.bolt, "⚡", Colors.blueAccent, _buyAutoMatch),
                              ],
                            ),
                          ),
                        ),
                        Flexible(
                          flex: 1,
                          child: Text('💰 ${UserDataService.getCoins()}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 18)),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Container(
                        margin: const EdgeInsets.all(12),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withOpacity(0.25)),
                        ),
                        child: GridView.builder(
                          padding: const EdgeInsets.all(8),
                          itemCount: cards.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 1,
                          ),
                          itemBuilder: (context, index) => GameCard(
                            card: cards[index],
                            onTap: () => _onCardTap(cards[index]),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Skor: $score',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold)),
                        const Text('🧠 Hafızanı test et!',
                            style: TextStyle(color: Colors.white70, fontSize: 16)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confettiController,
            blastDirectionality: BlastDirectionality.explosive,
            shouldLoop: false,
            colors: const [Colors.green, Colors.yellow, Colors.orange, Colors.white],
          ),
        ),
      ],
    );
  }

  Widget _powerUpButton(IconData icon, String label, Color color, VoidCallback onPressed) {
    return InkWell(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.8),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: Colors.white),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

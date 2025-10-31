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

  bool _adUiLocked = false;
  bool _dismissDialogAfterAd = false;

  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
    _generateCards();
    _resetTimeForLevel();
    _showAllCardsTemporarily();

    AdService.loadRewardedAd();
    AdService.loadInterstitialAd();
  }

  // ================= TIMER =================
  void _pauseTimer() {
    timer?.cancel();
  }

  void _resumeTimer() {
    if (gameOver || timeLeft <= 0) return;
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _adUiLocked) return;
      setState(() {
        if (timeLeft > 0) {
          timeLeft--;
        } else {
          gameOver = true;
          timer?.cancel();
          _showGameOverDialog();
          AdService.showInterstitialAd();
        }
      });
    });
  }

  // ============ REKLAM ============
  Future<void> _showRewardedAdSafely({
    required VoidCallback onRewardEarned,
  }) async {
    _pauseTimer();
    _lockAdUi(true);

    try {
      AdService.showRewardedAd(
        onRewardEarned: onRewardEarned,
        onClosed: () {
          _lockAdUi(false);
          if (_dismissDialogAfterAd) {
            _dismissTopDialog();
            _dismissDialogAfterAd = false;
          }
          if (!gameOver && timeLeft > 0) _resumeTimer();
        },
      );
    } catch (_) {
      try {
        await AdService.loadRewardedAd();
        AdService.showRewardedAd(
          onRewardEarned: onRewardEarned,
          onClosed: () {
            _lockAdUi(false);
            if (_dismissDialogAfterAd) {
              _dismissTopDialog();
              _dismissDialogAfterAd = false;
            }
            if (!gameOver && timeLeft > 0) _resumeTimer();
          },
        );
      } catch (_) {
        _lockAdUi(false);
        if (_dismissDialogAfterAd) {
          _dismissTopDialog();
          _dismissDialogAfterAd = false;
        }
        if (!gameOver && timeLeft > 0) _resumeTimer();
      }
    }
  }

  void _lockAdUi(bool lock) {
    if (!mounted) return;
    setState(() => _adUiLocked = lock);
  }

  void _dismissTopDialog() {
    final nav = Navigator.of(context, rootNavigator: true);
    if (nav.canPop()) nav.pop();
  }

  // ================= GAME =================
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
    timeLeft = level <= 5 ? 60 - ((level - 1) * 5) : 40;
  }

  void _showAllCardsTemporarily() {
    setState(() => cards.forEach((c) => c.isFlipped = true));
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() => cards.forEach((c) => c.isFlipped = false));
      _resumeTimer();
    });
  }

  void _onCardTap(GameCardModel card) {
    if (_adUiLocked) return;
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
        AudioService.playEffect('win');
        _showWinDialog();
      }
    });
  }

  // ================= POWERUPS =================
  void _buyExtraTime() async {
    if (_adUiLocked) return;

    final coins = UserDataService.getCoins();
    if (coins >= extraTimeCost) {
      // ÖNEMLİ: Ödenen tutarı UI mesajı için sabitle
      final int costPaid = extraTimeCost;

      UserDataService.addCoins(-costPaid);
      setState(() {
        timeLeft += 10;
        gameOver = false;        // oyun bitti durumundan çık
        extraTimeCost = 100;     // sonraki coin fiyatı (senin mevcut mantığın)
      });

      // Eğer bu akış Game Over dialog içindeysek, dialogu KAPAT
      _dismissTopDialog();

      // Sayaç tekrar aksın
      _resumeTimer();

      // Doğru tutarla kullanıcıya bildirim
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("+10 saniye eklendi ⏱️ (−$costPaid💰)")),
      );

      AudioService.playEffect('win');
    } else {
      // Coin yetmezse reklam akışı
      _showWatchAdDialog(
        title: "Yetersiz Coin 💰",
        message: "Reklam izleyerek +10 saniye kazanmak ister misin?",
        onRewardEarned: () {
          setState(() {
            timeLeft += 10;
            gameOver = false;
          });
          // Reklam kapanınca _showRewardedAdSafely içinde timer zaten devam edecek
        },
      );
    }
  }

  void _buyAutoMatch() async {
    if (_adUiLocked) return;
    if (autoMatchUsed) return;
    final coins = UserDataService.getCoins();
    if (coins >= 100) {
      UserDataService.addCoins(-100);
      _autoMatch();
    } else {
      _showWatchAdDialog(
        title: "Yetersiz Coin 💰",
        message: "Reklam izleyerek otomatik eşleşme ister misin?",
        onRewardEarned: _autoMatch,
      );
    }
  }

  void _autoMatch() {
    final unmatched = cards.where((c) => !c.isMatched).toList();
    if (unmatched.length >= 2) {
      final rnd = Random();
      final chosen = unmatched[rnd.nextInt(unmatched.length)];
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
  }

  // ================= DIALOGS =================
  void _showWatchAdDialog({
    required String title,
    required String message,
    required VoidCallback onRewardEarned,
  }) async {
    _pauseTimer();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(message, style: const TextStyle(fontSize: 16)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resumeTimer();
            },
            child: const Text("Vazgeç"),
          ),
          ElevatedButton(
            onPressed: () async {
              _dismissDialogAfterAd = gameOver;
              Navigator.pop(context);
              await _showRewardedAdSafely(onRewardEarned: onRewardEarned);
            },
            child: const Text("🎥 Reklam İzle ve Kazan"),
          ),
        ],
      ),
    );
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
              Text('Skorun: $score\nCoin: ${UserDataService.getCoins()}',
                  style: const TextStyle(fontSize: 16)),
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
            TextButton(onPressed: _goHome, child: const Text('🏠 Ana Menü')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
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
          content: Text(
            'Tüm kartları eşleştirdin!\n'
                'Skor: $score\n'
                'Coin: ${UserDataService.getCoins()}\n'
                'Yeni Seviye: ${UserDataService.getLevel()}',
            style: const TextStyle(fontSize: 16),
          ),
          actions: [
            ElevatedButton(
              onPressed: () async {
                _dismissDialogAfterAd = false;
                await _showRewardedAdSafely(onRewardEarned: () {
                  UserDataService.addCoins(20);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("🎁 20 coin kazandın!")),
                  );
                });
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
              child: const Text("🎥 Reklam İzle Coin Kazan"),
            ),
            TextButton(onPressed: _goHome, child: const Text('🏠 Ana Menü')),
            ElevatedButton(
              onPressed: _retryLevel,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('➡️ Sonraki Seviye'),
            ),
          ],
        ),
      );
    });
  }

  // ================= NAV =================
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
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const GameScreen()),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    _confettiController.dispose();
    super.dispose();
  }

  // ================= UI / GRID =================

  // Seviye arttıkça kartı içerde ufalatan ölçek (0.80..0.95 arası)
  double _cardScaleForLevel(int level) {
    final s = 0.95 - (level - 1) * 0.025; // her seviye ~%2.5 küçült
    if (s < 0.80) return 0.80;
    if (s > 0.95) return 0.95;
    return s;
  }

  // Gerçek iç alana sığan sütunu seç (taşma yok)
  int _pickColumnsFit({
    required double innerWidth,
    required double innerHeight,
    required int totalCards,
    double spacing = 8.0,
    double outerPadding = 8.0,
    int minCols = 2,
    int maxCols = 12,
  }) {
    final availW = _max0(innerWidth - outerPadding * 2);
    final availH = _max0(innerHeight - outerPadding * 2);

    int bestCols = minCols;
    double bestCell = -1;

    for (int cols = minCols; cols <= maxCols; cols++) {
      final rows = (totalCards / cols).ceil();
      final cellW = (availW - spacing * (cols - 1)) / cols;
      if (cellW <= 0) continue;

      final cellH = cellW; // kare
      final requiredHeight = rows * cellH + (rows - 1) * spacing + outerPadding * 2;

      if (requiredHeight <= innerHeight + 0.1) {
        if (cellW > bestCell) {
          bestCell = cellW;
          bestCols = cols;
        }
      }
    }
    // hiçbiri sığmazsa: yine de maksimum sütunu ver (en küçük hücre)
    return bestCell > 0 ? bestCols : maxCols;
  }

  double _max0(double v) => v < 0 ? 0 : v;

  @override
  Widget build(BuildContext context) {
    final level = UserDataService.getLevel();
    final totalCards = cards.length;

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
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('⭐ Seviye $level',
                              style: const TextStyle(color: Colors.white, fontSize: 18)),
                          Row(
                            children: [
                              Text('⏱️ $timeLeft sn',
                                  style: const TextStyle(color: Colors.white, fontSize: 18)),
                              const SizedBox(width: 8),
                              _powerUpButton(Icons.add_alarm, "+10s", Colors.orange, _buyExtraTime),
                              const SizedBox(width: 6),
                              _powerUpButton(Icons.bolt, "⚡", Colors.blueAccent, _buyAutoMatch),
                            ],
                          ),
                          Text('💰 ${UserDataService.getCoins()}',
                              style: const TextStyle(color: Colors.white, fontSize: 18)),
                        ],
                      ),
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
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final maxW = constraints.maxWidth;
                            final maxH = constraints.maxHeight;

                            // Daha fazla sıkışma için yüksek seviyelerde spacing'i de azalt
                            final baseSpacing = 8.0;
                            final spacing = level >= 6 ? 6.0 : baseSpacing;
                            const gridOuterPad = 8.0;

                            final cols = _pickColumnsFit(
                              innerWidth: maxW,
                              innerHeight: maxH,
                              totalCards: totalCards,
                              spacing: spacing,
                              outerPadding: gridOuterPad,
                              minCols: 2,
                              maxCols: 12,
                            );

                            final scale = _cardScaleForLevel(level);

                            return GridView.builder(
                              padding: const EdgeInsets.all(gridOuterPad),
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: totalCards,
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                mainAxisSpacing: spacing,
                                crossAxisSpacing: spacing,
                                childAspectRatio: 1,
                              ),
                              itemBuilder: (context, index) => AspectRatio(
                                aspectRatio: 1,
                                child: FractionallySizedBox(
                                  widthFactor: scale,
                                  heightFactor: scale,
                                  child: GameCard(
                                    card: cards[index],
                                    onTap: () => _adUiLocked ? null : _onCardTap(cards[index]),
                                  ),
                                ),
                              ),
                            );
                          },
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
                                color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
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
        if (_adUiLocked) ...[
          const ModalBarrier(dismissible: false, color: Colors.black26),
          const Center(child: CircularProgressIndicator()),
        ],
      ],
    );
  }

  Widget _powerUpButton(IconData icon, String label, Color color, VoidCallback onPressed) {
    return InkWell(
      onTap: _adUiLocked ? null : onPressed,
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

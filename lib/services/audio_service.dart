import 'package:audioplayers/audioplayers.dart';

class AudioService {
  static final AudioPlayer _bgPlayer = AudioPlayer();
  static final AudioPlayer _effectPlayer = AudioPlayer();
  static bool _musicEnabled = true;
  static bool _effectsEnabled = true;
  static bool _isMuted = false;

  /// Getters
  static bool get isMuted => _isMuted;
  static bool get effectsEnabled => _effectsEnabled;

  /// 🎵 Arka plan müziğini başlat
  static Future<void> playBackgroundMusic() async {
    if (!_musicEnabled || _isMuted) return;
    try {
      await _bgPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgPlayer.play(AssetSource('sounds/background.mp3'));
    } catch (e) {
      print('🎧 Background music error: $e');
    }
  }

  /// 🔊 Efekt sesi çal (örnek: win, fail, click)
  static Future<void> playEffect(String name) async {
    if (!_effectsEnabled || _isMuted) return;
    try {
      await _effectPlayer.play(AssetSource('sounds/$name.mp3'));
    } catch (e) {
      print('🔊 Effect error: $e');
    }
  }

  /// 🔇 Tüm sesleri sustur / geri aç
  static void toggleMute() {
    _isMuted = !_isMuted;
    if (_isMuted) {
      _bgPlayer.pause();
      _effectPlayer.pause();
    } else {
      playBackgroundMusic();
    }
  }

  /// 🎚️ Müziği aç/kapat
  static void toggleMusic() {
    _musicEnabled = !_musicEnabled;
    if (_musicEnabled && !_isMuted) {
      playBackgroundMusic();
    } else {
      _bgPlayer.stop();
    }
  }

  /// 🎮 Efektleri aç/kapat
  static void toggleEffects() {
    _effectsEnabled = !_effectsEnabled;
  }

  /// 🧹 Temizlik
  static Future<void> stopAll() async {
    await _bgPlayer.stop();
    await _effectPlayer.stop();
  }
}

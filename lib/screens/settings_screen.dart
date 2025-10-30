import 'package:flutter/material.dart';
import '../services/audio_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool music = !AudioService.isMuted;
  bool effects = AudioService.effectsEnabled;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("⚙️ Ayarlar"),
        backgroundColor: Colors.green[700],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            SwitchListTile(
              title: const Text("🎵 Arka Plan Müziği"),
              value: music,
              onChanged: (v) {
                setState(() {
                  music = v;
                  AudioService.toggleMute();
                });
              },
            ),
            SwitchListTile(
              title: const Text("🔊 Ses Efektleri"),
              value: effects,
              onChanged: (v) {
                setState(() {
                  effects = v;
                  AudioService.toggleEffects();
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}

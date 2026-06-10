import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'dart:math';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioPlayer _bgPlayer = AudioPlayer();
  bool _musicMuted = false;
  double _volume = 0.45;

  bool get isMuted => _musicMuted;

  Future<void> playGood() async {
    HapticFeedback.lightImpact();
    // Use system sound as fallback
    await SystemSound.play(SystemSoundType.click);
  }

  Future<void> playBad() async {
    HapticFeedback.heavyImpact();
    await SystemSound.play(SystemSoundType.alert);
  }

  Future<void> playTap() async {
    HapticFeedback.selectionClick();
  }

  Future<void> loadBackgroundMusic(String filePath) async {
    try {
      await _bgPlayer.setSource(DeviceFileSource(filePath));
      await _bgPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgPlayer.setVolume(_volume);
    } catch (_) {}
  }

  Future<void> startBackgroundMusic() async {
    if (_musicMuted) return;
    try {
      await _bgPlayer.resume();
    } catch (_) {}
  }

  Future<void> stopBackgroundMusic() async {
    try {
      await _bgPlayer.pause();
    } catch (_) {}
  }

  void toggleMute() {
    _musicMuted = !_musicMuted;
    if (_musicMuted) {
      stopBackgroundMusic();
    } else {
      startBackgroundMusic();
    }
  }

  void setVolume(double vol) {
    _volume = vol.clamp(0.0, 1.0);
    _bgPlayer.setVolume(_volume);
  }

  void dispose() {
    _bgPlayer.dispose();
  }
}

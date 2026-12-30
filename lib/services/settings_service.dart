import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/jersey_copy.dart';

class SettingsService extends ChangeNotifier {
  static const _volumeKey = 'copy_volume';
  static const _rollKey = 'roll_word';

  CopyVolume volume = CopyVolume.fullJersey;
  RollWord roll = RollWord.porkRoll;
  bool loaded = false;

  JerseyCopy get copy => JerseyCopy(volume: volume, roll: roll);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    volume = prefs.getString(_volumeKey) == 'mild'
        ? CopyVolume.toneItDown
        : CopyVolume.fullJersey;
    roll = prefs.getString(_rollKey) == 'taylor'
        ? RollWord.taylorHam
        : RollWord.porkRoll;
    loaded = true;
    notifyListeners();
  }

  Future<void> setVolume(CopyVolume value) async {
    volume = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _volumeKey,
      value == CopyVolume.toneItDown ? 'mild' : 'full',
    );
  }

  Future<void> setRoll(RollWord value) async {
    roll = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _rollKey,
      value == RollWord.taylorHam ? 'taylor' : 'pork',
    );
  }
}

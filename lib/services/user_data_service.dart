import 'package:hive_flutter/hive_flutter.dart';

class UserDataService {
  static final _box = Hive.box('user_box');

  static int getCoins() => _box.get('coins', defaultValue: 0);
  static void addCoins(int amount) => _box.put('coins', getCoins() + amount);


  static int getLevel() => _box.get('level', defaultValue: 1);
  static void increaseLevel() => _box.put('level', getLevel() + 1);

  static int getStreak() => _box.get('streakCount', defaultValue: 0);
  static void setStreak(int value) => _box.put('streakCount', value);

  static DateTime? getLastLogin() {
    final date = _box.get('lastLogin');
    return date != null ? DateTime.parse(date) : null;
  }

  static void setLastLogin(DateTime date) =>
      _box.put('lastLogin', date.toIso8601String());
}

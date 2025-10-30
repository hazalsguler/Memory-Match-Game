import 'user_data_service.dart';

class StreakService {
  static void updateStreak() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastLogin = UserDataService.getLastLogin();

    if (lastLogin != null) {
      final last = DateTime(lastLogin.year, lastLogin.month, lastLogin.day);
      final diff = today.difference(last).inDays;

      if (diff == 1) {
        UserDataService.setStreak(UserDataService.getStreak() + 1);
      } else if (diff > 1) {
        UserDataService.setStreak(1);
      }
    } else {
      UserDataService.setStreak(1);
    }

    UserDataService.setLastLogin(now);
  }
}

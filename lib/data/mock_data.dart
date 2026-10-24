import '../models/dashboard_models.dart';

/// SAMPLE DATA ONLY.
///
/// None of these numbers or posts are real - they exist so the dashboard
/// has something to show while we build the screens. When you have a real
/// backend, replace calls to MockData with a repository (same pattern as
/// OnboardingRepository).
class MockData {
  MockData._();

  /// Posts are placed relative to today so the calendar always has
  /// something to show no matter what month you run the app in.
  static List<ScheduledPost> scheduledPosts() {
    final now = DateTime.now();
    DateTime at(int dayOffset, int hour, int minute) =>
        DateTime(now.year, now.month, now.day + dayOffset, hour, minute);

    return [
      ScheduledPost(
        platform: 'Instagram',
        caption: 'Reel · Midnight teaser',
        time: at(0, 18, 0),
      ),
      ScheduledPost(
        platform: 'TikTok',
        caption: 'Behind the song',
        time: at(0, 20, 30),
      ),
      ScheduledPost(
        platform: 'X',
        caption: 'Link in bio to stream',
        time: at(0, 21, 15),
      ),
      ScheduledPost(
        platform: 'Instagram',
        caption: 'Story · Studio check-in',
        time: at(-10, 17, 0),
      ),
      ScheduledPost(
        platform: 'Instagram',
        caption: 'Carousel · Lyric cards',
        time: at(-7, 12, 0),
      ),
      ScheduledPost(
        platform: 'TikTok',
        caption: 'Dance challenge',
        time: at(-7, 19, 0),
      ),
      ScheduledPost(
        platform: 'YouTube',
        caption: 'Short · Studio session',
        time: at(-3, 16, 0),
      ),
      ScheduledPost(
        platform: 'TikTok',
        caption: 'Teaser clip',
        time: at(4, 18, 0),
      ),
      ScheduledPost(
        platform: 'Instagram',
        caption: 'Reel · Release day',
        time: at(7, 9, 0),
      ),
    ];
  }

  static const double momentum = 0.68;

  static const List<double> tribeGrowthTrend = [
    11.9, 11.95, 12.0, 11.98, 12.1, 12.18, 12.25, 12.33, 12.4, 12.418,
  ];

  static const List<double> followerTrend = [
    11.2, 11.3, 11.5, 11.45, 11.7, 11.85, 12.0, 12.15, 12.28, 12.4,
  ];

  static const List<TopPost> topPosts = [
    TopPost(
      title: 'Midnight teaser reel',
      platform: 'Instagram',
      views: '24.1k views',
    ),
    TopPost(
      title: 'Studio session clip',
      platform: 'TikTok',
      views: '18.7k views',
    ),
  ];

  static const List<String> bestTimes = ['6 PM', '7 PM', '8 PM', '9 PM', '10 PM'];

  /// 0..1 - how strong each time slot is. Drives the chip brightness.
  static const List<double> bestTimeStrength = [0.4, 0.6, 1.0, 0.8, 0.5];
}

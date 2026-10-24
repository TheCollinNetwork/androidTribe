/// A post scheduled to go out on one platform.
class ScheduledPost {
  final String platform;
  final String caption;
  final DateTime time;

  const ScheduledPost({
    required this.platform,
    required this.caption,
    required this.time,
  });
}

/// One row in Analytics > Top posts.
class TopPost {
  final String title;
  final String platform;
  final String views;

  const TopPost({
    required this.title,
    required this.platform,
    required this.views,
  });
}

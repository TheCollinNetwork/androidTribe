import 'dart:math' as math;

/// A post scheduled to go out on one platform at one time.
class ScheduledPost {
  final String id;
  final String platform;
  final String caption;

  /// Local date and time the post is meant to go out.
  final DateTime time;

  const ScheduledPost({
    required this.id,
    required this.platform,
    required this.caption,
    required this.time,
  });

  /// Makes a new post with a fresh id.
  factory ScheduledPost.create({
    required String platform,
    required String caption,
    required DateTime time,
  }) {
    final id =
        '${DateTime.now().microsecondsSinceEpoch}-${math.Random().nextInt(1 << 20)}';
    return ScheduledPost(id: id, platform: platform, caption: caption, time: time);
  }

  ScheduledPost copyWith({String? platform, String? caption, DateTime? time}) {
    return ScheduledPost(
      id: id,
      platform: platform ?? this.platform,
      caption: caption ?? this.caption,
      time: time ?? this.time,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'platform': platform,
        'caption': caption,
        'time': time.millisecondsSinceEpoch,
      };

  factory ScheduledPost.fromJson(Map<String, dynamic> json) {
    return ScheduledPost(
      id: json['id'] as String,
      platform: json['platform'] as String,
      caption: json['caption'] as String,
      time: DateTime.fromMillisecondsSinceEpoch(json['time'] as int),
    );
  }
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

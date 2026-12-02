enum NotifType { critical, reminder, insight, security }

enum NotifFilter { all, critical, reminder }

class NotifItem {
  final String id;
  final NotifType type;
  final String title;
  final String timeLabel;
  final String body;
  final bool isUnread;
  final bool isUrgent;

  const NotifItem({
    required this.id,
    required this.type,
    required this.title,
    required this.timeLabel,
    required this.body,
    this.isUnread = false,
    this.isUrgent = false,
  });

  NotifItem copyWith({
    String? id,
    NotifType? type,
    String? title,
    String? timeLabel,
    String? body,
    bool? isUnread,
    bool? isUrgent,
  }) {
    return NotifItem(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      timeLabel: timeLabel ?? this.timeLabel,
      body: body ?? this.body,
      isUnread: isUnread ?? this.isUnread,
      isUrgent: isUrgent ?? this.isUrgent,
    );
  }

  bool matchesFilter(NotifFilter f) {
    if (f == NotifFilter.all) return true;
    if (f == NotifFilter.critical) {
      return type == NotifType.critical;
    }
    if (f == NotifFilter.reminder) {
      return type == NotifType.reminder || type == NotifType.security;
    }
    return true;
  }
}

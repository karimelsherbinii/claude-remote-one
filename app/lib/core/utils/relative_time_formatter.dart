/// "من 5 دقايق" style labels for activity times.
abstract final class RelativeTimeFormatter {
  static String format(DateTime time, {DateTime? now}) {
    final elapsed = (now ?? DateTime.now()).difference(time);
    if (elapsed.inMinutes < 1) return 'دلوقتي';
    if (elapsed.inMinutes < 60) return 'من ${elapsed.inMinutes} دقيقة';
    if (elapsed.inHours < 24) return 'من ${elapsed.inHours} ساعة';
    if (elapsed.inDays == 1) return 'امبارح';
    return 'من ${elapsed.inDays} يوم';
  }
}

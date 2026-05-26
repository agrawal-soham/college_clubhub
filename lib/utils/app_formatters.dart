import 'package:flutter/material.dart';

const List<String> _months = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

Color parseColor(dynamic value, {Color fallback = const Color(0xFF1F1F1F)}) {
  if (value is Color) {
    return value;
  }

  if (value is int) {
    return Color(value);
  }

  if (value is String) {
    try {
      var normalized = value.trim();
      if (normalized.startsWith('#')) {
        normalized = normalized.substring(1);
      }
      if (normalized.startsWith('0x') || normalized.startsWith('0X')) {
        normalized = normalized.substring(2);
      }
      if (normalized.length == 6) {
        normalized = 'FF$normalized';
      }
      if (normalized.length == 8) {
        return Color(int.parse(normalized, radix: 16));
      }
    } catch (_) {
      return fallback;
    }
  }

  return fallback;
}

List<Color> parseColorList(dynamic value, {required List<Color> fallback}) {
  if (value is List) {
    final parsed = value
        .map((color) => parseColor(color, fallback: fallback.first))
        .toList();
    if (parsed.isNotEmpty) {
      return parsed;
    }
  }

  return fallback;
}

String formatShortDate(DateTime date) {
  return '${_months[date.month - 1]} ${date.day}';
}

String formatLongDate(DateTime date) {
  return '${_months[date.month - 1]} ${date.day}, ${date.year}';
}

String formatTime(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $suffix';
}

String formatRelativeTime(DateTime timestamp) {
  final now = DateTime.now();
  final difference = now.difference(timestamp);

  if (difference.inMinutes < 1) {
    return 'Just now';
  }
  if (difference.inHours < 1) {
    return '${difference.inMinutes}m ago';
  }
  if (difference.inDays < 1) {
    return '${difference.inHours}h ago';
  }
  if (difference.inDays < 7) {
    return '${difference.inDays}d ago';
  }

  return formatShortDate(timestamp);
}

String formatRelativeTimeLong(DateTime timestamp) {
  final now = DateTime.now();
  final difference = now.difference(timestamp);

  if (difference.inMinutes < 1) {
    return 'just now';
  }
  if (difference.inHours < 1) {
    final minutes = difference.inMinutes;
    return minutes == 1 ? '1 min ago' : '$minutes min ago';
  }
  if (difference.inDays < 1) {
    final hours = difference.inHours;
    return hours == 1 ? '1 hour ago' : '$hours hours ago';
  }
  if (difference.inDays < 7) {
    final days = difference.inDays;
    return days == 1 ? '1 day ago' : '$days days ago';
  }

  return formatShortDate(timestamp);
}

String formatExpiryHint(DateTime? visibleUntil) {
  if (visibleUntil == null) {
    return '';
  }

  final now = DateTime.now();
  if (visibleUntil.isBefore(now)) {
    return 'Expired';
  }

  final difference = visibleUntil.difference(now);
  if (difference.inHours < 1) {
    final minutes = difference.inMinutes.clamp(1, 59);
    return minutes == 1 ? 'Expires in 1 min' : 'Expires in $minutes min';
  }

  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final endDay = DateTime(
    visibleUntil.year,
    visibleUntil.month,
    visibleUntil.day,
  );

  if (endDay == tomorrow) {
    return 'Expires tomorrow';
  }

  if (difference.inHours < 24) {
    final hours = difference.inHours;
    return hours == 1 ? 'Expires in 1 hour' : 'Expires in $hours hours';
  }

  if (difference.inDays < 2) {
    return 'Expires soon';
  }

  return 'Expires ${formatShortDate(visibleUntil)}';
}

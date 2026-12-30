import 'package:flutter/material.dart';

/// Reads a time saved with [timeToStorage], such as `18:5`.
TimeOfDay? timeFromStorage(String? saved) {
  final parts = (saved ?? '').split(':');
  final hour = int.tryParse(parts.first);
  final minute = int.tryParse(parts.last);
  if (parts.length != 2 || hour == null || minute == null) return null;
  return TimeOfDay(hour: hour, minute: minute);
}

String timeToStorage(TimeOfDay time) => '${time.hour}:${time.minute}';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Asks before a download is cancelled or deleted. Closes with true for yes.
class ConfirmDownloadDialog extends StatelessWidget {
  const ConfirmDownloadDialog({
    super.key,
    required this.title,
    required this.message,
    required this.noLabel,
    required this.yesLabel,
  });

  final String title;
  final String message;
  final String noLabel;
  final String yesLabel;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      backgroundColor:
          isDark ? const Color(0xFF161C1A) : const Color(0xFFF4F7F6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        title,
        style: GoogleFonts.cairo(
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white : const Color(0xFF003028),
        ),
      ),
      content: Text(
        message,
        style: TextStyle(
          color: isDark ? Colors.white70 : const Color(0xFF556660),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            noLabel,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white60 : Colors.grey[600],
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(
            yesLabel,
            style: const TextStyle(
              color: Colors.redAccent,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

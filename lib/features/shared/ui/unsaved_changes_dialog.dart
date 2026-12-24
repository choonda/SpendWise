import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Prompts the user to confirm leaving a screen when there are unsaved edits.
/// Returns `true` if the user chooses to discard changes, `false` otherwise.
Future<bool> showDiscardChangesDialog(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        'Discard changes?',
        style: GoogleFonts.outfit(
          fontWeight: FontWeight.bold,
          fontSize: 18,
          color: const Color(0xFF1F2937),
        ),
      ),
      content: Text(
        'You have unsaved changes. Are you sure you want to leave without saving?',
        style: GoogleFonts.outfit(
          fontSize: 14,
          color: const Color(0xFF4B5563),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(
            'Continue Editing',
            style: GoogleFonts.outfit(
              color: const Color(0xFF1968C3),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(
            'Discard',
            style: GoogleFonts.outfit(
              color: const Color(0xFFEF4444),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}

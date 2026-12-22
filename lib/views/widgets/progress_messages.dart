import 'package:flutter/material.dart';

/// Tells the user about XP, badges and challenges, one SnackBar for all.
void showProgressMessages(
  ScaffoldMessengerState messenger,
  List<String> messages,
) {
  if (messages.isEmpty) return;
  messenger.showSnackBar(SnackBar(content: Text(messages.join('\n'))));
}

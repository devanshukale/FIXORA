import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<String?> newVoiceNotePath() async {
  try {
    final supportDirectory = await getApplicationSupportDirectory();
    final directory = Directory('${supportDirectory.path}/fixora_voice_notes');
    if (!await directory.exists()) await directory.create(recursive: true);
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    return '${directory.path}/voice_$timestamp.m4a';
  } on FileSystemException {
    return null;
  }
}

Future<void> deleteVoiceNote(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) await file.delete();
  } on FileSystemException {
    // A previously removed voice note is safe to ignore.
  }
}

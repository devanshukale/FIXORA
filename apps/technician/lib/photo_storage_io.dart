import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Future<Directory> _photoDirectory() async {
  final supportDirectory = await getApplicationSupportDirectory();
  final directory = Directory('${supportDirectory.path}/fixora_photos');
  if (!await directory.exists()) await directory.create(recursive: true);
  return directory;
}

Future<String?> savePhoto(Uint8List bytes, String category) async {
  try {
    final directory = await _photoDirectory();
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final file = File('${directory.path}/${category}_$timestamp.photo');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  } on FileSystemException {
    return null;
  }
}

Future<Uint8List?> loadPhoto(String path) async {
  try {
    final file = File(path);
    if (!await file.exists()) return null;
    return await file.readAsBytes();
  } on FileSystemException {
    return null;
  }
}

Future<void> deletePhoto(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) await file.delete();
  } on FileSystemException {
    // Missing local images can be safely ignored.
  }
}

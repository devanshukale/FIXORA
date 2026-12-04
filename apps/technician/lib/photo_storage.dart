import 'dart:typed_data';

import 'photo_storage_stub.dart'
    if (dart.library.io) 'photo_storage_io.dart'
    as implementation;

Future<String?> savePhoto(Uint8List bytes, String category) =>
    implementation.savePhoto(bytes, category);

Future<Uint8List?> loadPhoto(String path) => implementation.loadPhoto(path);

Future<void> deletePhoto(String path) => implementation.deletePhoto(path);

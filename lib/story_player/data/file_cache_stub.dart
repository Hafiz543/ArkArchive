import 'dart:typed_data';

class FileCache {
  Future<String?> location() async => null;
  Future<void> setDirectory(String parentPath) async =>
      throw UnsupportedError('Platform saat ini tidak mendukung pemilihan direktori cache');
  Future<void> openDirectory() async => throw UnsupportedError('Platform saat ini tidak mendukung membuka direktori cache');
  Future<int> size() async => 0;
  Future<void> clear({Set<Uri> keep = const {}}) async {}
  Future<void> delete(Uri uri, {String? story}) async {}
  Future<void> deleteStory(String story) async {}
  Future<int?> sizeOf(Uri uri, {String? story}) async => null;
  Future<Uint8List?> read(
    Uri uri, {
    String? story,
    bool allowShared = true,
  }) async => null;
  Future<void> write(Uri uri, Uint8List bytes, {String? story}) async {}
  Future<Uri> playableUri(Uri uri, {String? story}) async => uri;

  Future<Uri> playableVideoUri(Uri uri, {String? story}) async => uri;

  void releaseVideoSource(Uri source) {}
}

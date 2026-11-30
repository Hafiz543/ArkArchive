/// Web 等无 dart:io 平台的更新文件后端；应用内下载不可用，
/// 更新包由浏览器或发布页获取。接口形状与 app_update_io.dart 保持一致。
Future<String?> detectAndroidAbi() async => null;

class UpdateFileStore {
  const UpdateFileStore();

  Future<String?> downloadDirectory() async => null;

  String join(String directory, String name) => '$directory/$name';

  Future<void> write(String path, Stream<List<int>> stream) async =>
      throw UnsupportedError('Platform saat ini tidak mendukung unduhan dalam aplikasi');

  Future<void> move(String from, String to) async =>
      throw UnsupportedError('Platform saat ini tidak mendukung unduhan dalam aplikasi');

  Future<void> remove(String path) async {}

  Future<String> sha256Of(String path) async =>
      throw UnsupportedError('Platform saat ini tidak mendukung verifikasi file update');

  Future<void> installApk(String path) async =>
      throw UnsupportedError('Platform saat ini tidak mendukung pemasangan paket update');

  Future<void> openFile(String path) async =>
      throw UnsupportedError('Platform saat ini tidak mendukung membuka file update');

  Future<void> reveal(String path) async =>
      throw UnsupportedError('Platform saat ini tidak mendukung membuka folder tempat file berada');
}

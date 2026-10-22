import 'package:file_picker/file_picker.dart';

class PickedAppFile {
  const PickedAppFile({
    required this.name,
    this.path,
    this.bytes,
    this.extension,
  });

  final String name;
  final String? path;
  final List<int>? bytes;
  final String? extension;

  bool get hasPreviewBytes => bytes != null && bytes!.isNotEmpty;
  bool get hasLocalPath => path != null && path!.isNotEmpty;
}

class FilePickHelper {
  FilePickHelper._();

  /// Opens the real system file manager / gallery picker.
  static Future<PickedAppFile?> pickDocument({
    bool imagesOnly = false,
  }) async {
    final result = await FilePicker.pickFiles(
      type: imagesOnly ? FileType.image : FileType.custom,
      allowedExtensions: imagesOnly
          ? null
          : const ['pdf', 'jpg', 'jpeg', 'png', 'webp', 'heic'],
      withData: true,
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) return null;
    final file = result.files.single;
    if (file.name.isEmpty) return null;

    return PickedAppFile(
      name: file.name,
      path: file.path,
      bytes: file.bytes,
      extension: file.extension,
    );
  }

  static Future<PickedAppFile?> pickImage() => pickDocument(imagesOnly: true);
}

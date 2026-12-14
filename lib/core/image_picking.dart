import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Вибране зображення: байти + оригінальна назва файлу (для розширення).
class PickedImage {
  final Uint8List bytes;
  final String name;
  const PickedImage(this.bytes, this.name);
}

/// Вибір фото через image_picker.
/// На телефоні пропонуємо камеру або галерею, у браузері та на ПК — лише
/// вибір файлу (камери там image_picker не підтримує).
/// Зображення одразу зменшується (maxWidth + imageQuality), щоб не вантажити
/// у сховище фото по 10 МБ з камери.
Future<PickedImage?> pickImage(BuildContext context) async {
  ImageSource? source = ImageSource.gallery;
  final isMobile =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  if (isMobile) {
    source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Зробити фото'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Вибрати з галереї'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }
  if (source == null) return null;

  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1600,
    imageQuality: 80,
  );
  if (file == null) return null;
  return PickedImage(await file.readAsBytes(), file.name);
}

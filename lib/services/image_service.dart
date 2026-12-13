import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ImagePickResult {
  final String? filePath;
  final String? errorMessage;
  final bool wasCancelled;

  const ImagePickResult({
    this.filePath,
    this.errorMessage,
    this.wasCancelled = false,
  });
}

class ImageService {
  final ImagePicker _picker = ImagePicker();

  /// Opens the camera or gallery, compresses the image, and copies it into
  /// permanent app storage so it survives app restarts.
  Future<ImagePickResult> pickAndSaveReceipt(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1200,
      );

      // User pressed Back without selecting or taking a photo.
      if (pickedFile == null) {
        return const ImagePickResult(wasCancelled: true);
      }

      final appDir = await getApplicationDocumentsDirectory();
      final extension = p.extension(pickedFile.path).isNotEmpty
          ? p.extension(pickedFile.path)
          : '.jpg';
      final fileName = 'receipt_${DateTime.now().millisecondsSinceEpoch}$extension';
      final permanentPath = p.join(appDir.path, fileName);

      await File(pickedFile.path).copy(permanentPath);

      return ImagePickResult(filePath: permanentPath);
    } on PlatformException catch (e) {
      if (e.code == 'camera_access_denied' || e.code == 'photo_access_denied') {
        return const ImagePickResult(
          errorMessage:
          'Permission denied. Please enable camera or photo access in phone Settings.',
        );
      }
      return ImagePickResult(
        errorMessage: 'Could not access device media (${e.code}).',
      );
    } catch (_) {
      return const ImagePickResult(
        errorMessage: 'Unable to save receipt image. Please try again.',
      );
    }
  }

  /// Safely removes an old or deleted receipt file from app storage.
  Future<void> deleteReceiptFile(String? filePath) async {
    if (filePath == null || filePath.isEmpty) return;
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors if the file was already removed externally.
    }
  }
}

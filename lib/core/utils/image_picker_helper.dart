import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:image_picker/image_picker.dart';
import 'package:injectable/injectable.dart';

import '../error/failure.dart';

@lazySingleton
class ImagePickerHelper {
  ImagePickerHelper(this._picker);

  final ImagePicker _picker;

  static const int maxImageBytes = 5 * 1024 * 1024; // 5MB
  static const Set<String> allowedExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
  };

  Future<Either<Failure, File?>> pickValidatedImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (picked == null) return const Right(null);

      final file = File(picked.path);
      final extension = picked.path.split('.').last.toLowerCase();
      if (!allowedExtensions.contains(extension)) {
        return const Left(
          ValidationFailure(
            'صيغة الصورة غير مدعومة (المسموح: jpg, jpeg, png, webp, gif)',
          ),
        );
      }

      final size = await file.length();
      if (size > maxImageBytes) {
        return const Left(
          ValidationFailure('حجم الصورة يتجاوز الحد الأقصى المسموح به (5 ميجابايت)'),
        );
      }

      return Right(file);
    } catch (_) {
      return const Left(UnknownFailure('تعذر اختيار الصورة، يرجى المحاولة مجدداً'));
    }
  }
}

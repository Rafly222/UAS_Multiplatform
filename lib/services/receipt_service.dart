import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

enum ReceiptPickStatus {
  success,
  cancelled,
  permissionDenied,
  permissionPermanentlyDenied,
  error,
}

class ReceiptPickResult {
  final ReceiptPickStatus status;
  final String? filePath;
  final String? message;

  const ReceiptPickResult({
    required this.status,
    this.filePath,
    this.message,
  });
}

/// Layanan untuk mengelola akses kamera, galeri foto, izin perangkat (permission),
/// serta penyimpanan berkas gambar bukti transaksi secara lokal.
class ReceiptService {
  ReceiptService._internal();
  static final ReceiptService instance = ReceiptService._internal();

  final ImagePicker _picker = ImagePicker();

  /// Meminta izin perangkat sesuai sumber gambar (Kamera atau Galeri)
  Future<ReceiptPickStatus?> _checkAndRequestPermission(ImageSource source) async {
    if (kIsWeb || Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      return null; // Ditangani langsung oleh browser / dialog OS desktop
    }

    if (source == ImageSource.camera) {
      final status = await Permission.camera.status;
      if (status.isGranted) return null;

      final result = await Permission.camera.request();
      if (result.isGranted) return null;
      if (result.isPermanentlyDenied) {
        return ReceiptPickStatus.permissionPermanentlyDenied;
      }
      return ReceiptPickStatus.permissionDenied;
    } else {
      // Galeri: Android 13+ menggunakan photos, versi lama menggunakan storage
      PermissionStatus status = await Permission.photos.status;
      if (!status.isGranted) {
        status = await Permission.photos.request();
      }
      if (status.isGranted || status.isLimited) return null;

      if (Platform.isAndroid) {
        final storageStatus = await Permission.storage.request();
        if (storageStatus.isGranted) return null;
        if (storageStatus.isPermanentlyDenied) {
          return ReceiptPickStatus.permissionPermanentlyDenied;
        }
      }

      if (status.isPermanentlyDenied) {
        return ReceiptPickStatus.permissionPermanentlyDenied;
      }
      return ReceiptPickStatus.permissionDenied;
    }
  }

  /// Mengambil foto bukti transaksi dari kamera atau galeri secara asinkron
  Future<ReceiptPickResult> pickReceiptImage(ImageSource source) async {
    try {
      if (!kIsWeb &&
          (Platform.isWindows || Platform.isLinux || Platform.isMacOS) &&
          source == ImageSource.camera) {
        return const ReceiptPickResult(
          status: ReceiptPickStatus.error,
          message:
              'Kamera langsung hanya didukung di perangkat mobile (Android/iOS). Silakan gunakan tombol Galeri untuk memilih gambar.',
        );
      }

      final deniedStatus = await _checkAndRequestPermission(source);
      if (deniedStatus != null) {
        return ReceiptPickResult(
          status: deniedStatus,
          message: deniedStatus == ReceiptPickStatus.permissionPermanentlyDenied
              ? 'Izin akses ditolak permanen. Silakan aktifkan di Pengaturan Aplikasi.'
              : 'Izin akses ${source == ImageSource.camera ? "kamera" : "galeri"} ditolak.',
        );
      }

      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
      );

      if (pickedFile == null) {
        return const ReceiptPickResult(
          status: ReceiptPickStatus.cancelled,
          message: 'Pemilihan gambar dibatalkan.',
        );
      }

      if (kIsWeb) {
        return ReceiptPickResult(
          status: ReceiptPickStatus.success,
          filePath: pickedFile.path,
        );
      }

      // Salin ke direktori dokumen permanen aplikasi agar tidak terhapus cache OS
      final appDir = await getApplicationDocumentsDirectory();
      final receiptsDir = Directory(p.join(appDir.path, 'receipts'));
      if (!await receiptsDir.exists()) {
        await receiptsDir.create(recursive: true);
      }

      final ext = p.extension(pickedFile.path).isNotEmpty
          ? p.extension(pickedFile.path)
          : '.jpg';
      final fileName = 'receipt_${DateTime.now().millisecondsSinceEpoch}$ext';
      final savedFile = await File(pickedFile.path).copy(
        p.join(receiptsDir.path, fileName),
      );

      return ReceiptPickResult(
        status: ReceiptPickStatus.success,
        filePath: savedFile.path,
      );
    } catch (e) {
      return ReceiptPickResult(
        status: ReceiptPickStatus.error,
        message: 'Gagal mengakses ${source == ImageSource.camera ? "kamera" : "galeri"}: $e',
      );
    }
  }
}

// lib/services/supabase_storage_service.dart
// ←←← RENAME THIS FILE TO supabase_storage_service.dart

import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants.dart';

class SupabaseStorageService {
  static const String bucketName = "deliveries"; // You create this bucket in Supabase

  static Future<String> uploadPdf(Uint8List pdfBytes, String fileName) async {
    final supabase = Supabase.instance.client;

    // Upload file
    await supabase.storage
        .from(bucketName)
        .uploadBinary(fileName, pdfBytes, fileOptions: const FileOptions(upsert: true));

    // Get public URL
    final String publicUrl = supabase.storage
        .from(bucketName)
        .getPublicUrl(fileName);

    return publicUrl;
  }
}
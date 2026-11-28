import 'dart:convert';
import 'dart:io';

/// Encodes emergency voice memos as base64 strings so they can be stored
/// directly on the Firestore alert document (no separate storage bucket).
class VoiceMemoRepository {
  VoiceMemoRepository();

  /// Reads a local .m4a file and returns it as a base64 string. Throws on
  /// read failure.
  Future<String> encodeVoiceMemo({
    required File file,
    String? uid,
  }) async {
    final bytes = await file.readAsBytes();
    return base64Encode(bytes);
  }
}
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

class StoredImage extends StatelessWidget {
  final String? value;
  final BoxFit fit;
  final Widget fallback;

  const StoredImage({
    super.key,
    required this.value,
    required this.fallback,
    this.fit = BoxFit.cover,
  });

  Uint8List? _decode() {
    final source = value;
    if (source == null || source.isEmpty) return null;
    try {
      final payload = source.contains(',') ? source.split(',').last : source;
      return base64Decode(payload);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _decode();
    if (bytes == null) return fallback;
    return Image.memory(bytes, fit: fit, errorBuilder: (_, _, _) => fallback);
  }
}

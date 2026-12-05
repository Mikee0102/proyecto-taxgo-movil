import 'dart:convert';

import 'package:flutter/painting.dart';

/// Convierte el `avatarUrl` del perfil (URL o `data:image/...;base64,...`)
/// en un ImageProvider reutilizable.
///
/// Antes el base64 se decodificaba en cada `build` y cada vez se creaba un
/// MemoryImage nuevo, así que Flutter volvía a decodificar la imagen en cada
/// reconstrucción. Aquí se guarda el provider por URL y se reduce al tamaño
/// en que se muestra.
abstract final class AvatarImage {
  static final Map<String, ImageProvider<Object>> _cache = {};
  static const _maxEntries = 8;

  static ImageProvider<Object>? provider(String? avatarUrl, {int? cacheSize}) {
    final url = avatarUrl?.trim();
    if (url == null || url.isEmpty) return null;

    final key = '$cacheSize|$url';
    final cached = _cache[key];
    if (cached != null) return cached;

    ImageProvider<Object> image;
    if (url.startsWith('data:')) {
      final separator = url.indexOf(',');
      if (separator < 0) return null;
      try {
        image = MemoryImage(base64Decode(url.substring(separator + 1)));
      } on FormatException {
        return null;
      }
    } else {
      image = NetworkImage(url);
    }

    if (cacheSize != null) {
      image = ResizeImage(image, width: cacheSize, height: cacheSize);
    }

    if (_cache.length >= _maxEntries) _cache.remove(_cache.keys.first);
    _cache[key] = image;
    return image;
  }
}

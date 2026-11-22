import 'dart:typed_data';

import 'osk_gzip_codec_web.dart'
    if (dart.library.io) 'osk_gzip_codec_io.dart' as impl;

/// Wieloplatformowy kodek GZIP (RFC 1952) działający zarówno na iOS/Android/VM (`dart:io`),
/// jak i w przeglądarce (`Flutter Web`).
abstract final class OskGzipCodec {
  /// Kompresuje surowe bajty do strumienia GZIP.
  static Uint8List encode(List<int> bytes) => impl.encodeGzip(bytes);

  /// Dekompresuje strumień GZIP z powrotem do surowych bajtów.
  static Uint8List decode(List<int> gzipBytes) => impl.decodeGzip(gzipBytes);
}

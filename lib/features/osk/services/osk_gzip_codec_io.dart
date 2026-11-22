import 'dart:io';
import 'dart:typed_data';

/// Natywna kompresja GZIP dla platform wspierających `dart:io`.
Uint8List encodeGzip(List<int> bytes) {
  return Uint8List.fromList(gzip.encode(bytes));
}

/// Natywna dekompresja GZIP dla platform wspierających `dart:io`.
Uint8List decodeGzip(List<int> gzipBytes) {
  return Uint8List.fromList(gzip.decode(gzipBytes));
}

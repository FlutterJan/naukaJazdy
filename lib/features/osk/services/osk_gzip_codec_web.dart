import 'dart:typed_data';

/// Czysto-Dartowy kodek GZIP (RFC 1952 + RFC 1951) dla Flutter Web.
///
/// Enkoder zapisuje strumień GZIP z kompresją Fixed Huffman (BTYPE=01) i prostym
/// dopasowaniem LZ77 oraz sumą CRC-32, a dekoder obsługuje wszystkie trzy tryby
/// DEFLATE (stored, fixed Huffman, dynamic Huffman) – w 100% zgodne z `dart:io` `gzip`.
Uint8List encodeGzip(List<int> bytes) {
  final BytesBuilder out = BytesBuilder(copy: false);
  // Nagłówek GZIP (RFC 1952): ID1, ID2, CM=8 (deflate), FLG=0, MTIME=0, XFL=0, OS=255.
  out.add(<int>[0x1f, 0x8b, 0x08, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xff]);

  // Strumień DEFLATE (Fixed Huffman + LZ77 dla krótkich i średnich pakietów).
  out.add(_deflateFixedHuffman(bytes));

  // Stopka GZIP: CRC32 (little-endian) + ISIZE (little-endian).
  final int crc = _crc32(bytes);
  final int len = bytes.length & 0xFFFFFFFF;
  out.add(<int>[
    crc & 0xFF,
    (crc >> 8) & 0xFF,
    (crc >> 16) & 0xFF,
    (crc >> 24) & 0xFF,
    len & 0xFF,
    (len >> 8) & 0xFF,
    (len >> 16) & 0xFF,
    (len >> 24) & 0xFF,
  ]);
  return out.toBytes();
}

/// Dekoduje dowolny poprawny strumień GZIP (wygenerowany przez `dart:io` lub Web).
Uint8List decodeGzip(List<int> gzipBytes) {
  if (gzipBytes.length < 18) {
    throw const FormatException('Strumień GZIP jest zbyt krótki.');
  }
  if (gzipBytes[0] != 0x1f || gzipBytes[1] != 0x8b || gzipBytes[2] != 0x08) {
    throw const FormatException('Nieprawidłowy nagłówek GZIP.');
  }

  final int flags = gzipBytes[3];
  int offset = 10;

  if ((flags & 0x04) != 0) {
    if (offset + 2 > gzipBytes.length) {
      throw const FormatException('Uszkodzony nagłówek GZIP (FEXTRA).');
    }
    final int xlen = gzipBytes[offset] | (gzipBytes[offset + 1] << 8);
    offset += 2 + xlen;
  }
  if ((flags & 0x08) != 0) {
    while (offset < gzipBytes.length && gzipBytes[offset] != 0) {
      offset++;
    }
    offset++;
  }
  if ((flags & 0x10) != 0) {
    while (offset < gzipBytes.length && gzipBytes[offset] != 0) {
      offset++;
    }
    offset++;
  }
  if ((flags & 0x02) != 0) {
    offset += 2;
  }
  if (offset + 8 > gzipBytes.length) {
    throw const FormatException('Uszkodzony nagłówek GZIP.');
  }

  final Uint8List decompressed = _inflateRaw(
    gzipBytes,
    offset,
    gzipBytes.length - 8,
  );

  final int footerOffset = gzipBytes.length - 8;
  final int expectedCrc = gzipBytes[footerOffset] |
      (gzipBytes[footerOffset + 1] << 8) |
      (gzipBytes[footerOffset + 2] << 16) |
      (gzipBytes[footerOffset + 3] << 24);
  final int expectedLen = gzipBytes[footerOffset + 4] |
      (gzipBytes[footerOffset + 5] << 8) |
      (gzipBytes[footerOffset + 6] << 16) |
      (gzipBytes[footerOffset + 7] << 24);

  if (_crc32(decompressed) != (expectedCrc & 0xFFFFFFFF)) {
    throw const FormatException('Błąd sumy kontrolnej CRC-32 strumienia GZIP.');
  }
  if ((decompressed.length & 0xFFFFFFFF) != (expectedLen & 0xFFFFFFFF)) {
    throw const FormatException('Nieprawidłowa długość danych GZIP.');
  }
  return decompressed;
}

class _BitWriter {
  final BytesBuilder _builder = BytesBuilder(copy: false);
  int _bitBuffer = 0;
  int _bitCount = 0;

  void writeBits(int value, int length) {
    _bitBuffer |= (value & ((1 << length) - 1)) << _bitCount;
    _bitCount += length;
    while (_bitCount >= 8) {
      _builder.addByte(_bitBuffer & 0xFF);
      _bitBuffer >>= 8;
      _bitCount -= 8;
    }
  }

  void writeBitsReversed(int value, int length) {
    int rev = 0;
    for (int i = 0; i < length; i++) {
      rev = (rev << 1) | ((value >> i) & 1);
    }
    writeBits(rev, length);
  }

  Uint8List finish() {
    if (_bitCount > 0) {
      _builder.addByte(_bitBuffer & 0xFF);
      _bitBuffer = 0;
      _bitCount = 0;
    }
    return _builder.toBytes();
  }
}

Uint8List _deflateFixedHuffman(List<int> input) {
  final _BitWriter writer = _BitWriter();
  // BFINAL = 1, BTYPE = 01 (Fixed Huffman)
  writer.writeBits(1, 1);
  writer.writeBits(1, 2);

  final Map<int, int> head = <int, int>{};
  int pos = 0;
  final int n = input.length;

  while (pos < n) {
    int bestLen = 0;
    int bestDist = 0;
    if (pos + 3 <= n) {
      final int hash =
          (input[pos] << 16) | (input[pos + 1] << 8) | input[pos + 2];
      final int? prev = head[hash];
      head[hash] = pos;
      if (prev != null && pos - prev <= 32768 && pos - prev >= 1) {
        final int dist = pos - prev;
        int matchLen = 0;
        final int maxLen = (n - pos) < 258 ? (n - pos) : 258;
        while (matchLen < maxLen &&
            input[prev + matchLen] == input[pos + matchLen]) {
          matchLen++;
        }
        if (matchLen >= 3) {
          bestLen = matchLen;
          bestDist = dist;
        }
      }
    }

    if (bestLen >= 3) {
      _writeFixedLength(writer, bestLen);
      _writeFixedDistance(writer, bestDist);
      for (int k = 1; k < bestLen && pos + k + 2 < n; k++) {
        final int h = (input[pos + k] << 16) |
            (input[pos + k + 1] << 8) |
            input[pos + k + 2];
        head[h] = pos + k;
      }
      pos += bestLen;
    } else {
      _writeFixedLiteral(writer, input[pos]);
      pos++;
    }
  }

  // End-of-block symbol 256 (7 bits: 0000000)
  writer.writeBitsReversed(0, 7);
  return writer.finish();
}

void _writeFixedLiteral(_BitWriter writer, int lit) {
  if (lit <= 143) {
    writer.writeBitsReversed(0x30 + lit, 8);
  } else {
    writer.writeBitsReversed(0x190 + (lit - 144), 9);
  }
}

void _writeFixedLength(_BitWriter writer, int length) {
  const List<int> lenBase = <int>[
    3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59,
    67, 83, 99, 115, 131, 163, 195, 227, 258,
  ];
  const List<int> lenExtra = <int>[
    0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4,
    5, 5, 5, 5, 0,
  ];
  int idx = 0;
  for (int i = lenBase.length - 1; i >= 0; i--) {
    if (length >= lenBase[i]) {
      idx = i;
      break;
    }
  }
  final int sym = 257 + idx;
  if (sym <= 279) {
    writer.writeBitsReversed(sym - 256, 7);
  } else {
    writer.writeBitsReversed(0xC0 + (sym - 280), 8);
  }
  final int extra = lenExtra[idx];
  if (extra > 0) {
    writer.writeBits(length - lenBase[idx], extra);
  }
}

void _writeFixedDistance(_BitWriter writer, int dist) {
  const List<int> distBase = <int>[
    1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513,
    769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577,
  ];
  const List<int> distExtra = <int>[
    0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10,
    11, 11, 12, 12, 13, 13,
  ];
  int idx = 0;
  for (int i = distBase.length - 1; i >= 0; i--) {
    if (dist >= distBase[i]) {
      idx = i;
      break;
    }
  }
  writer.writeBitsReversed(idx, 5);
  final int extra = distExtra[idx];
  if (extra > 0) {
    writer.writeBits(dist - distBase[idx], extra);
  }
}

class _BitReader {
  final List<int> data;
  final int end;
  int bytePos;
  int bitBuffer = 0;
  int bitCount = 0;

  _BitReader(this.data, this.bytePos, this.end);

  int readBits(int n) {
    while (bitCount < n) {
      if (bytePos >= end) {
        throw const FormatException('Nieoczekiwany koniec strumienia DEFLATE.');
      }
      bitBuffer |= data[bytePos++] << bitCount;
      bitCount += 8;
    }
    final int val = bitBuffer & ((1 << n) - 1);
    bitBuffer >>= n;
    bitCount -= n;
    return val;
  }

  void alignToByte() {
    bitBuffer = 0;
    bitCount = 0;
  }

  int readByteAligned() {
    if (bytePos >= end) {
      throw const FormatException('Nieoczekiwany koniec strumienia DEFLATE.');
    }
    return data[bytePos++];
  }
}

class _HuffmanTable {
  final List<int> counts;
  final List<int> symbols;

  _HuffmanTable(this.counts, this.symbols);

  factory _HuffmanTable.fromCodeLengths(List<int> lengths) {
    const int maxBits = 15;
    final List<int> blCount = List<int>.filled(maxBits + 1, 0);
    for (final int len in lengths) {
      if (len > 0) blCount[len]++;
    }
    final List<int> offs = List<int>.filled(maxBits + 1, 0);
    for (int bits = 1; bits < maxBits; bits++) {
      offs[bits + 1] = offs[bits] + blCount[bits];
    }
    final List<int> symbols = List<int>.filled(lengths.length, 0);
    for (int sym = 0; sym < lengths.length; sym++) {
      final int len = lengths[sym];
      if (len != 0) {
        symbols[offs[len]++] = sym;
      }
    }
    return _HuffmanTable(blCount, symbols);
  }

  int decode(_BitReader reader) {
    int code = 0;
    int first = 0;
    int index = 0;
    for (int len = 1; len <= 15; len++) {
      code |= reader.readBits(1);
      final int count = counts[len];
      if (code - count < first) {
        return symbols[index + (code - first)];
      }
      index += count;
      first += count;
      first <<= 1;
      code <<= 1;
    }
    throw const FormatException('Błędny kod Huffmana w strumieniu DEFLATE.');
  }
}

Uint8List _inflateRaw(List<int> data, int start, int end) {
  final _BitReader reader = _BitReader(data, start, end);
  final List<int> out = <int>[];

  const List<int> lenBase = <int>[
    3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59,
    67, 83, 99, 115, 131, 163, 195, 227, 258,
  ];
  const List<int> lenExtra = <int>[
    0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4,
    5, 5, 5, 5, 0,
  ];
  const List<int> distBase = <int>[
    1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513,
    769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577,
  ];
  const List<int> distExtra = <int>[
    0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10,
    11, 11, 12, 12, 13, 13,
  ];

  int bfinal = 0;
  do {
    bfinal = reader.readBits(1);
    final int btype = reader.readBits(2);
    if (btype == 0) {
      reader.alignToByte();
      final int len = reader.readByteAligned() | (reader.readByteAligned() << 8);
      final int nlen =
          reader.readByteAligned() | (reader.readByteAligned() << 8);
      if ((len ^ 0xFFFF) != nlen) {
        throw const FormatException('Błędna długość bloku nieskompresowanego.');
      }
      for (int i = 0; i < len; i++) {
        out.add(reader.readByteAligned());
      }
    } else if (btype == 1 || btype == 2) {
      late final _HuffmanTable litLenTable;
      late final _HuffmanTable distTable;
      if (btype == 1) {
        final List<int> litLengths = List<int>.filled(288, 0);
        for (int i = 0; i <= 143; i++) {
          litLengths[i] = 8;
        }
        for (int i = 144; i <= 255; i++) {
          litLengths[i] = 9;
        }
        for (int i = 256; i <= 279; i++) {
          litLengths[i] = 7;
        }
        for (int i = 280; i <= 287; i++) {
          litLengths[i] = 8;
        }
        litLenTable = _HuffmanTable.fromCodeLengths(litLengths);
        distTable = _HuffmanTable.fromCodeLengths(List<int>.filled(32, 5));
      } else {
        const List<int> clOrder = <int>[
          16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15,
        ];
        final int hlit = reader.readBits(5) + 257;
        final int hdist = reader.readBits(5) + 1;
        final int hclen = reader.readBits(4) + 4;
        final List<int> clLengths = List<int>.filled(19, 0);
        for (int i = 0; i < hclen; i++) {
          clLengths[clOrder[i]] = reader.readBits(3);
        }
        final _HuffmanTable clTable = _HuffmanTable.fromCodeLengths(clLengths);
        final List<int> allLengths = List<int>.filled(hlit + hdist, 0);
        int idx = 0;
        while (idx < hlit + hdist) {
          final int sym = clTable.decode(reader);
          if (sym < 16) {
            allLengths[idx++] = sym;
          } else if (sym == 16) {
            final int repeat = reader.readBits(2) + 3;
            final int prev = idx > 0 ? allLengths[idx - 1] : 0;
            for (int r = 0; r < repeat && idx < allLengths.length; r++) {
              allLengths[idx++] = prev;
            }
          } else if (sym == 17) {
            final int repeat = reader.readBits(3) + 3;
            idx += repeat;
          } else {
            final int repeat = reader.readBits(7) + 11;
            idx += repeat;
          }
        }
        litLenTable =
            _HuffmanTable.fromCodeLengths(allLengths.sublist(0, hlit));
        distTable = _HuffmanTable.fromCodeLengths(allLengths.sublist(hlit));
      }

      while (true) {
        final int sym = litLenTable.decode(reader);
        if (sym < 256) {
          out.add(sym);
        } else if (sym == 256) {
          break;
        } else {
          final int lenIdx = sym - 257;
          final int length = lenBase[lenIdx] + reader.readBits(lenExtra[lenIdx]);
          final int distSym = distTable.decode(reader);
          final int dist =
              distBase[distSym] + reader.readBits(distExtra[distSym]);
          for (int k = 0; k < length; k++) {
            out.add(out[out.length - dist]);
          }
        }
      }
    } else {
      throw const FormatException('Nieznany typ bloku DEFLATE.');
    }
  } while (bfinal == 0);

  return Uint8List.fromList(out);
}

int _crc32(List<int> data) {
  int crc = 0xFFFFFFFF;
  for (final int b in data) {
    crc ^= b;
    for (int i = 0; i < 8; i++) {
      if ((crc & 1) != 0) {
        crc = (crc >> 1) ^ 0xEDB88320;
      } else {
        crc >>= 1;
      }
    }
  }
  return crc ^ 0xFFFFFFFF;
}

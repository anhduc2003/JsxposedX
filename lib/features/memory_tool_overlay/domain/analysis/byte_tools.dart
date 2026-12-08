import 'dart:convert';
import 'dart:typed_data';

/// 经典 hexdump：地址 + 16 字节 + ASCII。
String formatHexDump(
  Uint8List bytes, {
  required int baseAddress,
  int bytesPerLine = 16,
  int maxLines = 64,
}) {
  final buffer = StringBuffer();
  final lines = (bytes.length / bytesPerLine).ceil();
  final limit = lines < maxLines ? lines : maxLines;
  for (var line = 0; line < limit; line++) {
    final offset = line * bytesPerLine;
    final end = (offset + bytesPerLine) < bytes.length
        ? offset + bytesPerLine
        : bytes.length;
    final slice = Uint8List.sublistView(bytes, offset, end);
    final address = (baseAddress + offset)
        .toUnsigned(64)
        .toRadixString(16)
        .padLeft(16, '0');
    final hexPart = StringBuffer();
    for (var index = 0; index < bytesPerLine; index++) {
      if (index < slice.length) {
        hexPart.write(slice[index].toRadixString(16).padLeft(2, '0'));
      } else {
        hexPart.write('  ');
      }
      if (index == 7) hexPart.write('  ');
      hexPart.write(' ');
    }
    final ascii = StringBuffer();
    for (final byte in slice) {
      ascii.write(
        byte >= 0x20 && byte < 0x7f ? String.fromCharCode(byte) : '.',
      );
    }
    buffer.writeln('$address  $hexPart |$ascii|');
  }
  if (lines > maxLines) {
    buffer.writeln('…（还有 ${lines - maxLines} 行，可用 offset 继续）');
  }
  return buffer.toString().trimRight();
}

/// 二进制模式匹配器。
///
/// 支持：
/// - hex：`DE AD BE EF` / `DEADBEEF` / `48 8B ?? 05`（`??` 为通配）
/// - text：UTF-8 / UTF-16LE
/// - regex：按 Latin-1 解码后的字节流匹配（ASCII 场景）
class ByteSearcher {
  ByteSearcher._({
    required this.label,
    required int Function(Uint8List bytes, int start) matcher,
    required this.overlap,
    this.regexPattern,
  }) : _matcher = matcher;

  final String label;
  final int Function(Uint8List bytes, int start) _matcher;
  final int overlap;
  final RegExp? regexPattern;

  factory ByteSearcher.hex(String pattern) {
    final cleaned = pattern.replaceAll(RegExp(r'\s+'), '');
    if (cleaned.isEmpty) {
      throw const FormatException('hex 模式不能为空');
    }
    if (cleaned.length.isOdd) {
      throw const FormatException('hex 模式长度必须为偶数');
    }
    final values = <int?>[];
    for (var index = 0; index < cleaned.length; index += 2) {
      final pair = cleaned.substring(index, index + 2);
      if (pair == '??' || pair == '**') {
        values.add(null);
      } else {
        final value = int.tryParse(pair, radix: 16);
        if (value == null) {
          throw FormatException('非法 hex 片段: $pair');
        }
        values.add(value);
      }
    }
    return ByteSearcher._(
      label: 'hex',
      overlap: values.length,
      matcher: (bytes, start) {
        for (
          var index = start;
          index <= bytes.length - values.length;
          index++
        ) {
          var matched = true;
          for (var offset = 0; offset < values.length; offset++) {
            final expected = values[offset];
            if (expected != null && bytes[index + offset] != expected) {
              matched = false;
              break;
            }
          }
          if (matched) return index;
        }
        return -1;
      },
    );
  }

  factory ByteSearcher.text(
    String text, {
    bool utf16le = false,
    bool caseInsensitive = false,
  }) {
    if (text.isEmpty) throw const FormatException('文本模式不能为空');
    var needle = utf16le
        ? _utf16le(text, caseInsensitive: caseInsensitive)
        : Uint8List.fromList(utf8.encode(text));
    if (!utf16le && caseInsensitive) {
      needle = Uint8List.fromList(
        needle.map((value) {
          if (value >= 0x41 && value <= 0x5a) return value + 0x20;
          return value;
        }).toList(),
      );
    }
    return ByteSearcher._(
      label: utf16le ? 'text-utf16le' : 'text',
      overlap: needle.length,
      matcher: (() {
        Uint8List? cachedInput;
        Uint8List? cachedLowered;
        return (Uint8List bytes, int start) {
          var haystack = bytes;
          if (!utf16le && caseInsensitive) {
            if (!identical(cachedInput, bytes)) {
              cachedInput = bytes;
              cachedLowered = _lowerAscii(bytes);
            }
            haystack = cachedLowered!;
          }
          return _indexOf(haystack, needle, start);
        };
      })(),
    );
  }

  factory ByteSearcher.regex(RegExp pattern) {
    return ByteSearcher._(
      label: 'regex',
      overlap: 64,
      regexPattern: pattern,
      matcher: (bytes, start) {
        final text = latin1.decode(
          Uint8List.sublistView(bytes, start),
          allowInvalid: true,
        );
        final match = pattern.firstMatch(text);
        return match == null ? -1 : start + match.start;
      },
    );
  }

  /// 在 [chunk] 中查找全部命中起点。
  Iterable<int> allMatches(Uint8List chunk) sync* {
    var cursor = 0;
    while (cursor < chunk.length) {
      final index = _matcher(chunk, cursor);
      if (index < 0) return;
      yield index;
      cursor = index + 1;
    }
  }

  static Uint8List _lowerAscii(Uint8List bytes) {
    final copy = Uint8List(bytes.length);
    for (var index = 0; index < bytes.length; index++) {
      final value = bytes[index];
      copy[index] = value >= 0x41 && value <= 0x5a ? value + 0x20 : value;
    }
    return copy;
  }

  static Uint8List _utf16le(String text, {required bool caseInsensitive}) {
    final builder = BytesBuilder(copy: false);
    for (final unit in text.codeUnits) {
      var value = unit;
      if (caseInsensitive && value >= 0x41 && value <= 0x5a) {
        value += 0x20;
      }
      builder.addByte(value & 0xff);
      builder.addByte((value >> 8) & 0xff);
    }
    return builder.takeBytes();
  }

  static int _indexOf(Uint8List haystack, Uint8List needle, int start) {
    if (needle.isEmpty || haystack.length < needle.length) return -1;
    final first = needle[0];
    final max = haystack.length - needle.length;
    for (var index = start; index <= max; index++) {
      if (haystack[index] != first) continue;
      var matched = true;
      for (var offset = 1; offset < needle.length; offset++) {
        if (haystack[index + offset] != needle[offset]) {
          matched = false;
          break;
        }
      }
      if (matched) return index;
    }
    return -1;
  }
}

class ScanHit {
  const ScanHit({
    required this.address,
    required this.regionStart,
    required this.regionPerms,
    this.snippet,
  });

  final int address;
  final int regionStart;
  final String regionPerms;
  final String? snippet;
}

class UnicodeStringHit {
  const UnicodeStringHit({
    required this.address,
    required this.value,
    required this.regionStart,
  });

  final int address;
  final String value;
  final int regionStart;
}

/// 从字节块中提取 UTF-16LE 可打印字符串。
///
/// Unity 的 `Il2CppString` / l10n 文本按 2 字节对齐，因此这里只扫描偶偏移，
/// 避免奇偏移把正常字符串拆成一堆伪字符。返回按偏移排序的结果。
List<({int offset, String value})> extractUtf16leStrings(
  Uint8List bytes, {
  int minLength = 6,
  int maxLength = 4096,
}) {
  final found = <({int offset, String value})>[];
  var index = 0;
  while (index + 1 < bytes.length) {
    if (!_isPrintableUnit(_unitAt(bytes, index))) {
      index += 2;
      continue;
    }
    final start = index;
    final buffer = StringBuffer();
    while (index + 1 < bytes.length &&
        buffer.length < maxLength &&
        _isPrintableUnit(_unitAt(bytes, index))) {
      buffer.writeCharCode(_unitAt(bytes, index));
      index += 2;
    }
    final value = buffer.toString().trimRight();
    if (value.length >= minLength) {
      found.add((offset: start, value: value));
    }
    if (index == start) index += 2;
  }
  return found;
}

int _unitAt(Uint8List bytes, int offset) =>
    (bytes[offset] | (bytes[offset + 1] << 8)) & 0xffff;

bool _isPrintableUnit(int value) =>
    (value >= 0x20 && value < 0x7f) ||
    value == 0x09 ||
    (value >= 0xa0 && value <= 0x1ff) ||
    (value >= 0x400 && value <= 0x4ff) ||
    (value >= 0xe00 && value <= 0xe7f) ||
    (value >= 0x1e00 && value <= 0x1eff) ||
    (value >= 0x3000 && value <= 0x30ff) ||
    (value >= 0x4e00 && value <= 0x9fff) ||
    (value >= 0xac00 && value <= 0xd7a3);

/// 读取一个以 0 结尾的 UTF-8 字符串。
String readCString(Uint8List bytes, {int offset = 0, int maxLength = 4096}) {
  if (offset < 0 || offset >= bytes.length) return '';
  var cursor = offset;
  final limit = bytes.length < offset + maxLength
      ? bytes.length
      : offset + maxLength;
  while (cursor < limit && bytes[cursor] != 0) {
    cursor++;
  }
  return utf8.decode(
    Uint8List.sublistView(bytes, offset, cursor),
    allowMalformed: true,
  );
}

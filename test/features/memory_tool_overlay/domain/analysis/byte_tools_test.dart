import 'dart:convert';
import 'dart:typed_data';

import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/byte_tools.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatHexDump', () {
    test('地址、hex 与 ASCII 对齐', () {
      final bytes = Uint8List.fromList(utf8.encode('Hello, world!  12345678'));
      final dump = formatHexDump(bytes, baseAddress: 0x1000);
      final lines = dump.split('\n');
      expect(lines.first, startsWith('0000000000001000  48 65 6c 6c 6f'));
      expect(lines.first, contains('|Hello, world!  1|'));
      expect(dump, contains('32 33 34 35 36 37 38'));
    });

    test('分页上限与提示', () {
      final bytes = Uint8List(64);
      final dump = formatHexDump(bytes, baseAddress: 0, maxLines: 2);
      expect(dump, contains('还有 2 行'));
      expect(dump.split('\n').length, 3);
    });
  });

  group('ByteSearcher', () {
    test('hex 通配符匹配', () {
      final bytes = Uint8List.fromList([0x48, 0x8b, 0x05, 0x11, 0x48, 0x8b]);
      final searcher = ByteSearcher.hex('48 8B ?? 11');
      expect(searcher.allMatches(bytes), [0]);
      expect(ByteSearcher.hex('48??05').allMatches(bytes), [0]);
      expect(ByteSearcher.hex('DEAD').allMatches(bytes), isEmpty);
    });

    test('text 大小写敏感/不敏感', () {
      final bytes = Uint8List.fromList(utf8.encode('abcABCabc'));
      expect(ByteSearcher.text('ABC').allMatches(bytes), [3]);
      expect(
        ByteSearcher.text('abc', caseInsensitive: true).allMatches(bytes),
        [0, 3, 6],
      );
    });

    test('UTF-16LE 文本匹配', () {
      final text = 'Состояние';
      final bytes = BytesBuilder();
      for (final unit in text.codeUnits) {
        bytes.addByte(unit & 0xff);
        bytes.addByte((unit >> 8) & 0xff);
      }
      final haystack = Uint8List.fromList([
        0x00,
        0x00,
        ...bytes.takeBytes(),
        0x00,
      ]);
      final searcher = ByteSearcher.text(text, utf16le: true);
      expect(searcher.allMatches(haystack), [2]);
    });

    test('regex 匹配', () {
      final bytes = Uint8List.fromList(utf8.encode('foo=123; bar=9;'));
      final searcher = ByteSearcher.regex(RegExp(r'bar=\d+'));
      expect(searcher.allMatches(bytes), [9]);
    });

    test('非法 hex 抛出 FormatException', () {
      expect(() => ByteSearcher.hex('4'), throwsA(isA<FormatException>()));
      expect(() => ByteSearcher.hex('ZZ'), throwsA(isA<FormatException>()));
    });
  });

  group('UTF-16LE / CString 工具', () {
    test('提取 UTF-16LE 字符串', () {
      Uint8List encode(String value) {
        final builder = BytesBuilder();
        for (final unit in value.codeUnits) {
          builder.addByte(unit & 0xff);
          builder.addByte((unit >> 8) & 0xff);
        }
        return builder.takeBytes();
      }

      final bytes = Uint8List.fromList([
        0x01,
        0x02,
        ...encode('HelloGame'),
        0x00,
        0x00,
        ...encode('x'),
        0x00,
        0x00,
        ...encode('Người chơi'),
        0x00,
        0x00,
      ]);
      final strings = extractUtf16leStrings(bytes, minLength: 3);
      expect(strings.map((item) => item.value), ['HelloGame', 'Người chơi']);
      expect(strings.first.offset, 2);
    });

    test('readCString 截断到 0 结尾', () {
      final bytes = Uint8List.fromList(
        utf8.encode('abc${String.fromCharCode(0)}def'),
      );
      expect(readCString(bytes), 'abc');
      expect(readCString(bytes, offset: 4), 'def');
      expect(readCString(bytes, offset: 99), '');
    });
  });
}

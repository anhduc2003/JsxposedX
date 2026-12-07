import 'dart:typed_data';

import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/elf_image.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/build_elf.dart';

void main() {
  group('ElfImage.parse（ELF64）', () {
    late Uint8List bytes;
    late ElfImage elf;

    setUp(() {
      bytes = buildTestElf64();
      elf = ElfImage.parse(bytes);
    });

    test('头部字段', () {
      expect(elf.bitness, 64);
      expect(elf.endian, Endian.little);
      expect(elf.typeName, 'ET_DYN');
      expect(elf.machineName, 'AArch64');
      expect(elf.entryPoint, 0x1200);
      expect(elf.programHeaderOffset, 0x40);
      expect(elf.sectionHeaderOffset, 0x600);
      expect(elf.fileLength, 0x2000);
      expect(elf.segments, hasLength(2));
      expect(elf.loadSegments, hasLength(2));
      expect(elf.sections, hasLength(4));
    });

    test('section 名称与属性', () {
      final names = elf.sections.map((section) => section.name).toList();
      expect(names, containsAll(['.dynsym', '.dynstr', '.shstrtab']));
      final dynsym = elf.sections.firstWhere(
        (section) => section.name == '.dynsym',
      );
      expect(dynsym.type, 11);
      expect(dynsym.entrySize, 24);
      expect(dynsym.size, 3 * 24);
    });

    test('导出 / 导入符号与解析', () {
      expect(elf.exports, hasLength(1));
      expect(elf.exports.single.name, 'il2cpp_init');
      expect(elf.exports.single.value, 0x1200);
      expect(elf.exports.single.size, 0x40);
      expect(elf.exports.single.isFunction, isTrue);

      expect(elf.imports, hasLength(1));
      expect(elf.imports.single.name, 'malloc');
      expect(elf.imports.single.isUndefined, isTrue);

      expect(elf.resolveSymbol('il2cpp_init')!.value, 0x1200);
      expect(elf.resolveSymbol('il2cpp', exact: false)!.name, 'il2cpp_init');
      expect(elf.resolveSymbol('nope'), isNull);
    });

    test('RVA / 文件偏移换算', () {
      expect(elf.rvaToAddress(0x1200, base: 0x7000000000), 0x7000001200);
      expect(elf.addressToRva(0x7000001200, base: 0x7000000000), 0x1200);
      expect(elf.rvaToFileOffset(0x1200), 0x1200);
      expect(elf.fileOffsetToRva(0x200), 0x200);
      expect(elf.rvaToFileOffset(0x1ffffff), isNull);
      final second = elf.segmentForVirtualAddress(0x1100)!;
      expect(second.virtualAddress, 0x1000);
      expect(second.permString, 'r-x');
    });

    test('非 ELF 输入抛出 FormatException', () {
      expect(
        () => ElfImage.parse(Uint8List.fromList([1, 2, 3, 4])),
        throwsA(isA<FormatException>()),
      );
      final badMagic = Uint8List.fromList(bytes);
      badMagic[1] = 0;
      expect(() => ElfImage.parse(badMagic), throwsA(isA<FormatException>()));
    });
  });

  test('ElfImage.load 分块读取与直接解析结果一致', () async {
    final bytes = buildTestElf64();
    final reads = <({int offset, int length})>[];
    final elf = await ElfImage.load(
      fileLength: bytes.length,
      read: (offset, length) async {
        reads.add((offset: offset, length: length));
        final end = (offset + length).clamp(0, bytes.length);
        return Uint8List.sublistView(bytes, offset, end);
      },
    );
    expect(elf.exports.single.name, 'il2cpp_init');
    expect(elf.sections.map((section) => section.name), contains('.dynsym'));
    // 只读取解析所需的小区块，而不是整个文件。
    expect(reads.length, lessThan(10));
    expect(
      reads.map((read) => read.length).reduce((a, b) => a + b),
      lessThan(bytes.length),
    );
  });
}

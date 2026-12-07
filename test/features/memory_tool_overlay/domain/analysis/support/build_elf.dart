import 'dart:typed_data';

/// 构造一个最小但结构完整的 ELF64（AArch64、小端、ET_DYN）用于单测。
///
/// 布局：
/// - 0x000 ehdr
/// - 0x040 phdr（2 个 PT_LOAD）
/// - 0x200 .dynsym（3 个符号）
/// - 0x400 .dynstr
/// - 0x500 .shstrtab
/// - 0x600 shdr（4 个 section）
Uint8List buildTestElf64() {
  final bytes = Uint8List(0x2000);
  final data = ByteData.sublistView(bytes);

  void writeCString(int offset, String value) {
    final encoded = value.codeUnits;
    for (var index = 0; index < encoded.length; index++) {
      bytes[offset + index] = encoded[index];
    }
  }

  // ── ehdr ──
  bytes[0] = 0x7f;
  bytes[1] = 0x45;
  bytes[2] = 0x4c;
  bytes[3] = 0x46;
  bytes[4] = 2; // ELFCLASS64
  bytes[5] = 1; // LE
  bytes[6] = 1; // version
  data.setUint16(16, 3, Endian.little); // e_type = ET_DYN
  data.setUint16(18, 183, Endian.little); // EM_AARCH64
  data.setUint32(20, 1, Endian.little);
  data.setUint64(24, 0x1200, Endian.little); // entry
  data.setUint64(32, 0x40, Endian.little); // phoff
  data.setUint64(40, 0x600, Endian.little); // shoff
  data.setUint32(48, 0, Endian.little);
  data.setUint16(52, 64, Endian.little); // ehsize
  data.setUint16(54, 56, Endian.little); // phentsize
  data.setUint16(56, 2, Endian.little); // phnum
  data.setUint16(58, 64, Endian.little); // shentsize
  data.setUint16(60, 4, Endian.little); // shnum
  data.setUint16(62, 3, Endian.little); // shstrndx

  // ── program headers ──
  void writeProgramHeader(
    int index, {
    required int type,
    required int flags,
    required int offset,
    required int vaddr,
    required int filesz,
    required int memsz,
    required int align,
  }) {
    final base = 0x40 + index * 56;
    data.setUint32(base, type, Endian.little);
    data.setUint32(base + 4, flags, Endian.little);
    data.setUint64(base + 8, offset, Endian.little);
    data.setUint64(base + 16, vaddr, Endian.little);
    data.setUint64(base + 24, vaddr, Endian.little);
    data.setUint64(base + 32, filesz, Endian.little);
    data.setUint64(base + 40, memsz, Endian.little);
    data.setUint64(base + 48, align, Endian.little);
  }

  writeProgramHeader(
    0,
    type: 1,
    flags: 4,
    offset: 0,
    vaddr: 0,
    filesz: 0x1000,
    memsz: 0x1000,
    align: 0x1000,
  );
  writeProgramHeader(
    1,
    type: 1,
    flags: 5,
    offset: 0x1000,
    vaddr: 0x1000,
    filesz: 0x1000,
    memsz: 0x1000,
    align: 0x1000,
  );
  // ── .dynstr ──
  writeCString(0x400, '\u0000il2cpp_init\u0000malloc\u0000');
  const il2cppNameOffset = 1;
  const mallocNameOffset = 13;

  // ── .dynsym ──
  void writeSymbol(
    int index, {
    required int nameOffset,
    required int info,
    required int shndx,
    required int value,
    required int size,
  }) {
    final base = 0x200 + index * 24;
    data.setUint32(base, nameOffset, Endian.little);
    bytes[base + 4] = info & 0xff;
    bytes[base + 5] = 0;
    data.setUint16(base + 6, shndx, Endian.little);
    data.setUint64(base + 8, value, Endian.little);
    data.setUint64(base + 16, size, Endian.little);
  }

  writeSymbol(0, nameOffset: 0, info: 0, shndx: 0, value: 0, size: 0);
  writeSymbol(
    1,
    nameOffset: il2cppNameOffset,
    info: (1 << 4) | 2,
    shndx: 1,
    value: 0x1200,
    size: 0x40,
  );
  writeSymbol(
    2,
    nameOffset: mallocNameOffset,
    info: (1 << 4) | 2,
    shndx: 0,
    value: 0,
    size: 0,
  );

  // ── .shstrtab ──
  writeCString(0x500, '\u0000.dynsym\u0000.dynstr\u0000.shstrtab\u0000');

  // ── section headers ──
  void writeSectionHeader(
    int index, {
    required int nameOffset,
    required int type,
    required int flags,
    required int addr,
    required int offset,
    required int size,
    required int link,
    required int entsize,
  }) {
    final base = 0x600 + index * 64;
    data.setUint32(base, nameOffset, Endian.little);
    data.setUint32(base + 4, type, Endian.little);
    data.setUint64(base + 8, flags, Endian.little);
    data.setUint64(base + 16, addr, Endian.little);
    data.setUint64(base + 24, offset, Endian.little);
    data.setUint64(base + 32, size, Endian.little);
    data.setUint32(base + 40, link, Endian.little);
    data.setUint32(base + 44, 0, Endian.little);
    data.setUint64(base + 48, 8, Endian.little);
    data.setUint64(base + 56, entsize, Endian.little);
  }

  writeSectionHeader(
    0,
    nameOffset: 0,
    type: 0,
    flags: 0,
    addr: 0,
    offset: 0,
    size: 0,
    link: 0,
    entsize: 0,
  );
  writeSectionHeader(
    1,
    nameOffset: 1,
    type: 11,
    flags: 2,
    addr: 0x200,
    offset: 0x200,
    size: 3 * 24,
    link: 2,
    entsize: 24,
  );
  writeSectionHeader(
    2,
    nameOffset: 9,
    type: 3,
    flags: 2,
    addr: 0x400,
    offset: 0x400,
    size: 20,
    link: 0,
    entsize: 0,
  );
  writeSectionHeader(
    3,
    nameOffset: 17,
    type: 3,
    flags: 0,
    addr: 0,
    offset: 0x500,
    size: 27,
    link: 0,
    entsize: 0,
  );

  return bytes;
}

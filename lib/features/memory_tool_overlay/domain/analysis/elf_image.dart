import 'dart:convert';
import 'dart:typed_data';

/// ELF 字节来源抽象：可以来自整块内存，也可以来自按需读取的设备文件。
///
/// 解析器只会请求头部、program header、section header、
/// `shstrtab`、符号表与符号字符串表这几块，因此大模块也不会被整体读入。
abstract class ElfDataSource {
  int get length;

  /// 读取 [offset, offset+length)；越界部分以 0 补齐。
  Uint8List read(int offset, int length);
}

class MemoryElfDataSource implements ElfDataSource {
  MemoryElfDataSource(this.bytes);

  final Uint8List bytes;

  @override
  int get length => bytes.length;

  @override
  Uint8List read(int offset, int length) {
    if (offset >= bytes.length || length <= 0) return Uint8List(0);
    final end = (offset + length).clamp(0, bytes.length);
    return Uint8List.sublistView(bytes, offset, end);
  }
}

class _CachedChunk {
  const _CachedChunk(this.offset, this.bytes);

  final int offset;
  final Uint8List bytes;

  bool covers(int start, int end) =>
      start >= offset && end <= offset + bytes.length;
}

/// 预取后的 ELF 数据源：只保留解析所需区块，避免把上百 MB 的 so 整块读入。
class PrefetchedElfDataSource implements ElfDataSource {
  PrefetchedElfDataSource(this.length, this._chunks);

  @override
  final int length;

  final List<_CachedChunk> _chunks;

  @override
  Uint8List read(int offset, int size) {
    if (size <= 0 || offset >= length) return Uint8List(0);
    final end = (offset + size).clamp(0, length);
    for (final chunk in _chunks) {
      if (chunk.covers(offset, end)) {
        final start = offset - chunk.offset;
        return Uint8List.sublistView(
          chunk.bytes,
          start,
          start + (end - offset),
        );
      }
    }
    // 跨块或未预取：按块拼接。
    final builder = BytesBuilder(copy: false);
    var cursor = offset;
    while (cursor < end) {
      _CachedChunk? hit;
      for (final chunk in _chunks) {
        if (cursor >= chunk.offset &&
            cursor < chunk.offset + chunk.bytes.length) {
          hit = chunk;
          break;
        }
      }
      if (hit == null) return builder.takeBytes();
      final localStart = cursor - hit.offset;
      final take = (hit.bytes.length - localStart) < (end - cursor)
          ? hit.bytes.length - localStart
          : end - cursor;
      builder.add(
        Uint8List.sublistView(hit.bytes, localStart, localStart + take),
      );
      cursor += take;
    }
    return builder.takeBytes();
  }
}

/// 解析 ELF 所需的区块读取计划。
class ElfPrefetchPlan {
  const ElfPrefetchPlan({required this.length, required this.ranges});

  final int length;
  final List<({int offset, int length})> ranges;
}

class ElfImage {
  ElfImage._({
    required this.bitness,
    required this.endian,
    required this.type,
    required this.machine,
    required this.entryPoint,
    required this.programHeaderOffset,
    required this.sectionHeaderOffset,
    required this.fileLength,
    required this.segments,
    required this.sections,
    required this.symbols,
  });

  final int bitness;
  final Endian endian;
  final int type;
  final int machine;
  final int entryPoint;
  final int programHeaderOffset;
  final int sectionHeaderOffset;
  final int fileLength;
  final List<ElfSegment> segments;
  final List<ElfSection> sections;
  final List<ElfSymbol> symbols;

  bool get is64Bit => bitness == 64;

  String get typeName => switch (type) {
    0 => 'ET_NONE',
    1 => 'ET_REL',
    2 => 'ET_EXEC',
    3 => 'ET_DYN',
    4 => 'ET_CORE',
    _ => 'ET_0x${type.toRadixString(16)}',
  };

  String get machineName => switch (machine) {
    3 => 'x86',
    8 => 'MIPS',
    40 => 'ARM',
    62 => 'x86_64',
    183 => 'AArch64',
    243 => 'RISC-V',
    _ => 'EM_0x${machine.toRadixString(16)}',
  };

  bool get isSharedObjectOrPie => type == 3;

  List<ElfSegment> get loadSegments => [
    for (final segment in segments)
      if (segment.type == 1) segment,
  ]..sort((left, right) => left.virtualAddress.compareTo(right.virtualAddress));

  List<ElfSymbol> get exports => [
    for (final symbol in symbols)
      if (!symbol.isUndefined && symbol.value != 0) symbol,
  ];

  List<ElfSymbol> get imports => [
    for (final symbol in symbols)
      if (symbol.isUndefined && symbol.name.isNotEmpty) symbol,
  ];

  /// 文件中最长可达偏移，dump 时用来确定目标文件大小。
  int get fileExtent {
    var extent = fileLength;
    for (final segment in segments) {
      final end = segment.offset + segment.fileSize;
      if (end > extent) extent = end;
    }
    for (final section in sections) {
      if (section.isNoBits) continue;
      final end = section.offset + section.size;
      if (end > extent) extent = end;
    }
    return extent;
  }

  ElfSegment? segmentForVirtualAddress(int virtualAddress) {
    for (final segment in loadSegments) {
      if (virtualAddress >= segment.virtualAddress &&
          virtualAddress < segment.virtualAddress + segment.memorySize) {
        return segment;
      }
    }
    return null;
  }

  int rvaToAddress(int rva, {required int base}) => base + rva;

  int addressToRva(int address, {required int base}) => address - base;

  int? fileOffsetToRva(int fileOffset) {
    for (final segment in loadSegments) {
      if (fileOffset >= segment.offset &&
          fileOffset < segment.offset + segment.fileSize) {
        return segment.virtualAddress + (fileOffset - segment.offset);
      }
    }
    for (final section in sections) {
      if (section.isNoBits || section.size == 0) continue;
      if (fileOffset >= section.offset &&
          fileOffset < section.offset + section.size) {
        return section.address + (fileOffset - section.offset);
      }
    }
    return null;
  }

  int? rvaToFileOffset(int rva) {
    for (final segment in loadSegments) {
      if (rva >= segment.virtualAddress &&
          rva < segment.virtualAddress + segment.fileSize) {
        return segment.offset + (rva - segment.virtualAddress);
      }
    }
    for (final section in sections) {
      if (section.isNoBits || section.size == 0) continue;
      if (rva >= section.address && rva < section.address + section.size) {
        return section.offset + (rva - section.address);
      }
    }
    return null;
  }

  ElfSymbol? resolveSymbol(String name, {bool exact = true}) {
    final wanted = name.trim();
    if (wanted.isEmpty) return null;
    ElfSymbol? fuzzy;
    for (final symbol in symbols) {
      if (symbol.name.isEmpty) continue;
      if (symbol.name == wanted) return symbol;
      if (!exact && fuzzy == null && symbol.name.contains(wanted)) {
        fuzzy = symbol;
      }
    }
    return fuzzy;
  }

  static ElfImage parse(Uint8List bytes, {String? nameHint}) =>
      parseSource(MemoryElfDataSource(bytes), nameHint: nameHint);

  static ElfImage parseSource(ElfDataSource source, {String? nameHint}) {
    if (source.length < 52) {
      throw const FormatException('ELF 数据过短，至少需要 52 字节');
    }
    final ident = source.read(0, 16);
    if (ident.length < 16 ||
        ident[0] != 0x7f ||
        ident[1] != 0x45 ||
        ident[2] != 0x4c ||
        ident[3] != 0x46) {
      final magic = ident.isEmpty
          ? '(空)'
          : ident
                .sublist(0, ident.length < 4 ? ident.length : 4)
                .map((value) => value.toRadixString(16).padLeft(2, '0'))
                .join(' ');
      throw FormatException(
        '不是 ELF 文件（magic=$magic）'
        '${nameHint == null ? '' : '，来源：$nameHint'}',
      );
    }
    final elfClass = ident[4];
    if (elfClass != 1 && elfClass != 2) {
      throw FormatException('未知 ELF class: $elfClass');
    }
    final dataEncoding = ident[5];
    if (dataEncoding != 1 && dataEncoding != 2) {
      throw FormatException('未知 ELF 字节序: $dataEncoding');
    }
    final is64 = elfClass == 2;
    final endian = dataEncoding == 1 ? Endian.little : Endian.big;

    final header = source.read(0, 64);
    final headerReader = _ByteReader(header, endian);
    final type = headerReader.u16(16);
    final machine = headerReader.u16(18);
    final entryPoint = is64 ? headerReader.u64(24) : headerReader.u32(24);
    final programHeaderOffset = is64
        ? headerReader.u64(32)
        : headerReader.u32(28);
    final sectionHeaderOffset = is64
        ? headerReader.u64(40)
        : headerReader.u32(32);
    final programHeaderEntrySize = headerReader.u16(is64 ? 54 : 42);
    final programHeaderCount = headerReader.u16(is64 ? 56 : 44);
    final sectionHeaderEntrySize = headerReader.u16(is64 ? 58 : 46);
    final sectionHeaderCount = headerReader.u16(is64 ? 60 : 48);
    final sectionNameIndex = headerReader.u16(is64 ? 62 : 50);

    final segments = <ElfSegment>[];
    if (programHeaderOffset > 0 && programHeaderCount > 0) {
      final entrySize = programHeaderEntrySize == 0
          ? (is64 ? 56 : 32)
          : programHeaderEntrySize;
      final table = source.read(
        programHeaderOffset,
        programHeaderCount * entrySize,
      );
      final reader = _ByteReader(table, endian);
      final available = table.length ~/ entrySize;
      for (var index = 0; index < available; index++) {
        final offset = index * entrySize;
        segments.add(
          is64
              ? ElfSegment(
                  type: reader.u32(offset),
                  flags: reader.u32(offset + 4),
                  offset: reader.u64(offset + 8),
                  virtualAddress: reader.u64(offset + 16),
                  physicalAddress: reader.u64(offset + 24),
                  fileSize: reader.u64(offset + 32),
                  memorySize: reader.u64(offset + 40),
                  alignment: reader.u64(offset + 48),
                )
              : ElfSegment(
                  type: reader.u32(offset),
                  offset: reader.u32(offset + 4),
                  virtualAddress: reader.u32(offset + 8),
                  physicalAddress: reader.u32(offset + 12),
                  fileSize: reader.u32(offset + 16),
                  memorySize: reader.u32(offset + 20),
                  flags: reader.u32(offset + 24),
                  alignment: reader.u32(offset + 28),
                ),
        );
      }
    }

    final sections = <ElfSection>[];
    if (sectionHeaderOffset > 0 && sectionHeaderCount > 0) {
      final entrySize = sectionHeaderEntrySize == 0
          ? (is64 ? 64 : 40)
          : sectionHeaderEntrySize;
      final table = source.read(
        sectionHeaderOffset,
        sectionHeaderCount * entrySize,
      );
      final reader = _ByteReader(table, endian);
      final available = table.length ~/ entrySize;
      for (var index = 0; index < available; index++) {
        final offset = index * entrySize;
        sections.add(
          is64
              ? ElfSection(
                  nameOffset: reader.u32(offset),
                  type: reader.u32(offset + 4),
                  flags: reader.u64(offset + 8),
                  address: reader.u64(offset + 16),
                  offset: reader.u64(offset + 24),
                  size: reader.u64(offset + 32),
                  link: reader.u32(offset + 40),
                  info: reader.u32(offset + 44),
                  alignment: reader.u64(offset + 48),
                  entrySize: reader.u64(offset + 56),
                )
              : ElfSection(
                  nameOffset: reader.u32(offset),
                  type: reader.u32(offset + 4),
                  flags: reader.u32(offset + 8),
                  address: reader.u32(offset + 12),
                  offset: reader.u32(offset + 16),
                  size: reader.u32(offset + 20),
                  link: reader.u32(offset + 24),
                  info: reader.u32(offset + 28),
                  alignment: reader.u32(offset + 32),
                  entrySize: reader.u32(offset + 36),
                ),
        );
      }
    }

    Uint8List sectionNameTable = Uint8List(0);
    if (sectionNameIndex < sections.length) {
      final stringSection = sections[sectionNameIndex];
      if (!stringSection.isNoBits && stringSection.size > 0) {
        sectionNameTable = source.read(
          stringSection.offset,
          stringSection.size,
        );
      }
    }
    String nameOf(ElfSection section) =>
        _cstring(sectionNameTable, section.nameOffset);

    final namedSections = [
      for (final section in sections) section.withName(nameOf(section)),
    ];

    final symbols = <ElfSymbol>[];
    final symbolSection = _pickSymbolSection(namedSections);
    if (symbolSection != null) {
      final stringSection =
          symbolSection.link >= 0 && symbolSection.link < namedSections.length
          ? namedSections[symbolSection.link]
          : null;
      final stringTable = stringSection == null || stringSection.isNoBits
          ? Uint8List(0)
          : source.read(stringSection.offset, stringSection.size);
      final entrySize = symbolSection.entrySize == 0
          ? (is64 ? 24 : 16)
          : symbolSection.entrySize;
      final table = source.read(symbolSection.offset, symbolSection.size);
      final reader = _ByteReader(table, endian);
      final count = entrySize == 0 ? 0 : table.length ~/ entrySize;
      for (var index = 0; index < count; index++) {
        final offset = index * entrySize;
        final nameOffset = reader.u32(offset);
        final symbolName = _cstring(stringTable, nameOffset);
        final info = reader.u8(offset + (is64 ? 4 : 12));
        final other = reader.u8(offset + (is64 ? 5 : 13));
        final sectionIndex = reader.u16(offset + (is64 ? 6 : 14));
        final value = is64 ? reader.u64(offset + 8) : reader.u32(offset + 4);
        final size = is64 ? reader.u64(offset + 16) : reader.u32(offset + 8);
        if (symbolName.isEmpty && value == 0) continue;
        symbols.add(
          ElfSymbol(
            name: symbolName,
            value: value,
            size: size,
            info: info,
            other: other,
            sectionIndex: sectionIndex,
          ),
        );
      }
    }

    return ElfImage._(
      bitness: is64 ? 64 : 32,
      endian: endian,
      type: type,
      machine: machine,
      entryPoint: entryPoint,
      programHeaderOffset: programHeaderOffset,
      sectionHeaderOffset: sectionHeaderOffset,
      fileLength: source.length,
      segments: segments,
      sections: namedSections,
      symbols: symbols,
    );
  }

  /// 从任意大文件按需加载 ELF：只读取解析必需的区块。
  static Future<ElfImage> load({
    required int fileLength,
    required Future<Uint8List> Function(int offset, int length) read,
    String? nameHint,
  }) async {
    final chunks = <_CachedChunk>[];
    Future<Uint8List> fetch(int offset, int length) async {
      if (length <= 0) return Uint8List(0);
      final bytes = await read(offset, length);
      if (bytes.isNotEmpty) chunks.add(_CachedChunk(offset, bytes));
      return bytes;
    }

    final headerBytes = await fetch(0, 64);
    if (headerBytes.length < 52) {
      throw FormatException(
        'ELF 头部读取失败'
        '${nameHint == null ? '' : '：$nameHint'}',
      );
    }
    final is64 = headerBytes[4] == 2;
    final endian = headerBytes[5] == 2 ? Endian.big : Endian.little;
    final header = _ByteReader(headerBytes, endian);
    final phoff = is64 ? header.u64(32) : header.u32(28);
    final shoff = is64 ? header.u64(40) : header.u32(32);
    final phentsize = header.u16(is64 ? 54 : 42);
    final phnum = header.u16(is64 ? 56 : 44);
    final shentsize = header.u16(is64 ? 58 : 46);
    final shnum = header.u16(is64 ? 60 : 48);

    final phEntrySize = phentsize == 0 ? (is64 ? 56 : 32) : phentsize;
    final shEntrySize = shentsize == 0 ? (is64 ? 64 : 40) : shentsize;
    if (phoff > 0 && phnum > 0) {
      await fetch(phoff, phnum * phEntrySize);
    }
    final shTable = shoff > 0 && shnum > 0
        ? await fetch(shoff, shnum * shEntrySize)
        : Uint8List(0);

    var image = parseSource(
      PrefetchedElfDataSource(fileLength, chunks),
      nameHint: nameHint,
    );

    // section 名表
    if (shTable.isNotEmpty) {
      final shstrndx = header.u16(is64 ? 62 : 50);
      if (shstrndx < shnum) {
        final tableReader = _ByteReader(shTable, endian);
        final offset = shstrndx * shEntrySize;
        final nameTableOffset = is64
            ? tableReader.u64(offset + 24)
            : tableReader.u32(offset + 16);
        final nameTableSize = is64
            ? tableReader.u64(offset + 32)
            : tableReader.u32(offset + 20);
        if (nameTableOffset > 0 && nameTableSize > 0) {
          await fetch(nameTableOffset, nameTableSize);
        }
      }
    }

    // 符号表与符号字符串表
    for (final section in image.sections) {
      if (section.type != 11 && section.type != 2 && section.type != 3) {
        continue;
      }
      if (!section.isNoBits && section.size > 0) {
        await fetch(section.offset, section.size);
      }
      if (section.link >= 0 && section.link < image.sections.length) {
        final linked = image.sections[section.link];
        if (!linked.isNoBits && linked.size > 0) {
          await fetch(linked.offset, linked.size);
        }
      }
    }

    image = parseSource(
      PrefetchedElfDataSource(fileLength, chunks),
      nameHint: nameHint,
    );
    return image;
  }

  static Future<ElfImage> loadFromSource(
    ElfDataSource source, {
    String? nameHint,
  }) => load(
    fileLength: source.length,
    read: (offset, length) async => source.read(offset, length),
    nameHint: nameHint,
  );

  static ElfSection? _pickSymbolSection(List<ElfSection> sections) {
    ElfSection? fallback;
    for (final section in sections) {
      if (section.type == 11) return section; // SHT_DYNSYM
    }
    for (final section in sections) {
      if (section.type == 2) {
        fallback ??= section;
        if (section.name == '.symtab') return section;
      }
    }
    return fallback;
  }

  static String _cstring(Uint8List table, int offset) {
    if (table.isEmpty || offset < 0 || offset >= table.length) return '';
    var cursor = offset;
    while (cursor < table.length && table[cursor] != 0) {
      cursor++;
    }
    return utf8.decode(
      Uint8List.sublistView(table, offset, cursor),
      allowMalformed: true,
    );
  }
}

class ElfSegment {
  const ElfSegment({
    required this.type,
    required this.flags,
    required this.offset,
    required this.virtualAddress,
    required this.physicalAddress,
    required this.fileSize,
    required this.memorySize,
    required this.alignment,
  });

  final int type;
  final int flags;
  final int offset;
  final int virtualAddress;
  final int physicalAddress;
  final int fileSize;
  final int memorySize;
  final int alignment;

  bool get isLoadable => type == 1;
  bool get isExecutable => (flags & 1) != 0;
  bool get isWritable => (flags & 2) != 0;
  bool get isReadable => (flags & 4) != 0;

  String get typeName => switch (type) {
    1 => 'PT_LOAD',
    2 => 'PT_DYNAMIC',
    3 => 'PT_INTERP',
    4 => 'PT_NOTE',
    6 => 'PT_PHDR',
    7 => 'PT_TLS',
    0x6474e550 => 'PT_GNU_EH_FRAME',
    0x6474e551 => 'PT_GNU_STACK',
    0x6474e552 => 'PT_GNU_RELRO',
    0x70000001 => 'PT_ARM_EXIDX',
    0x70000000 => 'PT_ARM_ARCHEXT',
    _ => 'PT_0x${type.toRadixString(16)}',
  };

  String get permString =>
      '${isReadable ? 'r' : '-'}${isWritable ? 'w' : '-'}${isExecutable ? 'x' : '-'}';
}

class ElfSection {
  const ElfSection({
    required this.nameOffset,
    required this.type,
    required this.flags,
    required this.address,
    required this.offset,
    required this.size,
    required this.link,
    required this.info,
    required this.alignment,
    required this.entrySize,
    this.name = '',
  });

  final int nameOffset;
  final int type;
  final int flags;
  final int address;
  final int offset;
  final int size;
  final int link;
  final int info;
  final int alignment;
  final int entrySize;
  final String name;

  ElfSection withName(String value) => ElfSection(
    nameOffset: nameOffset,
    type: type,
    flags: flags,
    address: address,
    offset: offset,
    size: size,
    link: link,
    info: info,
    alignment: alignment,
    entrySize: entrySize,
    name: value,
  );

  bool get isNoBits => type == 8;
  bool get isAllocated => (flags & 2) != 0;

  String get flagsLabel {
    final buffer = StringBuffer();
    if ((flags & 4) != 0) buffer.write('X');
    if ((flags & 2) != 0) buffer.write('A');
    if ((flags & 1) != 0) buffer.write('W');
    return buffer.isEmpty ? '-' : buffer.toString();
  }
}

class ElfSymbol {
  const ElfSymbol({
    required this.name,
    required this.value,
    required this.size,
    required this.info,
    required this.other,
    required this.sectionIndex,
  });

  final String name;
  final int value;
  final int size;
  final int info;
  final int other;
  final int sectionIndex;

  bool get isUndefined => sectionIndex == 0;
  int get binding => info >> 4;
  int get type => info & 0xf;

  String get bindingName => switch (binding) {
    0 => 'LOCAL',
    1 => 'GLOBAL',
    2 => 'WEAK',
    _ => 'BIND$binding',
  };

  String get typeName => switch (type) {
    0 => 'NOTYPE',
    1 => 'OBJECT',
    2 => 'FUNC',
    3 => 'SECTION',
    4 => 'FILE',
    5 => 'COMMON',
    6 => 'TLS',
    10 => 'GNU_IFUNC',
    _ => 'TYPE$type',
  };

  bool get isFunction => type == 2 || type == 10;
}

class _ByteReader {
  const _ByteReader(this.bytes, this.endian);

  final Uint8List bytes;
  final Endian endian;

  int u8(int offset) =>
      offset >= 0 && offset < bytes.length ? bytes[offset] : 0;

  int u16(int offset) {
    if (offset + 2 > bytes.length) return 0;
    return ByteData.sublistView(bytes, offset, offset + 2).getUint16(0, endian);
  }

  int u32(int offset) {
    if (offset + 4 > bytes.length) return 0;
    return ByteData.sublistView(bytes, offset, offset + 4).getUint32(0, endian);
  }

  int u64(int offset) {
    if (offset + 8 > bytes.length) return 0;
    return ByteData.sublistView(bytes, offset, offset + 8).getUint64(0, endian);
  }
}

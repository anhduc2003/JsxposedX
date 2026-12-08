import 'dart:typed_data';

import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/elf_image.dart';

/// `/proc/<pid>/maps` 单行映射。
class ProcMapEntry {
  const ProcMapEntry({
    required this.start,
    required this.end,
    required this.perms,
    required this.offset,
    required this.device,
    required this.inode,
    this.path,
  });

  final int start;
  final int end;
  final String perms;
  final int offset;
  final String device;
  final int inode;
  final String? path;

  int get size => end - start;
  bool get isReadable => perms.isNotEmpty && perms[0] == 'r';
  bool get isWritable => perms.length > 1 && perms[1] == 'w';
  bool get isExecutable => perms.length > 2 && perms[2] == 'x';
  bool get isPrivate => perms.length > 3 && perms[3] == 'p';

  /// 去掉内核追加的 ` (deleted)` 标记后的路径。
  String? get cleanPath {
    final raw = path;
    if (raw == null || raw.isEmpty) return null;
    const suffix = ' (deleted)';
    return raw.endsWith(suffix)
        ? raw.substring(0, raw.length - suffix.length)
        : raw;
  }

  bool get isDeleted => path?.endsWith(' (deleted)') ?? false;

  bool get isVirtual => path != null && path!.startsWith('[');
}

/// 解析 `/proc/<pid>/maps` 文本。
///
/// 支持 `start-end perms offset dev inode pathname` 标准格式，
/// 路径中含空格时保留完整路径（只按前 5 列切分）。
List<ProcMapEntry> parseProcMaps(String raw) {
  final entries = <ProcMapEntry>[];
  for (final line in raw.split('\n')) {
    final trimmed = line.trimRight();
    if (trimmed.isEmpty) continue;
    final match = RegExp(
      r'^([0-9a-fA-F]+)-([0-9a-fA-F]+)\s+(\S{4})\s+([0-9a-fA-F]+)\s+(\S+)\s+(\d+)(?:\s+(.*))?$',
    ).firstMatch(trimmed);
    if (match == null) continue;
    final start = int.parse(match.group(1)!, radix: 16);
    final end = int.parse(match.group(2)!, radix: 16);
    final path = match.group(7)?.trim();
    entries.add(
      ProcMapEntry(
        start: start,
        end: end,
        perms: match.group(3)!,
        offset: int.parse(match.group(4)!, radix: 16),
        device: match.group(5)!,
        inode: int.parse(match.group(6)!),
        path: (path == null || path.isEmpty) ? null : path,
      ),
    );
  }
  entries.sort((left, right) => left.start.compareTo(right.start));
  return entries;
}

/// 一个模块（同名路径的全部映射）。
class ModuleInfo {
  ModuleInfo({
    required this.name,
    required this.path,
    required this.base,
    required this.end,
    required this.inode,
    required this.device,
    required this.deleted,
    required this.mappings,
    required this.layoutConsistent,
    this.elf,
  });

  final String name;
  final String path;
  final int base;
  final int end;
  final int inode;
  final String device;
  final bool deleted;
  final List<ProcMapEntry> mappings;
  final bool layoutConsistent;
  final ElfImage? elf;

  int get size => end - base;

  int get fileSize => elf?.fileExtent ?? 0;

  bool get hasExecutableMapping =>
      mappings.any((mapping) => mapping.isExecutable);

  List<ModuleSegment> get segments => [
    for (final mapping in mappings)
      ModuleSegment(
        start: mapping.start,
        end: mapping.end,
        offset: mapping.offset,
        perms: mapping.perms,
        relativeStart: mapping.start - base,
      ),
  ];

  int rvaToAddress(int rva) => base + rva;

  int? addressToRva(int address) {
    if (address < base || address >= end) return null;
    return address - base;
  }

  /// 由映射推出来的「文件偏移 = RVA - p_vaddr」的加载基址是否自洽。
  ///
  /// 常见 PIE / shared object 满足 `mapping.start - mapping.offset == base`，
  /// 出现偏差通常说明映射表本身不连续，需要在结果里提示用户。
  bool contains(int address) => address >= base && address < end;
}

class ModuleSegment {
  const ModuleSegment({
    required this.start,
    required this.end,
    required this.offset,
    required this.perms,
    required this.relativeStart,
  });

  final int start;
  final int end;
  final int offset;
  final String perms;
  final int relativeStart;

  int get size => end - start;
}

/// 把映射表聚合成模块列表。
///
/// [resolveElf] 用于按需读取模块文件并解析 ELF；缺省时不解析。
List<ModuleInfo> buildModules(
  List<ProcMapEntry> maps, {
  ElfImage? Function(String path)? resolveElf,
}) {
  final grouped = <String, List<ProcMapEntry>>{};
  for (final entry in maps) {
    final path = entry.cleanPath;
    if (path == null || !path.startsWith('/')) continue;
    if (entry.inode == 0) continue;
    grouped.putIfAbsent(path, () => <ProcMapEntry>[]).add(entry);
  }

  final modules = <ModuleInfo>[];
  grouped.forEach((path, mappings) {
    mappings.sort((left, right) => left.start.compareTo(right.start));
    final first = mappings.first;
    var base = first.start - first.offset;
    var consistent = true;
    for (final mapping in mappings) {
      final candidate = mapping.start - mapping.offset;
      if (candidate != base) {
        consistent = false;
        if (candidate < base) base = candidate;
      }
    }
    final end = mappings
        .map((mapping) => mapping.end)
        .reduce((left, right) => left > right ? left : right);
    final name = path.split('/').last;
    modules.add(
      ModuleInfo(
        name: name,
        path: path,
        base: base,
        end: end,
        inode: first.inode,
        device: first.device,
        deleted: first.isDeleted,
        mappings: mappings,
        layoutConsistent: consistent,
        elf: resolveElf?.call(path),
      ),
    );
  });
  modules.sort((left, right) => left.base.compareTo(right.base));
  return modules;
}

/// 按模块名 / 路径查找模块。
///
/// 匹配顺序：完整路径 > basename 全等 > basename 包含。
ModuleInfo? findModule(List<ModuleInfo> modules, String query) {
  final wanted = query.trim();
  if (wanted.isEmpty) return null;
  for (final module in modules) {
    if (module.path == wanted) return module;
  }
  final basename = wanted.split('/').last;
  for (final module in modules) {
    if (module.name == basename) return module;
  }
  for (final module in modules) {
    if (module.name.contains(basename)) return module;
  }
  return null;
}

/// ELF 重建布局：按 PT_LOAD 段算出「模块 RVA -> 文件偏移」。
class ElfRebuildLayout {
  ElfRebuildLayout({
    required this.fileSize,
    required this.segments,
    required this.layout,
    required this.notes,
  });

  final int fileSize;
  final List<ElfRebuildSegment> segments;
  final String layout;
  final List<String> notes;

  int get loadableBytes => segments.fold(0, (sum, item) => sum + item.size);
}

class ElfRebuildSegment {
  const ElfRebuildSegment({
    required this.memoryStart,
    required this.memoryEnd,
    required this.fileOffset,
    required this.perms,
  });

  final int memoryStart;
  final int memoryEnd;
  final int fileOffset;
  final String perms;

  int get size => memoryEnd - memoryStart;
}

/// 针对一个已经解析出 ELF 的模块，算出重建文件布局。
///
/// 有 ELF 时按 program header 计算；没有 ELF 时按映射顺序原样拼接，
/// 并把未映射的空洞留成 0，保证地址偏移不乱。
ElfRebuildLayout buildRebuildLayout(ModuleInfo module) {
  final elf = module.elf;
  if (elf == null) {
    return buildRebuildLayoutWithoutElf(module);
  }

  final layoutSegments = <ElfRebuildSegment>[];
  final notes = <String>[];
  for (final segment in elf.loadSegments) {
    // 重建文件只需要文件内实际存在的字节（p_filesz），
    // .bss 这类只占内存的尾部保持 0、不计入不可读区间。
    if (segment.fileSize == 0) continue;
    layoutSegments.add(
      ElfRebuildSegment(
        memoryStart: module.base + segment.virtualAddress,
        memoryEnd: module.base + segment.virtualAddress + segment.fileSize,
        fileOffset: segment.offset,
        perms: segment.permString,
      ),
    );
  }
  if (layoutSegments.isEmpty) {
    notes.add('ELF 没有 PT_LOAD 段，退回按映射拼接');
    final fallback = buildRebuildLayoutWithoutElf(module);
    return ElfRebuildLayout(
      fileSize: fallback.fileSize,
      segments: fallback.segments,
      layout: fallback.layout,
      notes: notes,
    );
  }

  var fileSize = elf.fileExtent;
  for (final segment in layoutSegments) {
    final needed = segment.fileOffset + segment.size;
    if (needed > fileSize) fileSize = needed;
  }
  notes.add('按 ELF program header 重建布局，未映射空洞保持 0');
  return ElfRebuildLayout(
    fileSize: fileSize,
    segments: layoutSegments,
    layout: 'elf',
    notes: notes,
  );
}

ElfRebuildLayout buildRebuildLayoutWithoutElf(ModuleInfo module) {
  final segments = <ElfRebuildSegment>[
    for (final mapping in module.mappings)
      ElfRebuildSegment(
        memoryStart: mapping.start,
        memoryEnd: mapping.end,
        fileOffset: mapping.start - module.base,
        perms: mapping.perms,
      ),
  ];
  return ElfRebuildLayout(
    fileSize: module.size,
    segments: segments,
    layout: 'raw',
    notes: const ['模块文件不可解析，按内存地址原样拼接（空洞保持 0）'],
  );
}

/// 把模块内某个绝对地址转成重建文件的偏移。
int? moduleAddressToDumpOffset(ElfRebuildLayout layout, int address) {
  for (final segment in layout.segments) {
    if (address >= segment.memoryStart && address < segment.memoryEnd) {
      return segment.fileOffset + (address - segment.memoryStart);
    }
  }
  return null;
}

/// 工具输出里常用的地址格式化。
String hex(int value) => '0x${value.toRadixString(16)}';

/// 把字节范围描述成 `0xstart-0xend`。
String hexRange(int start, int end) => '${hex(start)}-${hex(end)}';

/// 计算 Uint8List 的简单摘要（用于工具输出，不用于完整性校验）。
String previewBytes(Uint8List bytes, {int limit = 32}) {
  final end = bytes.length < limit ? bytes.length : limit;
  final buffer = StringBuffer();
  for (var index = 0; index < end; index++) {
    buffer.write(bytes[index].toRadixString(16).padLeft(2, '0'));
    if (index != end - 1) buffer.write(' ');
  }
  if (bytes.length > limit) buffer.write(' …');
  return buffer.toString();
}

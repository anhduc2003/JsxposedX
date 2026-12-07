import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/elf_image.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/il2cpp_metadata.dart';

/// 在 `libil2cpp.so` 里自动定位 `Il2CppCodeRegistration`，
/// 再用 `codeGenModules` → `methodPointers` 还原方法真实地址。
///
/// 算法与 Il2CppDumper 的 `SectionHelper` / `FindCodeRegistration2019` 一致：
/// 1. 在可执行段里找 `mscorlib.dll\0`；
/// 2. 在数据段里逐层找指向它的指针（字符串 ← CodeGenModule ← codeGenModules 数组）；
/// 3. 找到前一个字段等于 imageCount 的指针，回溯得到 CodeRegistration 起始地址。
///
/// 与 Il2CppDumper 不同的是：拿到候选地址后会做结构自校验（模块名、方法表指针），
/// 所以不需要精确依赖每个 Unity 小版本的字段数量。
class Il2CppRuntime {
  Il2CppRuntime._({
    required this.codeRegistrationVa,
    required this.pointerSize,
    required this.modules,
    required this.elf,
    required _Scanner scanner,
  }) : _scanner = scanner;

  final int codeRegistrationVa;
  final int pointerSize;
  final List<Il2CppCodeGenModule> modules;
  final ElfImage elf;
  final _Scanner _scanner;
  final Map<String, Uint8List> _pointerTables = {};

  static const int _maxModules = 4096;

  Il2CppCodeGenModule? moduleForImage(String imageName) {
    final wanted = imageName.trim();
    if (wanted.isEmpty) return null;
    final wantedBase = wanted.toLowerCase().endsWith('.dll')
        ? wanted.substring(0, wanted.length - 4)
        : wanted;
    for (final module in modules) {
      final moduleBase = module.name.toLowerCase().endsWith('.dll')
          ? module.name.substring(0, module.name.length - 4)
          : module.name;
      if (moduleBase.toLowerCase() == wantedBase.toLowerCase()) return module;
    }
    return null;
  }

  /// metadata token (`0x06000001`) → 方法指针的链接期地址。
  int? pointerIndexForMethod(Il2CppMethodDefinition method) {
    final index = (method.token & 0x00FFFFFF) - 1;
    if (index < 0) return null;
    return index;
  }

  /// 方法在模块内的 RVA（即链接期地址）；越界或指针为 0 时返回 null。
  Future<int?> methodRva(
    Il2CppCodeGenModule module,
    Il2CppMethodDefinition method,
  ) async {
    final index = pointerIndexForMethod(method);
    if (index == null) return null;
    return rvaAt(module, index);
  }

  Future<int?> rvaAt(Il2CppCodeGenModule module, int index) async {
    if (index < 0 || index >= module.methodPointerCount) return null;
    final table = await _pointerTable(module);
    if (table == null) return null;
    final offset = index * pointerSize;
    if (offset + pointerSize > table.length) return null;
    final data = ByteData.sublistView(table);
    final value = pointerSize == 8
        ? data.getUint64(offset, Endian.little)
        : data.getUint32(offset, Endian.little);
    return value == 0 ? null : value;
  }

  /// 预加载某个模块的方法指针表，之后可用 [rvaAtIndex] 同步读取。
  Future<void> preloadTable(Il2CppCodeGenModule module) async {
    await _pointerTable(module);
  }

  /// 同步读取已预加载模块的方法 RVA；表未加载时返回 null。
  int? rvaAtIndex(Il2CppCodeGenModule module, Il2CppMethodDefinition method) {
    final index = pointerIndexForMethod(method);
    if (index == null || index >= module.methodPointerCount) return null;
    final table = _pointerTables[module.name];
    if (table == null) return null;
    final offset = index * pointerSize;
    if (offset + pointerSize > table.length) return null;
    final data = ByteData.sublistView(table);
    final value = pointerSize == 8
        ? data.getUint64(offset, Endian.little)
        : data.getUint32(offset, Endian.little);
    return value == 0 ? null : value;
  }

  Future<Uint8List?> _pointerTable(Il2CppCodeGenModule module) async {
    final cached = _pointerTables[module.name];
    if (cached != null) return cached;
    if (module.methodPointerCount <= 0 || module.methodPointersVa == 0) {
      return null;
    }
    final bytes = await _scanner.readVa(
      module.methodPointersVa,
      module.methodPointerCount * pointerSize,
    );
    if (bytes.length < module.methodPointerCount * pointerSize) return null;
    _pointerTables[module.name] = bytes;
    return bytes;
  }

  Future<void> close() => _scanner.close();

  /// 定位 `libil2cpp.so` 的 CodeRegistration。
  ///
  /// [file] 必须是模块磁盘文件的可读副本（root 复制到应用缓存）。
  static Future<Il2CppRuntime?> locate({
    required ElfImage elf,
    required Il2CppMetadata metadata,
    required File file,
    void Function(String message)? onProgress,
  }) async {
    final pointerSize = elf.bitness == 64 ? 8 : 4;
    final scanner = _Scanner(file, elf, pointerSize);
    try {
      final execSections = [
        for (final segment in elf.loadSegments)
          if (segment.fileSize > 0 && segment.isExecutable) segment,
      ];
      final dataSections = [
        for (final segment in elf.loadSegments)
          if (segment.fileSize > 0 &&
              segment.isWritable &&
              !segment.isExecutable)
            segment,
      ];
      final readableSections = [
        for (final segment in elf.loadSegments)
          if (segment.fileSize > 0 && segment.isReadable) segment,
      ];
      if (execSections.isEmpty || dataSections.isEmpty) return null;

      final imageCount = metadata.imageDefs.length;
      if (imageCount <= 0) return null;

      onProgress?.call('扫描 mscorlib.dll 字符串…');
      final feature = Uint8List.fromList([...ascii.encode('mscorlib.dll'), 0]);
      final hitsExec = await scanner.findPattern(feature, execSections);
      final hitsData = hitsExec.isEmpty
          ? await scanner.findPattern(feature, dataSections)
          : const <int>[];

      for (final dllVa in [...hitsExec, ...hitsData]) {
        onProgress?.call('在数据段回溯引用链…');
        final references1 = await scanner.findPointers({dllVa}, dataSections);
        for (final refVa in references1[dllVa]!.take(8)) {
          final references2 = await scanner.findPointers({refVa}, dataSections);
          for (final refVa2 in references2[refVa]!.take(8)) {
            final targets = <int>{
              for (var index = 0; index < imageCount; index++)
                refVa2 - index * pointerSize,
            };
            final references3 = await scanner.findPointers(
              targets,
              dataSections,
            );
            for (final entry in references3.entries) {
              if (entry.value.isEmpty) continue;
              for (final refVa3 in entry.value.take(8)) {
                final countVa = refVa3 - pointerSize;
                final count = await scanner.readPointer(countVa);
                if (count != imageCount) continue;
                final candidate = refVa3 - pointerSize * 14;
                final codeRegistration = await scanner.resolveCodeRegistration(
                  candidate,
                  imageCount: imageCount,
                  readableSections: readableSections,
                );
                if (codeRegistration == null) continue;
                final modules = await scanner.readModules(
                  codeRegistration,
                  imageCount: imageCount,
                );
                if (modules == null || modules.isEmpty) continue;
                return Il2CppRuntime._(
                  codeRegistrationVa: codeRegistration,
                  pointerSize: pointerSize,
                  modules: modules,
                  elf: elf,
                  scanner: scanner,
                );
              }
            }
          }
        }
      }
      await scanner.close();
      return null;
    } catch (_) {
      await scanner.close();
      rethrow;
    }
  }
}

class Il2CppCodeGenModule {
  Il2CppCodeGenModule({
    required this.name,
    required this.nameVa,
    required this.methodPointerCount,
    required this.methodPointersVa,
  });

  final String name;
  final int nameVa;
  final int methodPointerCount;
  final int methodPointersVa;

  bool get hasMethodPointers => methodPointerCount > 0 && methodPointersVa != 0;
}

const int _chunkBytes = 1024 * 1024;

class _Scanner {
  _Scanner(this.file, this.elf, this.pointerSize);

  final File file;
  final ElfImage elf;
  final int pointerSize;
  RandomAccessFile? _handle;

  Future<RandomAccessFile> _open() async =>
      _handle ??= await file.open(mode: FileMode.read);

  Future<void> close() async {
    await _handle?.close();
    _handle = null;
  }

  int? _fileOffsetOf(int va) {
    for (final segment in elf.loadSegments) {
      if (va >= segment.virtualAddress &&
          va < segment.virtualAddress + segment.fileSize) {
        return segment.offset + (va - segment.virtualAddress);
      }
    }
    return null;
  }

  bool _inAnySection(int va, List<ElfSegment> sections) {
    for (final section in sections) {
      if (va >= section.virtualAddress &&
          va < section.virtualAddress + section.fileSize) {
        return true;
      }
    }
    return false;
  }

  Future<Uint8List> readVa(int va, int length) async {
    final offset = _fileOffsetOf(va);
    if (offset == null) return Uint8List(0);
    final handle = await _open();
    await handle.setPosition(offset);
    final bytes = await handle.read(length);
    return bytes;
  }

  Future<int?> readPointer(int va) async {
    final bytes = await readVa(va, pointerSize);
    if (bytes.length < pointerSize) return null;
    final data = ByteData.sublistView(bytes);
    return pointerSize == 8
        ? data.getUint64(0, Endian.little)
        : data.getUint32(0, Endian.little);
  }

  Future<int?> readInt32(int va) async {
    final bytes = await readVa(va, 4);
    if (bytes.length < 4) return null;
    return ByteData.sublistView(bytes).getInt32(0, Endian.little);
  }

  Future<String?> readCString(int va, {int maxLength = 512}) async {
    final buffer = BytesBuilder(copy: false);
    var cursor = va;
    var remaining = maxLength;
    while (remaining > 0) {
      final take = remaining > 128 ? 128 : remaining;
      final bytes = await readVa(cursor, take);
      if (bytes.isEmpty) break;
      for (final byte in bytes) {
        if (byte == 0) {
          return utf8.decode(buffer.takeBytes(), allowMalformed: true);
        }
        buffer.addByte(byte);
        remaining--;
        if (remaining <= 0) break;
      }
      cursor += bytes.length;
      if (bytes.length < take) break;
    }
    if (buffer.length == 0) return null;
    return utf8.decode(buffer.takeBytes(), allowMalformed: true);
  }

  Future<List<int>> findPattern(
    Uint8List pattern,
    List<ElfSegment> sections,
  ) async {
    final results = <int>[];
    if (pattern.isEmpty) return results;
    for (final section in sections) {
      var position = section.offset;
      final end = section.offset + section.fileSize;
      var carry = Uint8List(0);
      while (position < end) {
        final handle = await _open();
        await handle.setPosition(position);
        final chunk = await handle.read(
          (end - position) > _chunkBytes ? _chunkBytes : end - position,
        );
        if (chunk.isEmpty) break;
        final buffer = carry.isEmpty
            ? chunk
            : Uint8List.fromList([...carry, ...chunk]);
        final baseVa =
            section.virtualAddress + (position - section.offset) - carry.length;
        for (var index = 0; index + pattern.length <= buffer.length; index++) {
          var matched = true;
          for (var offset = 0; offset < pattern.length; offset++) {
            if (buffer[index + offset] != pattern[offset]) {
              matched = false;
              break;
            }
          }
          if (matched) results.add(baseVa + index);
        }
        final keep = pattern.length - 1;
        carry = keep == 0
            ? Uint8List(0)
            : Uint8List.sublistView(
                buffer,
                buffer.length - keep < 0 ? 0 : buffer.length - keep,
              );
        position += chunk.length;
        if (chunk.length < _chunkBytes) break;
      }
    }
    return results;
  }

  /// 在 [sections] 中找出内容等于 [targets] 任一项的指针，返回 value → 指针地址。
  Future<Map<int, List<int>>> findPointers(
    Set<int> targets,
    List<ElfSegment> sections,
  ) async {
    final result = <int, List<int>>{for (final target in targets) target: []};
    if (targets.isEmpty) return result;
    for (final section in sections) {
      var position = section.offset;
      final end = section.offset + section.fileSize;
      var carry = Uint8List(0);
      while (position < end) {
        final handle = await _open();
        await handle.setPosition(position);
        final chunk = await handle.read(
          (end - position) > _chunkBytes ? _chunkBytes : end - position,
        );
        if (chunk.isEmpty) break;
        final buffer = carry.isEmpty
            ? chunk
            : Uint8List.fromList([...carry, ...chunk]);
        final baseVa =
            section.virtualAddress + (position - section.offset) - carry.length;
        final data = ByteData.sublistView(buffer);
        var index = 0;
        while (index + pointerSize <= buffer.length) {
          final value = pointerSize == 8
              ? data.getUint64(index, Endian.little)
              : data.getUint32(index, Endian.little);
          if (value != 0 && targets.contains(value)) {
            result[value]!.add(baseVa + index);
          }
          index += pointerSize;
        }
        final consumed = (buffer.length ~/ pointerSize) * pointerSize;
        carry = consumed >= buffer.length
            ? Uint8List(0)
            : Uint8List.sublistView(buffer, consumed);
        position += chunk.length;
        if (chunk.length < _chunkBytes) break;
      }
    }
    return result;
  }

  /// 校验候选起点并返回真实的 CodeRegistration 地址。
  ///
  /// 小版本字段数量差异用「结构自校验」消化：在候选结构的前 24 个指针里找
  /// `count == imageCount` 且后续模块表自洽的那一组。
  Future<int?> resolveCodeRegistration(
    int candidate, {
    required int imageCount,
    required List<ElfSegment> readableSections,
  }) async {
    final deltas = <int>[
      0,
      -2 * pointerSize,
      -pointerSize,
      pointerSize,
      2 * pointerSize,
      -3 * pointerSize,
      3 * pointerSize,
    ];
    for (final delta in deltas) {
      final base = candidate + delta;
      for (var field = 0; field <= 24; field++) {
        final countVa = base + field * pointerSize;
        final count = await readPointer(countVa);
        if (count != imageCount) continue;
        final modulesVa = await readPointer(countVa + pointerSize);
        if (modulesVa == null || modulesVa == 0) continue;
        if (!_inAnySection(modulesVa, readableSections)) continue;
        final modules = await _readModulesAt(
          modulesVa,
          imageCount: imageCount,
          readableSections: readableSections,
        );
        if (modules == null) continue;
        return base;
      }
    }
    return null;
  }

  Future<List<Il2CppCodeGenModule>?> readModules(
    int codeRegistrationVa, {
    required int imageCount,
  }) async {
    for (var field = 0; field <= 24; field++) {
      final countVa = codeRegistrationVa + field * pointerSize;
      final count = await readPointer(countVa);
      if (count != imageCount) continue;
      final modulesVa = await readPointer(countVa + pointerSize);
      if (modulesVa == null || modulesVa == 0) continue;
      final modules = await _readModulesAt(
        modulesVa,
        imageCount: imageCount,
        readableSections: [
          for (final segment in elf.loadSegments)
            if (segment.fileSize > 0 && segment.isReadable) segment,
        ],
      );
      if (modules != null) return modules;
    }
    return null;
  }

  Future<List<Il2CppCodeGenModule>?> _readModulesAt(
    int modulesVa, {
    required int imageCount,
    required List<ElfSegment> readableSections,
  }) async {
    if (imageCount <= 0 || imageCount > Il2CppRuntime._maxModules) return null;
    final result = <Il2CppCodeGenModule>[];
    for (var index = 0; index < imageCount; index++) {
      final moduleVa = await readPointer(modulesVa + index * pointerSize);
      if (moduleVa == null || moduleVa == 0) return null;
      if (!_inAnySection(moduleVa, readableSections)) return null;
      final nameVa = await readPointer(moduleVa);
      if (nameVa == null || nameVa == 0) return null;
      if (!_inAnySection(nameVa, readableSections)) return null;
      final name = await readCString(nameVa);
      if (name == null || name.isEmpty) return null;
      final count = await readPointer(moduleVa + pointerSize);
      if (count == null || count < 0 || count > 20 * 1024 * 1024) return null;
      final pointersVa = await readPointer(moduleVa + 2 * pointerSize);
      if (pointersVa == null) return null;
      if (count > 0 &&
          pointersVa != 0 &&
          !_inAnySection(pointersVa, readableSections)) {
        return null;
      }
      result.add(
        Il2CppCodeGenModule(
          name: name,
          nameVa: nameVa,
          methodPointerCount: count,
          methodPointersVa: pointersVa,
        ),
      );
    }
    return result.isEmpty ? null : result;
  }
}

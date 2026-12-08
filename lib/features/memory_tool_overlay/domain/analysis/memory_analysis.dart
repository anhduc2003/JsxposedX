import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/device_io.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/elf_image.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/proc_maps.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/repositories/memory_query_repository.dart';
import 'package:JsxposedX/generated/memory_tool.g.dart';

class ThreadInfo {
  const ThreadInfo({
    required this.tid,
    required this.name,
    required this.state,
    required this.utimeTicks,
    required this.stimeTicks,
    required this.priority,
    required this.nice,
    required this.startTicks,
    this.wchan,
    this.syscall,
  });

  final int tid;
  final String name;
  final String state;
  final int utimeTicks;
  final int stimeTicks;
  final int priority;
  final int nice;
  final int startTicks;
  final String? wchan;
  final String? syscall;
}

class OpenFileInfo {
  const OpenFileInfo({
    required this.fd,
    required this.target,
    required this.deleted,
  });

  final int fd;
  final String target;
  final bool deleted;
}

class ProcessInspector {
  ProcessInspector({required this.pid, required this.fs});

  final int pid;
  final DeviceFileSystem fs;

  String get _mapsPath => '/proc/$pid/maps';

  Future<List<ProcMapEntry>> readMaps() async {
    final text = await fs.readText(_mapsPath, maxBytes: 16 * 1024 * 1024);
    if (text.trim().isEmpty) {
      throw AnalysisException('无法读取 $_mapsPath（进程可能已退出）');
    }
    return parseProcMaps(text);
  }

  /// 读取模块列表；[withElf] 时会为可执行模块解析 ELF 段表。
  Future<List<ModuleInfo>> readModules({
    bool withElf = true,
    int maxElfModules = 96,
  }) async {
    final maps = await readMaps();
    final modules = buildModules(maps);
    if (!withElf) return modules;

    var parsed = 0;
    final result = <ModuleInfo>[];
    for (final module in modules) {
      ElfImage? elf;
      if (parsed < maxElfModules && module.mappings.isNotEmpty) {
        try {
          elf = await loadElf(module.path, expectedSize: null);
          parsed++;
        } catch (_) {
          elf = null;
        }
      }
      result.add(_withElf(module, elf));
    }
    return result;
  }

  ModuleInfo _withElf(ModuleInfo module, ElfImage? elf) => ModuleInfo(
    name: module.name,
    path: module.path,
    base: module.base,
    end: module.end,
    inode: module.inode,
    device: module.device,
    deleted: module.deleted,
    mappings: module.mappings,
    layoutConsistent: module.layoutConsistent,
    elf: elf,
  );

  Future<ModuleInfo?> findModule(String query) async {
    final modules = await readModules(withElf: false);
    final module = findModuleByName(modules, query);
    if (module == null) return null;
    try {
      final elf = await loadElf(module.path);
      return _withElf(module, elf);
    } catch (_) {
      return module;
    }
  }

  Future<ElfImage?> loadElf(String path, {int? expectedSize}) async {
    final stat = await fs.stat(path);
    final size = stat?.size ?? expectedSize;
    if (size == null || size <= 0) {
      throw AnalysisException('模块文件不存在或为空: $path');
    }
    return ElfImage.load(
      fileLength: size,
      nameHint: path,
      read: (offset, length) =>
          fs.readBytes(path, offset: offset, length: length),
    );
  }

  /// 读取 `/proc/<pid>/task` 下的线程信息。
  Future<List<ThreadInfo>> readThreads() async {
    final listing = await fs.capture(
      "for t in /proc/$pid/task/*; do "
      "echo \"@\$t|\$(cat \$t/comm 2>/dev/null)|\$(cat \$t/stat 2>/dev/null)|\$(cat \$t/wchan 2>/dev/null)|\$(cat \$t/syscall 2>/dev/null)\"; "
      'done',
    );
    final threads = <ThreadInfo>[];
    for (final line in listing.split('\n')) {
      final trimmed = line.trim();
      if (!trimmed.startsWith('@')) continue;
      final parts = trimmed.substring(1).split('|');
      if (parts.length < 3) continue;
      final tid = int.tryParse(parts[0].split('/').last);
      if (tid == null) continue;
      final stat = parts[2];
      final closeParen = stat.lastIndexOf(')');
      final openParen = stat.indexOf('(');
      if (closeParen < 0 || openParen < 0) continue;
      final tokens = stat
          .substring(closeParen + 1)
          .trim()
          .split(RegExp(r'\s+'));
      int at(int index) =>
          index < tokens.length ? (int.tryParse(tokens[index]) ?? 0) : 0;
      threads.add(
        ThreadInfo(
          tid: tid,
          name: parts[1].trim(),
          state: tokens.isNotEmpty ? tokens[0] : '?',
          utimeTicks: at(11),
          stimeTicks: at(12),
          priority: at(15),
          nice: at(16),
          startTicks: at(19),
          wchan: parts.length > 3 && parts[3].trim().isNotEmpty
              ? parts[3].trim()
              : null,
          syscall: parts.length > 4 && parts[4].trim().isNotEmpty
              ? parts[4].trim()
              : null,
        ),
      );
    }
    threads.sort((left, right) => left.tid.compareTo(right.tid));
    return threads;
  }

  /// 列出进程打开的 fd 与目标路径。
  Future<List<OpenFileInfo>> readOpenFiles() async {
    final listing = await fs.capture(
      "for f in /proc/$pid/fd/*; do "
      'printf "%s|" "\${f##*/}"; readlink "\$f" 2>/dev/null || true; echo; '
      'done',
    );
    final files = <OpenFileInfo>[];
    for (final line in listing.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final separator = trimmed.indexOf('|');
      if (separator <= 0) continue;
      final fd = int.tryParse(trimmed.substring(0, separator));
      if (fd == null) continue;
      final target = trimmed.substring(separator + 1).trim();
      if (target.isEmpty) continue;
      files.add(
        OpenFileInfo(
          fd: fd,
          target: target,
          deleted: target.endsWith(' (deleted)'),
        ),
      );
    }
    files.sort((left, right) => left.fd.compareTo(right.fd));
    return files;
  }

  /// 常见的 global-metadata.dat 路径；按顺序探测存在的那个。
  Future<List<String>> metadataCandidates({String? packageName}) async {
    final candidates = <String>[];
    if (packageName != null && packageName.isNotEmpty) {
      candidates
        ..add(
          '/data/data/$packageName/files/il2cpp/Metadata/global-metadata.dat',
        )
        ..add(
          '/data/user/0/$packageName/files/il2cpp/Metadata/global-metadata.dat',
        )
        ..add('/data/data/$packageName/files/Metadata/global-metadata.dat')
        ..add('/data/user/0/$packageName/files/Metadata/global-metadata.dat');
      final packagePath = await fs.packageApkPath(packageName);
      if (packagePath != null) {
        candidates.add(
          '$packagePath!/assets/bin/Data/Managed/Metadata/global-metadata.dat',
        );
      }
    }
    final hits = <String>[];
    for (final candidate in candidates) {
      final stat = await fs.stat(candidate);
      if (stat != null && stat.size > 0) hits.add(candidate);
    }
    return hits;
  }

  /// 把 APK 内的 metadata 解到应用缓存，返回本地路径。
  Future<String?> extractMetadataFromApk(String apkPath) async {
    final local = await fs.storage.cachePath(
      'global-metadata-${DateTime.now().millisecondsSinceEpoch}.dat',
    );
    const entry = 'assets/bin/Data/Managed/Metadata/global-metadata.dat';
    final result = await fs.shell.run(
      'unzip -p ${DeviceShell.quote(apkPath)} ${DeviceShell.quote(entry)} '
      '> ${DeviceShell.quote(local)} 2>/dev/null; '
      'wc -c < ${DeviceShell.quote(local)}',
      timeoutSeconds: 120,
    );
    final size = int.tryParse(result.stdout.trim()) ?? 0;
    if (size <= 0) return null;
    return local;
  }
}

ModuleInfo? findModuleByName(List<ModuleInfo> modules, String query) {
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

/// 分块读取目标进程内存；任何一块失败都不会拖垮整次调用。
class ProcessMemoryReader {
  ProcessMemoryReader({
    required this.pid,
    required this.repository,
    this.chunkBytes = 16 * 1024,
  });

  final int pid;
  final MemoryQueryRepository repository;
  final int chunkBytes;

  Future<Uint8List?> readExact(int address, int length) async {
    if (length <= 0) return Uint8List(0);
    final builder = BytesBuilder(copy: false);
    var cursor = 0;
    while (cursor < length) {
      final take = length - cursor;
      final chunk = take > chunkBytes ? chunkBytes : take;
      final previews = await repository.readMemoryValues(
        requests: [
          MemoryReadRequest(
            pid: pid,
            address: address + cursor,
            type: SearchValueType.bytes,
            length: chunk,
          ),
        ],
      );
      final bytes = previews.isEmpty ? null : previews.first.rawBytes;
      if (bytes == null || bytes.isEmpty) return null;
      builder.add(bytes);
      cursor += bytes.length;
      if (bytes.length < chunk) return builder.takeBytes();
    }
    return builder.takeBytes();
  }

  /// 允许空洞：读不到的块记为 [unreadable]，其余照常返回。
  Future<Uint8List> readBestEffort(
    int address,
    int length, {
    required List<AddressRange> unreadable,
    int? maxUnreadableBytes,
  }) async {
    final builder = BytesBuilder(copy: false);
    var cursor = 0;
    var failedBytes = 0;
    final limit = maxUnreadableBytes ?? (length ~/ 2);
    while (cursor < length) {
      final take = length - cursor;
      final chunk = take > chunkBytes ? chunkBytes : take;
      final previews = await repository.readMemoryValues(
        requests: [
          MemoryReadRequest(
            pid: pid,
            address: address + cursor,
            type: SearchValueType.bytes,
            length: chunk,
          ),
        ],
      );
      final bytes = previews.isEmpty ? null : previews.first.rawBytes;
      if (bytes == null || bytes.isEmpty) {
        unreadable.add(
          AddressRange(address + cursor, address + cursor + chunk),
        );
        failedBytes += chunk;
        if (failedBytes > limit) {
          throw AnalysisException(
            '可读性过差：已读 ${cursor ~/ 1024} KB，无法读取 ${failedBytes ~/ 1024} KB，'
            '已中止（--maxUnreadableBytes）',
          );
        }
        builder.add(Uint8List(chunk));
        cursor += chunk;
      } else {
        builder.add(bytes);
        cursor += bytes.length;
      }
    }
    return builder.takeBytes();
  }
}

class AddressRange {
  const AddressRange(this.start, this.end);

  final int start;
  final int end;

  int get size => end - start;

  AddressRange merge(AddressRange other) => AddressRange(
    start < other.start ? start : other.start,
    end > other.end ? end : other.end,
  );

  bool touches(AddressRange other) => other.start <= end && start <= other.end;

  Map<String, dynamic> toJson() => {'start': start, 'end': end, 'size': size};

  @override
  String toString() => '${hex(start)}-${hex(end)}';
}

List<AddressRange> mergeRanges(List<AddressRange> ranges) {
  if (ranges.isEmpty) return const [];
  final sorted = [...ranges]..sort((a, b) => a.start.compareTo(b.start));
  final merged = <AddressRange>[sorted.first];
  for (final range in sorted.skip(1)) {
    final last = merged.last;
    if (range.touches(last)) {
      merged[merged.length - 1] = last.merge(range);
    } else {
      merged.add(range);
    }
  }
  return merged;
}

class DumpSegmentInfo {
  const DumpSegmentInfo({
    required this.memoryStart,
    required this.memoryEnd,
    required this.fileOffset,
    required this.perms,
    required this.writtenBytes,
    required this.unreadableBytes,
  });

  final int memoryStart;
  final int memoryEnd;
  final int fileOffset;
  final String perms;
  final int writtenBytes;
  final int unreadableBytes;
}

class DumpResult {
  const DumpResult({
    required this.path,
    required this.bytesWritten,
    required this.sha256,
    required this.layout,
    required this.segments,
    required this.unreadableRanges,
    required this.truncated,
    required this.notes,
    required this.elapsedMs,
    required this.engine,
  });

  final String path;
  final int bytesWritten;
  final String? sha256;
  final String layout;
  final List<DumpSegmentInfo> segments;
  final List<AddressRange> unreadableRanges;
  final bool truncated;
  final List<String> notes;
  final int elapsedMs;
  final String engine;
}

/// 内存 dump：优先 `dd /proc/pid/mem` 直写（快、不占上下文），
/// 失败时自动回退到分块读取 + 本地写入。
class MemoryDumpService {
  MemoryDumpService({
    required this.pid,
    required this.fs,
    required this.memory,
    this.sliceBytes = 4 * 1024 * 1024,
    this.maxDumpBytes = 512 * 1024 * 1024,
  });

  final int pid;
  final DeviceFileSystem fs;
  final ProcessMemoryReader memory;
  final int sliceBytes;
  final int maxDumpBytes;

  static const int _pageSize = 4096;

  Future<DumpResult> dumpModule({
    required ModuleInfo module,
    required String outputPath,
    bool rebuildElfLayout = true,
    void Function(String message)? onProgress,
    void Function(int doneBytes, int totalBytes)? onBytes,
  }) async {
    final layout = rebuildElfLayout
        ? buildRebuildLayout(module)
        : buildRebuildLayoutWithoutElf(module);
    final destination = outputPath.trim().isEmpty
        ? defaultDumpPath(module.name)
        : outputPath.trim();
    return _dump(
      destination: destination,
      fileSize: layout.fileSize,
      segments: [
        for (final segment in layout.segments)
          _PlannedSegment(
            memoryStart: segment.memoryStart,
            memoryEnd: segment.memoryEnd,
            fileOffset: segment.fileOffset,
            perms: segment.perms,
          ),
      ],
      layout: layout.layout,
      notes: [...layout.notes],
      onProgress: onProgress,
      onBytes: onBytes,
    );
  }

  Future<DumpResult> dumpRegion({
    required int start,
    required int end,
    required String outputPath,
    String? label,
    void Function(String message)? onProgress,
    void Function(int doneBytes, int totalBytes)? onBytes,
  }) async {
    if (end <= start) {
      throw AnalysisException('结束地址必须大于起始地址');
    }
    final destination = outputPath.trim().isEmpty
        ? defaultDumpPath(label == null ? 'region' : '$label.bin')
        : outputPath.trim();
    // 只挑真正映射到的区间，空洞留 0。
    final maps = await ProcessInspector(pid: pid, fs: fs).readMaps();
    final mapped = <_PlannedSegment>[];
    for (final entry in maps) {
      final from = entry.start > start ? entry.start : start;
      final to = entry.end < end ? entry.end : end;
      if (from >= to) continue;
      mapped.add(
        _PlannedSegment(
          memoryStart: from,
          memoryEnd: to,
          fileOffset: from - start,
          perms: entry.perms,
        ),
      );
    }
    if (mapped.isEmpty) {
      throw AnalysisException('指定范围内没有可读映射');
    }
    final notes = <String>[];
    final covered = mapped.fold<int>(0, (sum, item) => sum + item.size);
    if (covered < end - start) {
      notes.add('范围内有 ${(end - start - covered) ~/ 1024} KB 未映射，输出文件中补 0');
    }
    return _dump(
      destination: destination,
      fileSize: end - start,
      segments: mapped,
      layout: 'region',
      notes: notes,
      onProgress: onProgress,
      onBytes: onBytes,
    );
  }

  String defaultDumpPath(String fileName) {
    final safe = fileName.replaceAll(RegExp(r'[^\w.\-+]'), '_');
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return '${AnalysisStorage.androidExportDir}/dumps/${safe}_$stamp.bin';
  }

  Future<DumpResult> _dump({
    required String destination,
    required int fileSize,
    required List<_PlannedSegment> segments,
    required String layout,
    required List<String> notes,
    void Function(String message)? onProgress,
    void Function(int doneBytes, int totalBytes)? onBytes,
  }) async {
    final watch = Stopwatch()..start();
    var plannedBytes = segments.fold<int>(0, (sum, item) => sum + item.size);
    var truncated = false;
    if (plannedBytes > maxDumpBytes) {
      var remaining = maxDumpBytes;
      final limited = <_PlannedSegment>[];
      for (final segment in segments) {
        if (remaining <= 0) break;
        final take = segment.size > remaining ? remaining : segment.size;
        limited.add(
          _PlannedSegment(
            memoryStart: segment.memoryStart,
            memoryEnd: segment.memoryStart + take,
            fileOffset: segment.fileOffset,
            perms: segment.perms,
          ),
        );
        remaining -= take;
      }
      segments = limited;
      plannedBytes = maxDumpBytes;
      truncated = true;
      notes.add('超过 maxDumpBytes 限制，输出已截断');
    }

    // 截断时不要把整个逻辑范围都建成稀疏文件，按实际写入的尾部收缩。
    if (truncated) {
      var usedExtent = 0;
      for (final segment in segments) {
        final end = segment.fileOffset + segment.size;
        if (end > usedExtent) usedExtent = end;
      }
      if (usedExtent > 0) fileSize = usedExtent;
    }

    final temp = await fs.storage.cachePath(
      'dump_${DateTime.now().microsecondsSinceEpoch}.bin',
    );
    final tempFile = File(temp);
    final handle = await tempFile.open(mode: FileMode.write);
    try {
      await handle.truncate(fileSize);
      await handle.close();
    } catch (_) {
      // 某些平台不支持稀疏截断，交给写入阶段自然增长。
    }

    final unreadable = <AddressRange>[];
    final segmentInfos = <DumpSegmentInfo>[];
    var engine = 'dd';
    var bytesDone = 0;
    final root = await fs.shell.hasRoot();
    if (!root) engine = 'read';

    for (final segment in segments) {
      final info = await _writeSegment(
        segment: segment,
        tempPath: temp,
        engine: engine,
        unreadable: unreadable,
        onEngineFallback: (fallback) {
          engine = fallback;
          notes.add('dd 直写不可用，已切换为分块读取');
        },
        onBytes: (delta) {
          bytesDone += delta;
          onBytes?.call(bytesDone, plannedBytes);
        },
        onProgress: onProgress,
      );
      segmentInfos.add(info);
    }

    if (engine == 'read') {
      onProgress?.call('校验输出文件…');
    }

    final sha = await fs.sha256OfFile(temp);
    final finalPath = await _finalize(temp, destination);
    watch.stop();
    final writtenTotal = segmentInfos.fold<int>(
      0,
      (sum, info) => sum + info.writtenBytes,
    );
    return DumpResult(
      path: finalPath,
      bytesWritten: writtenTotal > 0
          ? writtenTotal
          : (await _localFileSize(finalPath) ?? fileSize),
      sha256: sha,
      layout: layout,
      segments: segmentInfos,
      unreadableRanges: mergeRanges(unreadable),
      truncated: truncated,
      notes: notes,
      elapsedMs: watch.elapsedMilliseconds,
      engine: engine,
    );
  }

  Future<int?> _localFileSize(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) return await file.length();
    } catch (_) {}
    return null;
  }

  Future<String> _finalize(String temp, String destination) async {
    // 目标在应用目录内：dart 直接重命名；否则用 root 复制到用户可见路径。
    try {
      final target = File(destination);
      final parent = target.parent;
      if (!await parent.exists()) {
        await parent.create(recursive: true);
      }
      await File(temp).rename(destination);
      return destination;
    } catch (_) {
      // 继续走 root 复制。
    }
    final copied = await fs.copy(temp, destination);
    if (!copied) {
      throw AnalysisException('无法把 dump 写入目标路径: $destination');
    }
    try {
      await File(temp).delete();
    } catch (_) {}
    return destination;
  }

  Future<DumpSegmentInfo> _writeSegment({
    required _PlannedSegment segment,
    required String tempPath,
    required String engine,
    required List<AddressRange> unreadable,
    required void Function(String engine) onEngineFallback,
    required void Function(int delta) onBytes,
    void Function(String message)? onProgress,
  }) async {
    var currentEngine = engine;
    var written = 0;
    var failed = 0;
    var cursor = segment.memoryStart;
    while (cursor < segment.memoryEnd) {
      var take = segment.memoryEnd - cursor;
      if (take > sliceBytes) take = sliceBytes;
      final sliceEnd = cursor + take;
      final fileOffset = segment.fileOffset + (cursor - segment.memoryStart);
      final aligned =
          (cursor % _pageSize == 0) && (fileOffset % _pageSize == 0);
      if (currentEngine == 'dd' && aligned) {
        final outcome = await _ddSlice(
          memoryStart: cursor,
          memoryEnd: sliceEnd,
          fileOffset: fileOffset,
          tempPath: tempPath,
        );
        if (outcome == _DdOutcome.unavailable) {
          currentEngine = 'read';
          onEngineFallback('read');
          continue;
        }
        if (outcome == _DdOutcome.ok) {
          written += take;
          onBytes(take);
          cursor = sliceEnd;
          continue;
        }
        // 读失败：二分定位不可读页。
        final (okBytes, badRanges) = await _ddBisect(
          memoryStart: cursor,
          memoryEnd: sliceEnd,
          fileOffset: fileOffset,
          tempPath: tempPath,
        );
        written += okBytes;
        failed += badRanges.fold<int>(0, (sum, range) => sum + range.size);
        unreadable.addAll(badRanges);
        onBytes(take);
        cursor = sliceEnd;
        continue;
      }
      if (currentEngine == 'dd' && !aligned) {
        // 非页对齐的边缘：直接用内存读取器，避免 dd 偏移错位。
        final bytes = await memory.readExact(cursor, take);
        final outcome = await _writePartial(
          tempPath: tempPath,
          fileOffset: fileOffset,
          start: cursor,
          end: sliceEnd,
          bytes: bytes,
          unreadable: unreadable,
        );
        written += outcome.written;
        failed += outcome.failed;
        onBytes(take);
        cursor = sliceEnd;
        continue;
      }
      final bytes = await memory.readExact(cursor, take);
      final outcome = await _writePartial(
        tempPath: tempPath,
        fileOffset: fileOffset,
        start: cursor,
        end: sliceEnd,
        bytes: bytes,
        unreadable: unreadable,
      );
      written += outcome.written;
      failed += outcome.failed;
      onBytes(take);
      cursor = sliceEnd;
    }
    return DumpSegmentInfo(
      memoryStart: segment.memoryStart,
      memoryEnd: segment.memoryEnd,
      fileOffset: segment.fileOffset,
      perms: segment.perms,
      writtenBytes: written,
      unreadableBytes: failed,
    );
  }

  Future<({int written, int failed})> _writePartial({
    required String tempPath,
    required int fileOffset,
    required int start,
    required int end,
    required Uint8List? bytes,
    required List<AddressRange> unreadable,
  }) async {
    if (bytes == null || bytes.isEmpty) {
      unreadable.add(AddressRange(start, end));
      return (written: 0, failed: end - start);
    }
    await _writeRange(tempPath, fileOffset, bytes);
    if (bytes.length >= end - start) {
      return (written: bytes.length, failed: 0);
    }
    // 短读：剩下的是不可读区间，文件里保持 0。
    unreadable.add(AddressRange(start + bytes.length, end));
    return (written: bytes.length, failed: end - start - bytes.length);
  }

  Future<void> _writeRange(String path, int offset, Uint8List bytes) async {
    final handle = await File(path).open(mode: FileMode.append);
    try {
      await handle.setPosition(offset);
      await handle.writeFrom(bytes);
    } finally {
      await handle.close();
    }
  }

  Future<_DdOutcome> _ddSlice({
    required int memoryStart,
    required int memoryEnd,
    required int fileOffset,
    required String tempPath,
  }) async {
    final startPage = memoryStart ~/ _pageSize;
    final pages = ((memoryEnd - memoryStart) + _pageSize - 1) ~/ _pageSize;
    final seekPage = fileOffset ~/ _pageSize;
    final command =
        'dd if=${DeviceShell.quote('/proc/$pid/mem')} of=${DeviceShell.quote(tempPath)} '
        'bs=$_pageSize skip=$startPage seek=$seekPage count=$pages '
        'conv=notrunc 2>/dev/null; echo "JXRC:\$?"';
    final result = await fs.shell.run(command, timeoutSeconds: 120);
    if (result.exitCode != 0) return _DdOutcome.unavailable;
    final marker = RegExp(r'JXRC:(-?\d+)').firstMatch(result.stdout);
    if (marker == null) return _DdOutcome.unavailable;
    final code = int.tryParse(marker.group(1)!) ?? -1;
    if (code == 127) return _DdOutcome.unavailable;
    return code == 0 ? _DdOutcome.ok : _DdOutcome.failed;
  }

  Future<(int, List<AddressRange>)> _ddBisect({
    required int memoryStart,
    required int memoryEnd,
    required int fileOffset,
    required String tempPath,
  }) async {
    if (memoryEnd - memoryStart <= _pageSize) {
      return (0, [AddressRange(memoryStart, memoryEnd)]);
    }
    final middle =
        memoryStart +
        (((memoryEnd - memoryStart) ~/ 2) ~/ _pageSize) * _pageSize;
    if (middle <= memoryStart || middle >= memoryEnd) {
      return (0, [AddressRange(memoryStart, memoryEnd)]);
    }
    final ok = <int>[0];
    final bad = <AddressRange>[];
    final first = await _ddSlice(
      memoryStart: memoryStart,
      memoryEnd: middle,
      fileOffset: fileOffset,
      tempPath: tempPath,
    );
    if (first == _DdOutcome.ok) {
      ok[0] += middle - memoryStart;
    } else if (first == _DdOutcome.failed) {
      final (subOk, subBad) = await _ddBisect(
        memoryStart: memoryStart,
        memoryEnd: middle,
        fileOffset: fileOffset,
        tempPath: tempPath,
      );
      ok[0] += subOk;
      bad.addAll(subBad);
    } else {
      return (0, [AddressRange(memoryStart, memoryEnd)]);
    }
    final secondOffset = fileOffset + (middle - memoryStart);
    final second = await _ddSlice(
      memoryStart: middle,
      memoryEnd: memoryEnd,
      fileOffset: secondOffset,
      tempPath: tempPath,
    );
    if (second == _DdOutcome.ok) {
      ok[0] += memoryEnd - middle;
    } else if (second == _DdOutcome.failed) {
      final (subOk, subBad) = await _ddBisect(
        memoryStart: middle,
        memoryEnd: memoryEnd,
        fileOffset: secondOffset,
        tempPath: tempPath,
      );
      ok[0] += subOk;
      bad.addAll(subBad);
    } else {
      bad.add(AddressRange(middle, memoryEnd));
    }
    return (ok[0], bad);
  }
}

class _PlannedSegment {
  const _PlannedSegment({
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

enum _DdOutcome { ok, failed, unavailable }

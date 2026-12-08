import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:JsxposedX/features/ai/domain/contracts/ai_chat_tool_handler.dart';
import 'package:JsxposedX/features/ai/domain/models/ai_tool_call.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/byte_tools.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/code_workspace.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/device_io.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/elf_image.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/il2cpp_metadata.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/il2cpp_runtime.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/memory_analysis.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/memory_analysis_tool_definitions.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/proc_maps.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/memory_ai_overlay_tool_handlers.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/repositories/memory_query_repository.dart';
import 'package:JsxposedX/generated/memory_tool.g.dart';

/// 长任务工具的超时覆盖（默认 30 秒对 dump/扫描来说太短）。
const Map<String, Duration> memoryAnalysisToolTimeouts = {
  'get_modules': Duration(minutes: 2),
  'dump_module_to_file': Duration(minutes: 20),
  'dump_memory_region_to_file': Duration(minutes: 20),
  'pull_file_to_host': Duration(minutes: 10),
  'read_file': Duration(minutes: 2),
  'write_file': Duration(minutes: 5),
  'list_dir': Duration(minutes: 1),
  'list_open_files': Duration(minutes: 2),
  'list_threads': Duration(minutes: 2),
  'get_elf_header': Duration(minutes: 2),
  'get_elf_segments': Duration(minutes: 2),
  'get_elf_sections': Duration(minutes: 2),
  'list_exports': Duration(minutes: 2),
  'list_imports': Duration(minutes: 2),
  'parse_global_metadata': Duration(minutes: 8),
  'dump_il2cpp': Duration(minutes: 30),
  'find_il2cpp_api': Duration(minutes: 20),
  'get_il2cpp_method_address': Duration(minutes: 20),
  'list_il2cpp_classes': Duration(minutes: 5),
  'list_il2cpp_methods': Duration(minutes: 5),
  'scan_string_literals': Duration(minutes: 5),
  'search_string_pattern': Duration(minutes: 8),
  'search_pointer_to': Duration(minutes: 8),
  'scan_unicode_strings': Duration(minutes: 8),
  'snapshot_region': Duration(minutes: 3),
  'diff_snapshot': Duration(minutes: 3),
};

Iterable<AiChatToolHandler> buildMemoryAnalysisToolHandlers({
  required MemoryAiOverlayToolRuntimeContext context,
}) sync* {
  final toolkit = MemoryAnalysisToolkit(
    pid: context.pid,
    repository: context.memoryQueryRepository,
    packageName: context.processInfo.packageName,
  );
  for (final definition in MemoryAnalysisToolDefinitions.all) {
    yield MemoryAnalysisToolHandler(
      toolName: definition.name,
      toolkit: toolkit,
    );
  }
}

class MemoryAnalysisToolHandler implements AiChatToolHandler {
  const MemoryAnalysisToolHandler({
    required this.toolName,
    required this.toolkit,
  });

  @override
  final String toolName;

  final MemoryAnalysisToolkit toolkit;

  @override
  Future<String> handle(
    AiToolCall call, {
    AiToolProgressCallback? onProgress,
  }) async {
    try {
      return await toolkit.execute(toolName, call, onProgress: onProgress);
    } on AnalysisException {
      rethrow;
    } on FormatException catch (error) {
      throw AnalysisException(error.message);
    } catch (error) {
      throw AnalysisException('$toolName 失败: $error');
    }
  }
}

class MemoryAnalysisToolkit {
  MemoryAnalysisToolkit({
    required this.pid,
    required this.repository,
    this.packageName,
    DeviceFileSystem? fileSystem,
    AnalysisStorage? storage,
  }) : fs = fileSystem ?? DeviceFileSystem(),
       storage = storage ?? AnalysisStorage();

  final int pid;
  final MemoryQueryRepository repository;
  final String? packageName;
  final DeviceFileSystem fs;
  final AnalysisStorage storage;

  late final ProcessInspector inspector = ProcessInspector(pid: pid, fs: fs);
  late final ProcessMemoryReader memory = ProcessMemoryReader(
    pid: pid,
    repository: repository,
  );
  late final CodeWorkspace workspace = CodeWorkspace(storage: storage, fs: fs);

  final Map<String, Il2CppMetadata> _metadataCache = {};
  final Map<String, Il2CppRuntime?> _runtimeCache = {};
  final Map<String, _MemorySnapshot> _snapshots = {};
  int _snapshotBytes = 0;

  static const int _maxSnapshotBytes = 64 * 1024 * 1024;

  Future<String> execute(
    String toolName,
    AiToolCall call, {
    AiToolProgressCallback? onProgress,
  }) async {
    switch (toolName) {
      case 'read_proc_maps':
        return _readProcMaps(call);
      case 'get_modules':
        return _getModules(call);
      case 'dump_module_to_file':
        return _dumpModule(call, onProgress: onProgress);
      case 'dump_memory_region_to_file':
        return _dumpRegion(call, onProgress: onProgress);
      case 'read_file':
        return _readFile(call);
      case 'write_file':
        return _writeFile(call);
      case 'list_dir':
        return _listDir(call);
      case 'pull_file_to_host':
        return _pullFileToHost(call);
      case 'list_open_files':
        return _listOpenFiles(call);
      case 'list_threads':
        return _listThreads(call);
      case 'get_elf_header':
        return _getElfHeader(call);
      case 'get_elf_segments':
        return _getElfSegments(call);
      case 'get_elf_sections':
        return _getElfSections(call);
      case 'list_exports':
        return _listSymbols(call, exports: true);
      case 'list_imports':
        return _listSymbols(call, exports: false);
      case 'resolve_symbol':
        return _resolveSymbol(call);
      case 'rva_to_address':
        return _rvaToAddress(call);
      case 'address_to_rva':
        return _addressToRva(call);
      case 'parse_global_metadata':
        return _parseGlobalMetadata(call);
      case 'dump_il2cpp':
        return _dumpIl2Cpp(call, onProgress: onProgress);
      case 'find_il2cpp_api':
        return _findIl2CppApi(call, onProgress: onProgress);
      case 'get_il2cpp_method_address':
        return _getIl2CppMethodAddress(call, onProgress: onProgress);
      case 'list_il2cpp_classes':
        return _listIl2CppClasses(call);
      case 'list_il2cpp_methods':
        return _listIl2CppMethods(call);
      case 'scan_string_literals':
        return _scanStringLiterals(call);
      case 'hex_dump':
        return _hexDump(call);
      case 'get_memory_region_perms':
        return _regionPerms(call);
      case 'search_string_pattern':
        return _searchPattern(call, onProgress: onProgress);
      case 'search_pointer_to':
        return _searchPointer(call, onProgress: onProgress);
      case 'scan_unicode_strings':
        return _scanUnicode(call, onProgress: onProgress);
      case 'snapshot_region':
        return _snapshotRegion(call);
      case 'diff_snapshot':
        return _diffSnapshot(call);
      case 'get_breakpoint_hit_context':
        return _breakpointHitContext(call);
      case 'code_workspace_list':
        return _codeList(call);
      case 'code_workspace_read':
        return _codeRead(call);
      case 'code_workspace_write':
        return _codeWrite(call);
      case 'code_workspace_patch':
        return _codePatch(call);
      case 'code_workspace_delete':
        return _codeDelete(call);
      case 'code_workspace_export':
        return _codeExport(call);
      default:
        throw AnalysisException('未知工具: $toolName');
    }
  }

  // ───────────────────────── 文件 / 进程 ─────────────────────────

  Future<String> _readProcMaps(AiToolCall call) async {
    final filter = call.getString('pathFilter').toLowerCase();
    final readableOnly = _bool(call, 'readableOnly', false);
    final limit = _int(call, 'limit', 200, min: 1, max: 2000);
    final maps = await inspector.readMaps();
    final filtered = maps
        .where((entry) {
          if (readableOnly && !entry.isReadable) return false;
          if (filter.isEmpty) return true;
          return (entry.path ?? '').toLowerCase().contains(filter);
        })
        .toList(growable: false);
    if (filtered.isEmpty) return '没有匹配的映射。';
    final buffer = StringBuffer()
      ..writeln(
        '共 ${maps.length} 条映射，匹配 ${filtered.length} 条'
        '${filtered.length > limit ? '（仅显示前 $limit 条）' : ''}：',
      );
    for (final entry in filtered.take(limit)) {
      final path = entry.path ?? '';
      buffer.writeln(
        '${hex(entry.start)}-${hex(entry.end)} ${entry.perms} '
        'off=${hex(entry.offset)} inode=${entry.inode} $path',
      );
    }
    return buffer.toString().trim();
  }

  Future<String> _getModules(AiToolCall call) async {
    final filter = call.getString('nameFilter').toLowerCase();
    final includeElf = _bool(call, 'includeElf', false);
    final limit = _int(call, 'limit', 64, min: 1, max: 512);
    final modules = await inspector.readModules(
      withElf: includeElf,
      maxElfModules: 16,
    );
    final filtered = modules
        .where((module) {
          if (filter.isEmpty) return true;
          return module.name.toLowerCase().contains(filter) ||
              module.path.toLowerCase().contains(filter);
        })
        .toList(growable: false);
    if (filtered.isEmpty) return '没有匹配的模块。';
    final buffer = StringBuffer()
      ..writeln(
        '共 ${modules.length} 个模块，匹配 ${filtered.length} 个'
        '${filtered.length > limit ? '（仅显示前 $limit 个）' : ''}：',
      );
    for (final module in filtered.take(limit)) {
      buffer.writeln();
      buffer.writeln(
        '${module.name}  base=${hex(module.base)} end=${hex(module.end)} '
        'span=${_humanBytes(module.size)}'
        '${module.fileSize > 0 ? ' file=${_humanBytes(module.fileSize)}' : ''}',
      );
      buffer.writeln(
        '  path=${module.path}${module.deleted ? ' (deleted)' : ''} '
        'inode=${module.inode} exec=${module.hasExecutableMapping} '
        'layout=${module.layoutConsistent ? 'consistent' : 'INCONSISTENT'}'
        '${module.elf == null ? '' : ' elf=${module.elf!.machineName}/${module.elf!.bitness}bit'}',
      );
      for (final segment in module.segments.take(8)) {
        buffer.writeln(
          '  ${hex(segment.start)}-${hex(segment.end)} ${segment.perms} '
          'fileOff=${hex(segment.offset)} rva=${hex(segment.relativeStart)}',
        );
      }
      if (module.segments.length > 8) {
        buffer.writeln('  …(${module.segments.length - 8} more segments)');
      }
    }
    return buffer.toString().trim();
  }

  Future<String> _dumpModule(
    AiToolCall call, {
    AiToolProgressCallback? onProgress,
  }) async {
    final moduleName = _requiredString(call, 'moduleName');
    final outputPath = call.getString('outputPath');
    final rebuild = _bool(call, 'rebuildElfLayout', true);
    final maxBytes = _int(
      call,
      'maxBytes',
      512 * 1024 * 1024,
      min: 4096,
      max: 4 * 1024 * 1024 * 1024,
    );
    onProgress?.call('定位模块 $moduleName…');
    final module = await inspector.findModule(moduleName);
    if (module == null) {
      throw AnalysisException('找不到模块: $moduleName（先用 get_modules 确认名字）');
    }
    onProgress?.call(
      'dump ${module.name} (${_humanBytes(module.size)})，重建 ELF 布局=$rebuild…',
    );
    final dumper = MemoryDumpService(
      pid: pid,
      fs: fs,
      memory: memory,
      maxDumpBytes: maxBytes,
    );
    final result = await dumper.dumpModule(
      module: module,
      outputPath: outputPath,
      rebuildElfLayout: rebuild,
      onProgress: onProgress,
    );
    return _formatDumpResult(result, title: '模块 ${module.name}');
  }

  Future<String> _dumpRegion(
    AiToolCall call, {
    AiToolProgressCallback? onProgress,
  }) async {
    final start = _address(call, 'start', required: true)!;
    final end = _address(call, 'end', required: true)!;
    final outputPath = call.getString('outputPath');
    final label = call.getString('label');
    final maxBytes = _int(
      call,
      'maxBytes',
      512 * 1024 * 1024,
      min: 4096,
      max: 4 * 1024 * 1024 * 1024,
    );
    onProgress?.call('dump ${hex(start)}-${hex(end)}…');
    final dumper = MemoryDumpService(
      pid: pid,
      fs: fs,
      memory: memory,
      maxDumpBytes: maxBytes,
    );
    final result = await dumper.dumpRegion(
      start: start,
      end: end,
      outputPath: outputPath,
      label: label.isEmpty ? null : label,
      onProgress: onProgress,
    );
    return _formatDumpResult(result, title: '内存区间');
  }

  String _formatDumpResult(DumpResult result, {required String title}) {
    final buffer = StringBuffer()
      ..writeln('$title 已导出')
      ..writeln('路径: ${result.path}')
      ..writeln(
        '写入: ${_humanBytes(result.bytesWritten)}  '
        '布局: ${result.layout}  引擎: ${result.engine}  '
        '耗时: ${(result.elapsedMs / 1000).toStringAsFixed(1)}s',
      )
      ..writeln('sha256: ${result.sha256 ?? '(不可用)'}');
    if (result.truncated) buffer.writeln('⚠ 已达到 maxBytes，输出被截断');
    if (result.unreadableRanges.isNotEmpty) {
      final total = result.unreadableRanges.fold<int>(
        0,
        (sum, range) => sum + range.size,
      );
      buffer.writeln(
        '不可读: ${result.unreadableRanges.length} 段 / ${_humanBytes(total)}'
        '（文件中补 0）',
      );
      for (final range in result.unreadableRanges.take(8)) {
        buffer.writeln('  $range');
      }
      if (result.unreadableRanges.length > 8) {
        buffer.writeln('  …(${result.unreadableRanges.length - 8} more)');
      }
    }
    if (result.notes.isNotEmpty) {
      for (final note in result.notes) {
        buffer.writeln('提示: $note');
      }
    }
    buffer.writeln(
      '取回文件: 用 pull_file_to_host(path="${result.path}") 复制到 Download'
      '，或直接在文件管理器打开该路径。',
    );
    return buffer.toString().trim();
  }

  Future<String> _readFile(AiToolCall call) async {
    final path = _requiredString(call, 'path');
    final offset = _int(call, 'offset', 0, min: 0, max: 1 << 40);
    final maxBytes = _int(
      call,
      'maxBytes',
      64 * 1024,
      min: 16,
      max: 8 * 1024 * 1024,
    );
    final encoding = call.getString('encoding', 'auto');
    final stat = await fs.stat(path);
    if (stat == null) throw AnalysisException('文件不存在或无权读取: $path');
    if (stat.isDirectory) {
      return '这是一个目录，请用 list_dir: $path';
    }
    final bytes = await fs.readBytes(
      path,
      offset: offset,
      length: maxBytes,
      maxLength: maxBytes,
    );
    final buffer = StringBuffer()
      ..writeln('文件: $path')
      ..writeln('大小: ${_humanBytes(stat.size)}  inode: ${stat.inode}')
      ..writeln('读取: offset=$offset, ${bytes.length}/$maxBytes 字节');
    if (bytes.isEmpty) return buffer.toString().trim();

    if (encoding == 'base64') {
      buffer
        ..writeln()
        ..writeln(base64Encode(bytes));
      return buffer.toString().trim();
    }
    if (encoding == 'hex') {
      buffer
        ..writeln()
        ..writeln(formatHexDump(bytes, baseAddress: offset, maxLines: 64));
      return buffer.toString().trim();
    }
    final looksText = _looksLikeText(bytes);
    if (encoding == 'utf8' || (encoding == 'auto' && looksText)) {
      buffer
        ..writeln()
        ..writeln(utf8.decode(bytes, allowMalformed: true));
      if (stat.size > offset + bytes.length) {
        buffer.writeln('…（文件还有更多内容）');
      }
      return buffer.toString().trim();
    }
    buffer
      ..writeln('（二进制内容，显示 hex）')
      ..writeln()
      ..writeln(formatHexDump(bytes, baseAddress: offset, maxLines: 64));
    return buffer.toString().trim();
  }

  bool _looksLikeText(Uint8List bytes) {
    final sample = bytes.length > 4096 ? bytes.sublist(0, 4096) : bytes;
    if (sample.isEmpty) return true;
    var printable = 0;
    for (final byte in sample) {
      if ((byte >= 0x20 && byte < 0x7f) ||
          byte == 0x09 ||
          byte == 0x0a ||
          byte == 0x0d ||
          byte >= 0xc0) {
        printable++;
      }
    }
    return printable / sample.length >= 0.9;
  }

  Future<String> _writeFile(AiToolCall call) async {
    final path = _requiredString(call, 'path');
    final content = call.getString('content');
    final encoding = call.getString('encoding', 'utf8');
    final append = _bool(call, 'append', false);
    final bytes = switch (encoding) {
      'hex' => _decodeHex(content),
      'base64' => base64Decode(content.replaceAll(RegExp(r'\s'), '')),
      _ => Uint8List.fromList(utf8.encode(content)),
    };
    await fs.writeBytes(path, bytes, append: append);
    final stat = await fs.stat(path);
    final sha = await fs.sha256OfFile(path);
    return [
      '已写入: $path',
      '内容: ${bytes.length} 字节（encoding=$encoding, append=$append）',
      if (stat != null) '文件大小: ${_humanBytes(stat.size)}',
      if (sha != null) 'sha256: $sha',
    ].join('\n');
  }

  Future<String> _listDir(AiToolCall call) async {
    final path = _requiredString(call, 'path');
    final entries = await fs.listDir(path);
    if (entries.isEmpty) return '目录为空: $path';
    final buffer = StringBuffer()..writeln('$path（${entries.length} 项）');
    for (final entry in entries) {
      final type = entry.isDirectory
          ? 'd'
          : entry.isLink
          ? 'l'
          : '-';
      buffer.writeln(
        '$type ${entry.perms} ${entry.owner}/${entry.group} '
        '${entry.size.toString().padLeft(10)} ${entry.name}',
      );
    }
    return buffer.toString().trim();
  }

  Future<String> _pullFileToHost(AiToolCall call) async {
    final path = _requiredString(call, 'path');
    final requested = call.getString('destination');
    final overwrite = _bool(call, 'overwrite', true);
    final stat = await fs.stat(path);
    if (stat == null || stat.isDirectory) {
      throw AnalysisException('源文件不存在或不是文件: $path');
    }
    final name = path.split('/').last;
    var destination = requested.trim().isEmpty
        ? '${AnalysisStorage.androidExportDir}/$name'
        : requested.trim();
    if (destination.endsWith('/')) destination = '$destination$name';
    final destinationStat = await fs.stat(destination);
    if (destinationStat != null && destinationStat.isDirectory) {
      destination = '$destination/$name';
    }
    if (!overwrite && await fs.exists(destination)) {
      throw AnalysisException('目标已存在: $destination（overwrite=false）');
    }
    var copied = await fs.copy(path, destination);
    var note = '';
    if (!copied) {
      final fallback = await storage.filesPath('exports');
      destination = '$fallback/$name';
      copied = await fs.copy(path, destination);
      note = '\n注意: 无法写入 Download，已导出到应用外部目录';
    }
    if (!copied) {
      throw AnalysisException('复制失败: $path → $destination');
    }
    final finalStat = await fs.stat(destination);
    final sha = await fs.sha256OfFile(destination);
    return [
      '已导出: $destination',
      '大小: ${_humanBytes(finalStat?.size ?? stat.size)}',
      if (sha != null) 'sha256: $sha',
      '源文件: $path',
      if (note.isNotEmpty) note.trim(),
    ].join('\n');
  }

  Future<String> _listOpenFiles(AiToolCall call) async {
    final filter = call.getString('filter').toLowerCase();
    final files = await inspector.readOpenFiles();
    final filtered = files
        .where((file) {
          if (filter.isEmpty) return true;
          return file.target.toLowerCase().contains(filter);
        })
        .toList(growable: false);
    if (filtered.isEmpty) return '没有匹配的打开文件。';
    final buffer = StringBuffer()
      ..writeln('共 ${files.length} 个 fd，匹配 ${filtered.length} 个：');
    for (final file in filtered.take(300)) {
      buffer.writeln(
        'fd=${file.fd}  ${file.target}${file.deleted ? '  (deleted)' : ''}',
      );
    }
    return buffer.toString().trim();
  }

  Future<String> _listThreads(AiToolCall call) async {
    final limit = _int(call, 'limit', 120, min: 1, max: 1000);
    final threads = await inspector.readThreads();
    if (threads.isEmpty) return '无法读取线程列表。';
    final buffer = StringBuffer()
      ..writeln('线程数: ${threads.length}（CLK_TCK 按 100 估算 CPU 时间）');
    for (final thread in threads.take(limit)) {
      final cpuMs = ((thread.utimeTicks + thread.stimeTicks) * 10).toString();
      buffer.writeln(
        'tid=${thread.tid} state=${thread.state} name=${thread.name} '
        'cpu=${cpuMs}ms prio=${thread.priority} nice=${thread.nice}'
        '${thread.wchan == null ? '' : ' wchan=${thread.wchan}'}'
        '${thread.syscall == null ? '' : ' syscall=${thread.syscall}'}',
      );
    }
    return buffer.toString().trim();
  }

  // ───────────────────────── ELF ─────────────────────────

  Future<ModuleInfo> _moduleOrThrow(String query) async {
    final module = await inspector.findModule(query);
    if (module == null) {
      throw AnalysisException('找不到模块: $query（用 get_modules 查看可用的名字）');
    }
    return module;
  }

  ElfImage _elfOrThrow(ModuleInfo module) {
    final elf = module.elf;
    if (elf == null) {
      throw AnalysisException(
        '模块 ${module.name} 的 ELF 无法解析（文件可能被删除或不可读）；'
        '可以改用 dump_module_to_file 后离线分析',
      );
    }
    return elf;
  }

  Future<String> _getElfHeader(AiToolCall call) async {
    final module = await _moduleOrThrow(_requiredString(call, 'module'));
    final elf = _elfOrThrow(module);
    return [
      'ELF: ${module.name}',
      'class: ${elf.bitness}-bit ${elf.endian == Endian.little ? 'LE' : 'BE'}',
      'type: ${elf.typeName}  machine: ${elf.machineName}',
      'entry: ${hex(elf.entryPoint)}  (absolute: ${hex(module.base + elf.entryPoint)})',
      'program headers: ${elf.segments.length} @ ${hex(elf.programHeaderOffset)}',
      'section headers: ${elf.sections.length} @ ${hex(elf.sectionHeaderOffset)}',
      'file length: ${_humanBytes(elf.fileLength)}  load segments: ${elf.loadSegments.length}',
      'module base: ${hex(module.base)}  span: ${_humanBytes(module.size)}',
    ].join('\n');
  }

  Future<String> _getElfSegments(AiToolCall call) async {
    final module = await _moduleOrThrow(_requiredString(call, 'module'));
    final elf = _elfOrThrow(module);
    final maps = await inspector.readMaps();
    bool mapped(int start, int end) =>
        maps.any((entry) => entry.start < end && start < entry.end);
    final buffer = StringBuffer()
      ..writeln('${module.name} 的 program headers（base=${hex(module.base)}）：');
    for (final segment in elf.segments) {
      final absoluteStart = module.base + segment.virtualAddress;
      final absoluteEnd = absoluteStart + segment.memorySize;
      buffer.writeln(
        '${segment.typeName.padRight(14)} ${segment.permString} '
        'fileOff=${hex(segment.offset)} vaddr=${hex(segment.virtualAddress)} '
        'filesz=${_humanBytes(segment.fileSize)} memsz=${_humanBytes(segment.memorySize)}'
        ' → ${hex(absoluteStart)}-${hex(absoluteEnd)} '
        'mapped=${mapped(absoluteStart, absoluteEnd)}',
      );
    }
    return buffer.toString().trim();
  }

  Future<String> _getElfSections(AiToolCall call) async {
    final module = await _moduleOrThrow(_requiredString(call, 'module'));
    final elf = _elfOrThrow(module);
    final filter = call.getString('filter').toLowerCase();
    final limit = _int(call, 'limit', 100, min: 1, max: 500);
    final sections = elf.sections
        .where((section) {
          if (filter.isEmpty) return true;
          return section.name.toLowerCase().contains(filter);
        })
        .toList(growable: false);
    if (sections.isEmpty) return '没有匹配的 section。';
    final buffer = StringBuffer()..writeln('${module.name} 的 section headers：');
    for (final section in sections.take(limit)) {
      buffer.writeln(
        '${section.name.padRight(24)} ${section.flagsLabel.padRight(4)} '
        'addr=${hex(section.address)} off=${hex(section.offset)} '
        'size=${_humanBytes(section.size)} type=${_sectionTypeName(section.type)}',
      );
    }
    return buffer.toString().trim();
  }

  String _sectionTypeName(int type) => switch (type) {
    1 => 'PROGBITS',
    2 => 'SYMTAB',
    3 => 'STRTAB',
    8 => 'NOBITS',
    9 => 'REL',
    11 => 'DYNSYM',
    14 => 'INIT_ARRAY',
    15 => 'FINI_ARRAY',
    0x6ffffff6 => 'GNU_HASH',
    _ => '0x${type.toRadixString(16)}',
  };

  Future<String> _listSymbols(AiToolCall call, {required bool exports}) async {
    final module = await _moduleOrThrow(_requiredString(call, 'module'));
    final elf = _elfOrThrow(module);
    final filter = call.getString('filter').toLowerCase();
    final functionsOnly = _bool(call, 'functionsOnly', false);
    final limit = _int(call, 'limit', 200, min: 1, max: 2000);
    final symbols =
        (exports ? elf.exports : elf.imports)
            .where((symbol) {
              if (functionsOnly && !symbol.isFunction) return false;
              if (filter.isEmpty) return true;
              return symbol.name.toLowerCase().contains(filter);
            })
            .toList(growable: false)
          ..sort((left, right) => left.value.compareTo(right.value));
    if (symbols.isEmpty) return '没有匹配的符号。';
    final buffer = StringBuffer()
      ..writeln(
        '${module.name} ${exports ? '导出' : '导入'}符号 ${symbols.length} 个'
        '${symbols.length > limit ? '（显示前 $limit）' : ''}：',
      );
    for (final symbol in symbols.take(limit)) {
      final absolute = exports ? module.base + symbol.value : 0;
      buffer.writeln(
        '${symbol.name}  0x${symbol.value.toRadixString(16)}'
        '${exports ? '  abs=${hex(absolute)}' : ''}'
        '  size=${symbol.size} ${symbol.bindingName}/${symbol.typeName}',
      );
    }
    return buffer.toString().trim();
  }

  Future<String> _resolveSymbol(AiToolCall call) async {
    final module = await _moduleOrThrow(_requiredString(call, 'module'));
    final elf = _elfOrThrow(module);
    final name = _requiredString(call, 'symbol');
    final exact = _bool(call, 'exact', true);
    final symbol = elf.resolveSymbol(name, exact: exact);
    if (symbol == null) {
      return '未找到符号 $name（可以先 list_exports filter="$name"）';
    }
    return [
      '符号: ${symbol.name}',
      'module: ${module.name}  base: ${hex(module.base)}',
      'rva: 0x${symbol.value.toRadixString(16)}',
      'absolute: ${hex(module.base + symbol.value)}',
      'size: ${symbol.size}  type: ${symbol.typeName}  binding: ${symbol.bindingName}',
      'undefined: ${symbol.isUndefined}',
      if (elf.rvaToFileOffset(symbol.value) != null)
        'fileOffset: ${hex(elf.rvaToFileOffset(symbol.value)!)}',
    ].join('\n');
  }

  Future<String> _rvaToAddress(AiToolCall call) async {
    final module = await _moduleOrThrow(_requiredString(call, 'module'));
    final rva = _address(call, 'rva', required: true)!;
    final toFileOffset = _bool(call, 'toFileOffset', false);
    final elf = module.elf;
    if (toFileOffset) {
      final offset = elf?.rvaToFileOffset(rva);
      if (offset == null) {
        throw AnalysisException('RVA ${hex(rva)} 不在任何 PT_LOAD/section 的文件范围内');
      }
      return 'RVA ${hex(rva)} → fileOffset ${hex(offset)}（${module.name}）';
    }
    final address = module.base + rva;
    final segment = elf?.segmentForVirtualAddress(rva);
    return [
      '${module.name}: RVA ${hex(rva)} → ${hex(address)}',
      if (segment != null)
        '所在段: ${segment.typeName} ${segment.permString} '
            '(vaddr=${hex(segment.virtualAddress)}, filesz=${segment.fileSize})',
    ].join('\n');
  }

  Future<String> _addressToRva(AiToolCall call) async {
    final module = await _moduleOrThrow(_requiredString(call, 'module'));
    final address = _address(call, 'address', required: true)!;
    if (!module.contains(address)) {
      throw AnalysisException(
        '${hex(address)} 不在 ${module.name} 的范围 '
        '${hex(module.base)}-${hex(module.end)}',
      );
    }
    final rva = address - module.base;
    final fileOffset = module.elf?.rvaToFileOffset(rva);
    return [
      '${hex(address)} → RVA ${hex(rva)}（${module.name}）',
      if (fileOffset != null) 'fileOffset: ${hex(fileOffset)}',
    ].join('\n');
  }

  // ───────────────────────── IL2CPP ─────────────────────────

  Future<String> _parseGlobalMetadata(AiToolCall call) async {
    final metadata = await _metadata(call);
    final classLimit = _int(call, 'classLimit', 20, min: 0, max: 200);
    final header = StringBuffer()
      ..writeln('IL2CPP global-metadata.dat')
      ..writeln('version: ${metadata.version}')
      ..writeln(
        'images=${metadata.imageDefs.length} assemblies=${metadata.assemblyDefs.length} '
        'types=${metadata.typeDefs.length} methods=${metadata.methodDefs.length} '
        'fields=${metadata.fieldDefs.length} params=${metadata.parameterDefs.length} '
        'stringLiterals=${metadata.stringLiterals.length}',
      )
      ..writeln(
        'string 表: ${metadata.tables['string']}  '
        'literalData 表: ${metadata.tables['stringLiteralData']}',
      );
    if (metadata.warnings.isNotEmpty) {
      for (final warning in metadata.warnings) {
        header.writeln('⚠ $warning');
      }
    }
    final images = metadata.imageDefs
        .map((image) => metadata.stringAt(image.nameIndex))
        .take(20)
        .toList(growable: false);
    if (images.isNotEmpty) {
      header
        ..writeln()
        ..writeln('images: ${images.join(', ')}');
    }
    final assemblies = metadata.assemblyDefs
        .map((assembly) {
          final name = metadata.stringAt(assembly.name.nameIndex);
          final version =
              '${assembly.name.major}.${assembly.name.minor}.'
              '${assembly.name.build}.${assembly.name.revision}';
          return '$name($version)';
        })
        .take(20)
        .toList(growable: false);
    if (assemblies.isNotEmpty) {
      header
        ..writeln()
        ..writeln('assemblies: ${assemblies.join(', ')}');
    }
    if (classLimit > 0) {
      header
        ..writeln()
        ..writeln('前 $classLimit 个类：');
      for (final type in metadata.typeDefs.take(classLimit)) {
        header.writeln(
          '  ${metadata.fullTypeName(type)}  '
          'methods=${type.methodCount} fields=${type.fieldCount} '
          'token=0x${type.token.toRadixString(16)}',
        );
      }
    }
    header.writeln();
    header.writeln(
      '提示: dump_il2cpp 可以导出 dump.cs / classes.csv / string_literals.json。',
    );
    return header.toString().trim();
  }

  Future<String> _dumpIl2Cpp(
    AiToolCall call, {
    AiToolProgressCallback? onProgress,
  }) async {
    final metadata = await _metadata(call);
    final includeMethods = _bool(call, 'includeMethods', true);
    final includeLiterals = _bool(call, 'includeStringLiterals', true);
    final resolveAddresses = _bool(call, 'resolveAddresses', true);
    final outputDir = call.getString('outputDir').trim().isEmpty
        ? '${AnalysisStorage.androidExportDir}/il2cpp'
        : call.getString('outputDir').trim();
    await fs.makeDirs(outputDir);

    Map<Il2CppMethodDefinition, int> methodRvas = const {};
    Il2CppRuntime? runtime;
    ModuleInfo? il2cppModule;
    if (resolveAddresses) {
      runtime = await _il2cppRuntime(call, metadata, onProgress: onProgress);
      if (runtime != null) {
        il2cppModule = await inspector.findModule(_il2cppModuleQuery(call));
        onProgress?.call('解析方法地址…');
        methodRvas = await _collectMethodRvas(runtime, metadata);
      }
    }

    onProgress?.call('生成 dump.cs…');
    final dumpCs = metadata.dumpCSharp(
      includeProperties: includeMethods,
      methodRva: runtime == null
          ? null
          : (_, method) => methodRvas[method] ?? -1,
    );
    final classesCsv = metadata.buildClassesCsv();
    final summaryJson = const JsonEncoder.withIndent(
      '  ',
    ).convert(metadata.toJsonSummary());
    final files = <String, String>{
      'dump.cs': dumpCs,
      'classes.csv': classesCsv,
      'metadata.json': summaryJson,
      if (includeLiterals)
        'string_literals.json': metadata.buildStringLiteralsJson(),
    };
    final written = <String>[];
    for (final entry in files.entries) {
      final path = '$outputDir/${entry.key}';
      onProgress?.call('写入 ${entry.key}…');
      final bytes = Uint8List.fromList(utf8.encode(entry.value));
      await fs.writeBytes(path, bytes);
      written.add('$path (${_humanBytes(bytes.length)})');
    }
    final addressLines = <String>[];
    if (runtime == null) {
      addressLines.add(
        resolveAddresses
            ? '未能自动定位 Il2CppCodeRegistration，dump.cs 的方法 RVA 标记为 -1；'
                  '可先用 find_il2cpp_api 看失败原因。'
            : '已跳过地址解析（resolveAddresses=false），方法 RVA 标记为 -1。',
      );
    } else {
      final base = il2cppModule?.base;
      addressLines
        ..add(
          '已从 Il2CppCodeRegistration@0x'
          '${runtime.codeRegistrationVa.toRadixString(16)} 解析方法地址：'
          '${methodRvas.length} 个方法，'
          '${runtime.modules.length} 个 codeGenModules。',
        )
        ..add(
          base == null
              ? '运行时地址 = 模块加载基址 + RVA。'
              : '模块加载基址 0x${base.toRadixString(16)}；'
                    '运行时地址 = 0x${base.toRadixString(16)} + RVA。',
        );
    }
    return [
      'IL2CPP 导出完成（metadata version ${metadata.version}）',
      ...written.map((line) => '- $line'),
      '',
      ...addressLines,
      '取回文件: pull_file_to_host 或直接在文件管理器打开上述路径。',
    ].join('\n');
  }

  String _il2cppModuleQuery(AiToolCall call) {
    final query = call.getString('module').trim();
    return query.isEmpty ? 'libil2cpp.so' : query;
  }

  Future<Il2CppRuntime?> _il2cppRuntime(
    AiToolCall call,
    Il2CppMetadata metadata, {
    AiToolProgressCallback? onProgress,
  }) async {
    final module = await inspector.findModule(_il2cppModuleQuery(call));
    if (module == null) return null;
    final elf = module.elf;
    if (elf == null || module.deleted) return null;
    final key =
        '${module.path}|${module.base}|${metadata.version}|'
        '${metadata.methodDefs.length}|${metadata.imageDefs.length}';
    if (_runtimeCache.containsKey(key)) {
      return _runtimeCache[key];
    }
    final file = await _localModuleFile(module);
    if (file == null) {
      _runtimeCache[key] = null;
      return null;
    }
    onProgress?.call('在 ${module.name} 中扫描 Il2CppCodeRegistration…');
    final runtime = await Il2CppRuntime.locate(
      elf: elf,
      metadata: metadata,
      file: file,
      onProgress: onProgress == null ? null : (message) => onProgress(message),
    );
    _runtimeCache[key] = runtime;
    return runtime;
  }

  Future<File?> _localModuleFile(ModuleInfo module) async {
    if (module.deleted) return null;
    try {
      final file = File(module.path);
      if (await file.exists()) {
        final handle = await file.open(mode: FileMode.read);
        final probe = await handle.read(4);
        await handle.close();
        if (probe.length == 4) return file;
      }
    } on FileSystemException {
      // 其它应用目录需要 root：退回 cp 到缓存。
    }
    final local = await fs.copyToCache(
      module.path,
      fileName: 'il2cpp_scan_${module.name}',
    );
    return local == null ? null : File(local);
  }

  Future<Map<Il2CppMethodDefinition, int>> _collectMethodRvas(
    Il2CppRuntime runtime,
    Il2CppMetadata metadata,
  ) async {
    final result = Map<Il2CppMethodDefinition, int>.identity();
    for (final image in metadata.imageDefs) {
      final imageName = metadata.stringAt(image.nameIndex);
      final module = runtime.moduleForImage(imageName);
      if (module == null || module.methodPointerCount <= 0) continue;
      await runtime.preloadTable(module);
      final end = (image.typeStart + image.typeCount).clamp(
        0,
        metadata.typeDefs.length,
      );
      for (var index = image.typeStart.clamp(0, end); index < end; index++) {
        for (final method in metadata.methodsOf(metadata.typeDefs[index])) {
          final rva = runtime.rvaAtIndex(module, method);
          if (rva != null) result[method] = rva;
        }
      }
    }
    return result;
  }

  Future<String> _findIl2CppApi(
    AiToolCall call, {
    AiToolProgressCallback? onProgress,
  }) async {
    final metadata = await _metadata(call);
    final module = await _moduleOrThrow(_il2cppModuleQuery(call));
    _elfOrThrow(module);
    final runtime = await _il2cppRuntime(
      call,
      metadata,
      onProgress: onProgress,
    );
    if (runtime == null) {
      return [
        '未能在 ${module.name} 中自动定位 Il2CppCodeRegistration。',
        '已尝试: 在可执行段找 mscorlib.dll 字符串 → 数据段逐层回溯指针 → '
            '校验 codeGenModules 结构。',
        '',
        '常见原因:',
        '- metadata 与 so 不是同一次构建（image 数量对不上）；',
        '- so 文件不可读（(deleted) 模块或被拆分到 split APK）；',
        '- Unity 版本过新/过旧，CodeRegistration 布局与已知结构差异过大。',
        '',
        '可以继续用 list_exports / get_elf_sections 手动分析，'
            '或在 IDA/Ghidra 里按 Il2CppDumper 的方式定位。',
      ].join('\n');
    }
    final base = module.base;
    final buffer = StringBuffer()
      ..writeln('在 ${module.name} 中定位到 IL2CPP 运行时结构：')
      ..writeln(
        '  Il2CppCodeRegistration: RVA 0x'
        '${runtime.codeRegistrationVa.toRadixString(16)}  '
        '(address 0x${(base + runtime.codeRegistrationVa).toRadixString(16)})',
      )
      ..writeln(
        '  模块基址: 0x${base.toRadixString(16)}  '
        '指针宽度: ${runtime.pointerSize * 8}-bit  '
        'codeGenModules: ${runtime.modules.length} 个',
      )
      ..writeln('  metadata image 数: ${metadata.imageDefs.length}');
    final missing = <String>[];
    for (final image in metadata.imageDefs) {
      final imageName = metadata.stringAt(image.nameIndex);
      if (runtime.moduleForImage(imageName) == null) missing.add(imageName);
    }
    final orderedModules = [...runtime.modules]
      ..sort((a, b) => b.methodPointerCount.compareTo(a.methodPointerCount));
    buffer.writeln();
    buffer.writeln('方法最多的 codeGenModules：');
    for (final codeGenModule in orderedModules.take(20)) {
      buffer.writeln(
        '  ${codeGenModule.name}  methods=${codeGenModule.methodPointerCount}  '
        'pointers RVA=0x${codeGenModule.methodPointersVa.toRadixString(16)}',
      );
    }
    if (missing.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln(
          '注意: metadata 里有 ${missing.length} 个 image 在 so 中没有对应模块'
          '（${missing.take(5).join(', ')}…），'
          '这些程序集的方法地址无法解析。',
        );
    }
    buffer
      ..writeln()
      ..writeln(
        '下一步: get_il2cpp_method_address className=<类名> 查具体方法地址；'
        'dump_il2cpp 会在 dump.cs 里写入 RVA。',
      );
    return buffer.toString().trim();
  }

  Future<String> _getIl2CppMethodAddress(
    AiToolCall call, {
    AiToolProgressCallback? onProgress,
  }) async {
    final metadata = await _metadata(call);
    final className = _requiredString(call, 'className').trim();
    final methodFilter = call.getString('methodName').trim().toLowerCase();
    final limit = _int(call, 'limit', 30, min: 1, max: 200);
    final module = await _moduleOrThrow(_il2cppModuleQuery(call));
    final runtime = await _il2cppRuntime(
      call,
      metadata,
      onProgress: onProgress,
    );
    if (runtime == null) {
      throw AnalysisException(
        '未能定位 Il2CppCodeRegistration，无法解析方法地址；'
        '先运行 find_il2cpp_api 查看原因。',
      );
    }
    final base = module.base;
    final lines = <String>[];
    var matchedClasses = 0;
    var skipped = 0;
    for (
      var typeIndex = 0;
      typeIndex < metadata.typeDefs.length && lines.length < limit;
      typeIndex++
    ) {
      final type = metadata.typeDefs[typeIndex];
      final typeName = metadata.fullTypeName(type);
      if (typeName != className &&
          !typeName.endsWith('.$className') &&
          !typeName.contains(className)) {
        continue;
      }
      final imageName = metadata.imageNameForTypeIndex(typeIndex);
      final codeGenModule = imageName == null
          ? null
          : runtime.moduleForImage(imageName);
      final methods = metadata
          .methodsOf(type)
          .where(
            (method) =>
                methodFilter.isEmpty ||
                metadata
                    .methodName(method)
                    .toLowerCase()
                    .contains(methodFilter),
          )
          .toList(growable: false);
      if (methods.isEmpty) continue;
      matchedClasses++;
      lines.add('$typeName  (image=${imageName ?? '?'})');
      for (final method in methods) {
        if (lines.length >= limit) break;
        final name = metadata.methodName(method);
        final token = '0x${method.token.toRadixString(16).padLeft(8, '0')}';
        if (codeGenModule == null) {
          lines.add(
            '  $name  token=$token  RVA=?  (image 不在 codeGenModules 中)',
          );
          continue;
        }
        final rva = await runtime.methodRva(codeGenModule, method);
        if (rva == null) {
          skipped++;
          lines.add(
            '  $name  token=$token  RVA=?  '
            '(token index 超出 ${codeGenModule.methodPointerCount} 个方法)',
          );
          continue;
        }
        lines.add(
          '  $name  token=$token  RVA=0x${rva.toRadixString(16)}  '
          'address=0x${(base + rva).toRadixString(16)}  '
          'module=${codeGenModule.name}',
        );
      }
    }
    if (lines.isEmpty) return '没有匹配的方法。';
    final buffer = StringBuffer()
      ..writeln(
        '方法地址（模块 ${module.name} base=0x${base.toRadixString(16)}，'
        '来自 Il2CppCodeRegistration）：',
      )
      ..writeAll(lines.map((line) => line), '\n')
      ..writeln(
        '（匹配类 $matchedClasses 个；RVA 未解析 $skipped 个。'
        '断点用 address 一列。）',
      );
    return buffer.toString().trim();
  }

  Future<String> _listIl2CppClasses(AiToolCall call) async {
    final metadata = await _metadata(call);
    final filter = call.getString('filter').toLowerCase();
    final offset = _int(call, 'offset', 0, min: 0, max: 1 << 30);
    final limit = _int(call, 'limit', 50, min: 1, max: 500);
    final matches = <Il2CppTypeDefinition>[];
    for (final type in metadata.typeDefs) {
      final name = metadata.fullTypeName(type);
      if (filter.isNotEmpty && !name.toLowerCase().contains(filter)) continue;
      matches.add(type);
    }
    if (matches.isEmpty) return '没有匹配的类。';
    final page = matches.skip(offset).take(limit);
    final buffer = StringBuffer()
      ..writeln('匹配 ${matches.length} 个类（offset=$offset, limit=$limit）');
    for (final type in page) {
      buffer.writeln(
        '${metadata.fullTypeName(type)}  '
        'methods=${type.methodCount} fields=${type.fieldCount} '
        'token=0x${type.token.toRadixString(16)}'
        '${type.isEnum
            ? ' [enum]'
            : type.isValueType
            ? ' [struct]'
            : type.isInterface
            ? ' [interface]'
            : ''}',
      );
    }
    return buffer.toString().trim();
  }

  Future<String> _listIl2CppMethods(AiToolCall call) async {
    final metadata = await _metadata(call);
    final className = call.getString('className').trim();
    final filter = call.getString('filter').toLowerCase();
    final limit = _int(call, 'limit', 100, min: 1, max: 1000);
    final buffer = StringBuffer();
    var emitted = 0;
    var matchedClasses = 0;
    for (final type in metadata.typeDefs) {
      final name = metadata.fullTypeName(type);
      if (className.isNotEmpty &&
          name != className &&
          !name.endsWith('.$className') &&
          !name.contains(className)) {
        continue;
      }
      final methods = metadata
          .methodsOf(type)
          .where(
            (method) =>
                filter.isEmpty ||
                metadata.methodName(method).toLowerCase().contains(filter),
          )
          .toList(growable: false);
      if (methods.isEmpty) continue;
      matchedClasses++;
      buffer.writeln('$name（${methods.length} 个方法）');
      for (final method in methods) {
        if (emitted >= limit) break;
        buffer.writeln(
          '  ${metadata.methodName(method)}  params=${method.parameterCount} '
          'slot=${method.slot} token=0x${method.token.toRadixString(16)}',
        );
        emitted++;
      }
      if (emitted >= limit) break;
    }
    if (emitted == 0) return '没有匹配的方法。';
    buffer.writeln('（匹配类 $matchedClasses 个，输出 $emitted 条）');
    return buffer.toString().trim();
  }

  Future<String> _scanStringLiterals(AiToolCall call) async {
    final metadata = await _metadata(call);
    final filter = call.getString('filter');
    final limit = _int(call, 'limit', 100, min: 1, max: 2000);
    final results = metadata.searchStringLiterals(filter, limit: limit);
    if (results.isEmpty) return '没有匹配的字符串字面量。';
    final buffer = StringBuffer()..writeln('字符串字面量 ${results.length} 条：');
    for (final result in results) {
      buffer.writeln('${hex(result.dataOffset)}  ${jsonEncode(result.value)}');
    }
    return buffer.toString().trim();
  }

  Future<Il2CppMetadata> _metadata(AiToolCall call) async {
    final path = await _resolveMetadataPath(call.getString('path'));
    final cached = _metadataCache[path];
    if (cached != null) return cached;
    final local = await _ensureLocalFile(path);
    final file = File(local);
    final length = await file.length();
    if (length > 512 * 1024 * 1024) {
      throw AnalysisException('metadata 文件过大（${_humanBytes(length)}）');
    }
    final bytes = await file.readAsBytes();
    final metadata = Il2CppMetadata.parse(bytes);
    _metadataCache[path] = metadata;
    return metadata;
  }

  Future<String> _resolveMetadataPath(String explicit) async {
    if (explicit.trim().isNotEmpty) {
      final path = explicit.trim();
      if (await fs.exists(path)) return path;
      throw AnalysisException('metadata 路径不存在: $path');
    }
    final candidates = await inspector.metadataCandidates(
      packageName: packageName,
    );
    if (candidates.isNotEmpty) return candidates.first;
    // 最后尝试从 APK 里解出来。
    if (packageName != null && packageName!.isNotEmpty) {
      final apk = await fs.packageApkPath(packageName!);
      if (apk != null) {
        final extracted = await inspector.extractMetadataFromApk(apk);
        if (extracted != null) return extracted;
      }
    }
    throw AnalysisException(
      '未找到 global-metadata.dat。已尝试常见路径（package=${packageName ?? '未知'}），'
      '请直接传 path，例如 /data/data/<pkg>/files/il2cpp/Metadata/global-metadata.dat',
    );
  }

  Future<String> _ensureLocalFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        final length = await file.length();
        if (length > 0) return path;
      }
    } catch (_) {}
    final local = await fs.copyToCache(path);
    if (local == null) {
      throw AnalysisException('无法读取 metadata 文件: $path（root 复制失败）');
    }
    return local;
  }

  // ───────────────────────── 内存搜索 ─────────────────────────

  Future<String> _hexDump(AiToolCall call) async {
    final address = _address(call, 'address', required: true)!;
    final length = _int(call, 'length', 256, min: 16, max: 4096);
    final page = _int(call, 'page', 0, min: 0, max: 1024);
    final pageAddress = address + page * length;
    final bytes = await memory.readExact(pageAddress, length);
    if (bytes == null || bytes.isEmpty) {
      throw AnalysisException('无法读取 ${hex(pageAddress)}（未映射或不可读）');
    }
    final maps = await inspector.readMaps();
    ProcMapEntry? region;
    for (final entry in maps) {
      if (pageAddress >= entry.start && pageAddress < entry.end) {
        region = entry;
        break;
      }
    }
    final buffer = StringBuffer()
      ..writeln(
        '${hex(pageAddress)}  page=$page  ${region?.perms ?? '?'}  '
        '${region?.path ?? ''}',
      )
      ..writeln(
        formatHexDump(bytes, baseAddress: pageAddress, maxLines: length ~/ 16),
      );
    if (bytes.length == length) {
      buffer.writeln(
        '下一页: hex_dump(address="${hex(pageAddress)}", page=${page + 1})',
      );
    }
    return buffer.toString().trim();
  }

  Future<String> _regionPerms(AiToolCall call) async {
    final address = _address(call, 'address', required: true)!;
    final maps = await inspector.readMaps();
    for (final entry in maps) {
      if (address >= entry.start && address < entry.end) {
        return [
          '地址 ${hex(address)} 位于 ${hex(entry.start)}-${hex(entry.end)}',
          '权限: ${entry.perms}（read=${entry.isReadable}, write=${entry.isWritable}, exec=${entry.isExecutable}）',
          'offset: ${hex(entry.offset)}  inode: ${entry.inode}',
          'path: ${entry.path ?? '(anonymous)'}',
          '相对偏移: ${hex(address - entry.start)}',
        ].join('\n');
      }
    }
    throw AnalysisException('${hex(address)} 不在任何映射内（可能已释放）');
  }

  Future<String> _searchPattern(
    AiToolCall call, {
    AiToolProgressCallback? onProgress,
  }) async {
    final pattern = _requiredString(call, 'pattern');
    final mode = call.getString('mode', 'text');
    final caseInsensitive = _bool(call, 'caseInsensitive', false);
    final maxResults = _int(call, 'maxResults', 100, min: 1, max: 1000);
    final maxScanBytes = _int(
      call,
      'maxScanBytes',
      64 * 1024 * 1024,
      min: 4096,
      max: 512 * 1024 * 1024,
    );
    final searcher = switch (mode) {
      'hex' => ByteSearcher.hex(pattern),
      'regex' => ByteSearcher.regex(RegExp(pattern)),
      _ => ByteSearcher.text(pattern, caseInsensitive: caseInsensitive),
    };
    final ranges = await _scopeRanges(call);
    final hits = <ScanHit>[];
    final seenAddresses = <int>{};
    var scanned = 0;
    await _scanRanges(
      ranges: ranges,
      searcher: searcher,
      maxScanBytes: maxScanBytes,
      onProgress: onProgress,
      onChunk: (region, chunkStart, chunk) {
        for (final index in searcher.allMatches(chunk)) {
          final address = chunkStart + index;
          if (!seenAddresses.add(address)) continue;
          if (mode == 'hex' && !_addressVisible(address, ranges)) continue;
          hits.add(
            ScanHit(
              address: address,
              regionStart: region.start,
              regionPerms: region.perms,
              snippet: mode == 'text' || mode == 'regex'
                  ? _asciiSnippet(chunk, index)
                  : null,
            ),
          );
          if (hits.length >= maxResults) return false;
        }
        return true;
      },
      onScanned: (bytes) {
        scanned = bytes;
      },
    );
    if (hits.isEmpty) {
      return '没有命中（扫描 ${_humanBytes(scanned)}，模式 ${searcher.label}）。';
    }
    final buffer = StringBuffer()
      ..writeln(
        '命中 ${hits.length} 处（扫描 ${_humanBytes(scanned)}，模式 ${searcher.label}'
        '${hits.length >= maxResults ? '，已达上限' : ''}）：',
      );
    for (final hit in hits) {
      buffer.writeln(
        '${hex(hit.address)}  ${hit.regionPerms}  区域 ${hex(hit.regionStart)}'
        '${hit.snippet == null ? '' : '  ${jsonEncode(hit.snippet)}'}',
      );
    }
    return buffer.toString().trim();
  }

  Future<String> _searchPointer(
    AiToolCall call, {
    AiToolProgressCallback? onProgress,
  }) async {
    final target = _address(call, 'address', required: true)!;
    final pointerSize = _int(call, 'pointerSize', 8, min: 4, max: 8);
    if (pointerSize != 4 && pointerSize != 8) {
      throw const AnalysisException('pointerSize 只能是 4 或 8');
    }
    final maxResults = _int(call, 'maxResults', 100, min: 1, max: 1000);
    final maxScanBytes = _int(
      call,
      'maxScanBytes',
      64 * 1024 * 1024,
      min: 4096,
      max: 512 * 1024 * 1024,
    );
    final pattern = StringBuffer();
    for (var index = 0; index < pointerSize; index++) {
      final byte = (target >> (index * 8)) & 0xff;
      pattern.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    final searcher = ByteSearcher.hex(pattern.toString());
    final ranges = await _scopeRanges(call);
    final hits = <ScanHit>[];
    final seenAddresses = <int>{};
    var scanned = 0;
    await _scanRanges(
      ranges: ranges,
      searcher: searcher,
      maxScanBytes: maxScanBytes,
      onProgress: onProgress,
      onChunk: (region, chunkStart, chunk) {
        for (final index in searcher.allMatches(chunk)) {
          final address = chunkStart + index;
          if (address % pointerSize != 0) continue;
          if (!seenAddresses.add(address)) continue;
          hits.add(
            ScanHit(
              address: address,
              regionStart: region.start,
              regionPerms: region.perms,
            ),
          );
          if (hits.length >= maxResults) return false;
        }
        return true;
      },
      onScanned: (bytes) {
        scanned = bytes;
      },
    );
    if (hits.isEmpty) {
      return '没有找到指向 ${hex(target)} 的指针（扫描 ${_humanBytes(scanned)}）。';
    }
    final buffer = StringBuffer()
      ..writeln(
        '找到 ${hits.length} 个指向 ${hex(target)} 的指针'
        '（扫描 ${_humanBytes(scanned)}${hits.length >= maxResults ? '，已达上限' : ''}）：',
      );
    for (final hit in hits) {
      buffer.writeln(
        '${hex(hit.address)}  ${hit.regionPerms}  区域 ${hex(hit.regionStart)}',
      );
    }
    return buffer.toString().trim();
  }

  Future<String> _scanUnicode(
    AiToolCall call, {
    AiToolProgressCallback? onProgress,
  }) async {
    final minLength = _int(call, 'minLength', 6, min: 2, max: 256);
    final maxResults = _int(call, 'maxResults', 100, min: 1, max: 1000);
    final maxScanBytes = _int(
      call,
      'maxScanBytes',
      64 * 1024 * 1024,
      min: 4096,
      max: 512 * 1024 * 1024,
    );
    final maps = await inspector.readMaps();
    final results = <UnicodeStringHit>[];
    var scanned = 0;
    var chunkIndex = 0;
    for (final entry in maps) {
      if (scanned >= maxScanBytes || results.length >= maxResults) break;
      if (!entry.isReadable || _skipRegion(entry)) continue;
      var cursor = entry.start;
      while (cursor < entry.end && scanned < maxScanBytes) {
        final take = (entry.end - cursor).clamp(0, 256 * 1024);
        if (take <= 0) break;
        final bytes = await memory.readExact(cursor, take);
        if (bytes == null) {
          cursor += take;
          continue;
        }
        scanned += bytes.length;
        for (final found in extractUtf16leStrings(
          bytes,
          minLength: minLength,
        )) {
          results.add(
            UnicodeStringHit(
              address: cursor + found.offset,
              value: found.value,
              regionStart: entry.start,
            ),
          );
          if (results.length >= maxResults) break;
        }
        chunkIndex++;
        if (chunkIndex % 32 == 0) {
          onProgress?.call(
            '扫描 ${_humanBytes(scanned)}，已找到 ${results.length} 条',
          );
        }
        cursor += bytes.length;
        if (bytes.length < take) break;
      }
    }
    if (results.isEmpty) {
      return '没有找到 UTF-16LE 字符串（扫描 ${_humanBytes(scanned)}）。';
    }
    final buffer = StringBuffer()
      ..writeln(
        '找到 ${results.length} 条 UTF-16LE 字符串（扫描 ${_humanBytes(scanned)}'
        '${results.length >= maxResults ? '，已达上限' : ''}）：',
      );
    for (final hit in results) {
      buffer.writeln('${hex(hit.address)}  ${jsonEncode(hit.value)}');
    }
    return buffer.toString().trim();
  }

  bool _skipRegion(ProcMapEntry entry) {
    final path = entry.path ?? '';
    return path.startsWith('[vvar]') || path.startsWith('[vsyscall]');
  }

  Future<List<AddressRange>> _scopeRanges(AiToolCall call) async {
    final scope = call.getString('scope', 'all');
    if (scope == 'module') {
      final module = await _moduleOrThrow(_requiredString(call, 'module'));
      return [
        for (final mapping in module.mappings)
          if (mapping.isReadable) AddressRange(mapping.start, mapping.end),
      ];
    }
    if (scope == 'range') {
      final start = _address(call, 'start', required: true)!;
      final end = _address(call, 'end', required: true)!;
      if (end <= start) {
        throw const AnalysisException('end 必须大于 start');
      }
      return [AddressRange(start, end)];
    }
    final maps = await inspector.readMaps();
    return [
      for (final entry in maps)
        if (entry.isReadable && !_skipRegion(entry))
          AddressRange(entry.start, entry.end),
    ];
  }

  Future<void> _scanRanges({
    required List<AddressRange> ranges,
    required ByteSearcher searcher,
    required int maxScanBytes,
    required bool Function(ProcMapEntry region, int chunkStart, Uint8List chunk)
    onChunk,
    required void Function(int scanned) onScanned,
    void Function(String message)? onProgress,
  }) async {
    final maps = await inspector.readMaps();
    final overlap = searcher.overlap <= 1 ? 1 : searcher.overlap;
    final chunkSize = 256 * 1024;
    var scanned = 0;
    var progressTick = 0;
    for (final range in ranges) {
      if (scanned >= maxScanBytes) break;
      // 找到与 range 相交的映射，保证只读已映射区域。
      for (final entry in maps) {
        if (entry.end <= range.start) continue;
        if (entry.start >= range.end) break;
        if (!entry.isReadable || _skipRegion(entry)) continue;
        final from = entry.start < range.start ? range.start : entry.start;
        final to = entry.end > range.end ? range.end : entry.end;
        var cursor = from;
        while (cursor < to && scanned < maxScanBytes) {
          final take = (to - cursor).clamp(0, chunkSize);
          if (take <= 0) break;
          final bytes = await memory.readExact(cursor, take);
          if (bytes == null) {
            cursor += take;
            continue;
          }
          scanned += bytes.length;
          final keepGoing = onChunk(entry, cursor, bytes);
          onScanned(scanned);
          if (!keepGoing) return;
          progressTick++;
          if (progressTick % 16 == 0) {
            onProgress?.call('已扫描 ${_humanBytes(scanned)}…');
          }
          if (bytes.length <= overlap) {
            cursor += bytes.length;
            continue;
          }
          cursor += bytes.length - overlap;
          if (bytes.length < take) break;
        }
      }
    }
    onScanned(scanned);
  }

  bool _addressVisible(int address, List<AddressRange> ranges) =>
      ranges.any((range) => address >= range.start && address < range.end);

  String _asciiSnippet(Uint8List chunk, int index) {
    final start = index;
    final end = (index + 48).clamp(0, chunk.length);
    final buffer = StringBuffer();
    for (var cursor = start; cursor < end; cursor++) {
      final byte = chunk[cursor];
      if (byte == 0) break;
      buffer.write(
        byte >= 0x20 && byte < 0x7f ? String.fromCharCode(byte) : '.',
      );
    }
    return buffer.toString();
  }

  // ───────────────────────── 快照 ─────────────────────────

  Future<String> _snapshotRegion(AiToolCall call) async {
    final address = _address(call, 'address', required: true)!;
    final length = _int(call, 'length', 4096, min: 16, max: 16 * 1024 * 1024);
    final label = call.getString('label');
    if (_snapshotBytes + length > _maxSnapshotBytes) {
      throw const AnalysisException('快照总量超过 64 MB，请先重启会话或缩短范围');
    }
    final bytes = await memory.readExact(address, length);
    if (bytes == null) {
      throw AnalysisException('无法读取 ${hex(address)} + $length 字节');
    }
    final id = 'snap_${DateTime.now().millisecondsSinceEpoch}';
    _snapshots[id] = _MemorySnapshot(
      id: id,
      address: address,
      bytes: bytes,
      label: label,
    );
    _snapshotBytes += bytes.length;
    return '快照已保存: $id（${hex(address)}, ${_humanBytes(bytes.length)}'
        '${label.isEmpty ? '' : ', label=$label'}）\n用 diff_snapshot(snapshotId="$id") 对比变化。';
  }

  Future<String> _diffSnapshot(AiToolCall call) async {
    final id = _requiredString(call, 'snapshotId');
    final snapshot = _snapshots[id];
    if (snapshot == null) {
      throw AnalysisException('快照不存在: $id（当前: ${_snapshots.keys.join(', ')}）');
    }
    final maxResults = _int(call, 'maxResults', 64, min: 1, max: 500);
    final current = await memory.readExact(
      snapshot.address,
      snapshot.bytes.length,
    );
    if (current == null) {
      throw const AnalysisException('当前内存不可读，无法对比');
    }
    final changes =
        <({int start, int end, Uint8List before, Uint8List after})>[];
    var index = 0;
    while (index < snapshot.bytes.length && changes.length < maxResults) {
      if (snapshot.bytes[index] == current[index]) {
        index++;
        continue;
      }
      final start = index;
      while (index < snapshot.bytes.length &&
          snapshot.bytes[index] != current[index]) {
        index++;
      }
      changes.add((
        start: start,
        end: index,
        before: Uint8List.sublistView(snapshot.bytes, start, index),
        after: Uint8List.sublistView(current, start, index),
      ));
    }
    if (changes.isEmpty) {
      return '快照 $id 与当前内存完全一致（${_humanBytes(snapshot.bytes.length)}）。';
    }
    final buffer = StringBuffer()
      ..writeln(
        '快照 $id 变化 ${changes.length} 段'
        '${changes.length >= maxResults ? '（已达上限）' : ''}：',
      );
    for (final change in changes) {
      buffer.writeln(
        '${hex(snapshot.address + change.start)} '
        'len=${change.end - change.start} '
        '${_hexPreview(change.before)} → ${_hexPreview(change.after)}',
      );
    }
    return buffer.toString().trim();
  }

  String _hexPreview(Uint8List bytes, {int limit = 24}) {
    final end = bytes.length < limit ? bytes.length : limit;
    final buffer = StringBuffer();
    for (var index = 0; index < end; index++) {
      buffer.write(bytes[index].toRadixString(16).padLeft(2, '0'));
      if (index != end - 1) buffer.write(' ');
    }
    if (bytes.length > limit) buffer.write(' …');
    return buffer.toString();
  }

  // ───────────────────────── 断点 ─────────────────────────

  Future<String> _breakpointHitContext(AiToolCall call) async {
    final hitId = call.getString('hitId').trim();
    final breakpointId = call.getString('breakpointId').trim();
    final before = _int(call, 'disassemblyBefore', 4, min: 0, max: 16);
    final after = _int(call, 'disassemblyAfter', 6, min: 0, max: 16);
    final hits = await repository.getMemoryBreakpointHits(
      pid: pid,
      offset: 0,
      limit: 200,
    );
    if (hits.isEmpty) return '当前没有断点命中记录。';
    MemoryBreakpointHit? hit;
    String? wantedId;
    int? wantedTs;
    if (hitId.isNotEmpty) {
      final separator = hitId.lastIndexOf(':');
      if (separator > 0) {
        wantedId = hitId.substring(0, separator);
        wantedTs = int.tryParse(hitId.substring(separator + 1));
      } else {
        wantedId = hitId;
      }
    } else if (breakpointId.isNotEmpty) {
      wantedId = breakpointId;
    }
    for (final candidate in hits) {
      if (wantedId != null && candidate.breakpointId != wantedId) continue;
      if (wantedTs != null && candidate.timestampMillis != wantedTs) continue;
      hit = candidate;
      break;
    }
    if (hit == null) {
      throw AnalysisException(
        '没有匹配的命中记录。可用 hitId 例如: '
        '${hits.first.breakpointId}:${hits.first.timestampMillis}',
      );
    }
    final disassembly = <MemoryInstructionPreview>[];
    try {
      final addresses = <int>[];
      for (var index = before; index >= 1; index--) {
        addresses.add(hit.pc - index * 4);
      }
      addresses.add(hit.pc);
      for (var index = 1; index <= after; index++) {
        addresses.add(hit.pc + index * 4);
      }
      disassembly.addAll(
        await repository.disassembleMemory(pid: pid, addresses: addresses),
      );
    } catch (_) {
      // 反汇编失败不影响其他上下文。
    }
    final threads = await inspector.readThreads();
    ThreadInfo? thread;
    for (final candidate in threads) {
      if (candidate.tid == hit.threadId) {
        thread = candidate;
        break;
      }
    }
    final buffer = StringBuffer()
      ..writeln('命中上下文')
      ..writeln('breakpoint: ${hit.breakpointId}')
      ..writeln(
        'time: ${DateTime.fromMillisecondsSinceEpoch(hit.timestampMillis).toIso8601String()}',
      )
      ..writeln(
        'address: ${hex(hit.address)}  access: ${hit.accessType.name}  '
        'thread: ${hit.threadId}${thread == null ? '' : ' (${thread.name}, state=${thread.state})'}',
      )
      ..writeln(
        'pc: ${hex(hit.pc)}  module: ${hit.moduleName.isEmpty ? '(unknown)' : hit.moduleName}'
        '${hit.moduleBase == 0 ? '' : ' base=${hex(hit.moduleBase)}'}'
        '${hit.moduleOffset == 0 ? '' : ' rva=${hex(hit.moduleOffset)}'}',
      )
      ..writeln(
        'instruction: ${hit.instructionText.isEmpty ? '(未记录)' : hit.instructionText}',
      )
      ..writeln('old: ${_hexPreview(hit.oldValue)}')
      ..writeln('new: ${_hexPreview(hit.newValue)}');
    if (disassembly.isNotEmpty) {
      buffer.writeln('disassembly:');
      for (final instruction in disassembly) {
        buffer.writeln(
          '  ${hex(instruction.address)}  ${instruction.instructionText}',
        );
      }
    }
    buffer
      ..writeln()
      ..writeln(
        'registers/backtrace: 当前 native 引擎只记录 PC 与线程号，'
        '寄存器快照与栈回溯需要额外 ptrace 扩展（未启用）。',
      )
      ..writeln(
        '下一步: 可用 hex_dump 读栈附近、search_pointer_to 找引用，'
        '或 add_memory_breakpoint 缩小触发范围。',
      );
    return buffer.toString().trim();
  }

  // ───────────────────────── 代码工作区 ─────────────────────────

  Future<String> _codeList(AiToolCall call) async {
    final subdir = call.getString('subdir');
    final entries = await workspace.list(
      subdir: subdir.trim().isEmpty ? null : subdir,
    );
    if (entries.isEmpty) {
      return '工作区为空。用 code_workspace_write 创建文件，例如 src/Main.cs';
    }
    final buffer = StringBuffer()..writeln('工作区文件（${entries.length} 个）：');
    for (final entry in entries) {
      buffer.writeln(
        '${entry.path}  ${entry.language}  ${_humanBytes(entry.size)}  '
        '${entry.modified.toIso8601String()}',
      );
    }
    return buffer.toString().trim();
  }

  Future<String> _codeRead(AiToolCall call) async {
    final path = _requiredString(call, 'path');
    final file = await workspace.read(path);
    if (file == null) {
      throw AnalysisException('文件不存在: $path（用 code_workspace_list 查看）');
    }
    final lines = const LineSplitter().convert(file.content);
    final offset = _int(call, 'lineOffset', 1, min: 1, max: 1 << 30);
    final limit = _int(call, 'lineLimit', 400, min: 1, max: 4000);
    final start = offset - 1;
    final buffer = StringBuffer()
      ..writeln('${file.path}  (${file.language}, ${_humanBytes(file.size)})')
      ..writeln('路径: ${file.absolutePath}');
    if (start >= lines.length) {
      buffer.writeln('（文件只有 ${lines.length} 行）');
      return buffer.toString().trim();
    }
    for (
      var index = start;
      index < lines.length && index < start + limit;
      index++
    ) {
      buffer.writeln('${(index + 1).toString().padLeft(5)}  ${lines[index]}');
    }
    if (start + limit < lines.length) {
      buffer.writeln(
        '…（还有 ${lines.length - start - limit} 行，lineOffset=${start + limit + 1}）',
      );
    }
    return buffer.toString().trim();
  }

  Future<String> _codeWrite(AiToolCall call) async {
    final path = _requiredString(call, 'path');
    final content = call.getString('content');
    final createOnly = _bool(call, 'createOnly', false);
    final file = await workspace.write(path, content, createOnly: createOnly);
    final lines = const LineSplitter().convert(content).length;
    return [
      '已写入 ${file.path}（${file.language}）',
      '大小: ${_humanBytes(file.size)}  行数: $lines',
      '路径: ${file.absolutePath}',
      '提示: 用 code_workspace_read 复查，或 code_workspace_patch 局部修改。',
    ].join('\n');
  }

  Future<String> _codePatch(AiToolCall call) async {
    final path = _requiredString(call, 'path');
    final oldText = call.getString('oldText');
    final newText = call.getString('newText');
    final replaceAll = _bool(call, 'replaceAll', false);
    final occurrence = call.arguments.containsKey('occurrence')
        ? _int(call, 'occurrence', 1, min: 1, max: 1 << 20)
        : null;
    final outcome = await workspace.patch(
      relative: path,
      oldText: oldText,
      newText: newText,
      replaceAll: replaceAll,
      occurrence: occurrence,
    );
    return [
      '已修改 ${outcome.path}',
      '替换: ${outcome.replaced} 处  首个匹配行: ${outcome.occurrenceLine}',
      '大小: ${_humanBytes(outcome.bytesBefore)} → ${_humanBytes(outcome.bytesAfter)}',
      '路径: ${outcome.absolutePath}',
    ].join('\n');
  }

  Future<String> _codeDelete(AiToolCall call) async {
    final path = _requiredString(call, 'path');
    final deleted = await workspace.delete(path);
    if (!deleted) throw AnalysisException('文件不存在: $path');
    return '已删除 $path';
  }

  Future<String> _codeExport(AiToolCall call) async {
    final path = _requiredString(call, 'path');
    final destination = call.getString('destination');
    final finalPath = await workspace.export(
      path,
      destination: destination.trim().isEmpty ? null : destination,
    );
    return '已导出到 $finalPath';
  }

  // ───────────────────────── 参数解析 ─────────────────────────

  String _requiredString(AiToolCall call, String key) {
    final value = call.getString(key).trim();
    if (value.isEmpty) {
      throw AnalysisException('缺少必填参数: $key');
    }
    return value;
  }

  int _int(
    AiToolCall call,
    String key,
    int fallback, {
    required int min,
    required int max,
  }) {
    final raw = call.arguments[key];
    if (raw == null) return fallback;
    final value = raw is int ? raw : int.tryParse(raw.toString()) ?? fallback;
    return value.clamp(min, max);
  }

  bool _bool(AiToolCall call, String key, bool fallback) {
    final raw = call.arguments[key];
    if (raw == null) return fallback;
    if (raw is bool) return raw;
    final text = raw.toString().toLowerCase();
    if (text == 'true' || text == '1') return true;
    if (text == 'false' || text == '0') return false;
    return fallback;
  }

  int? _address(AiToolCall call, String key, {required bool required}) {
    final raw = call.arguments[key];
    if (raw == null) {
      if (required) throw AnalysisException('缺少必填参数: $key');
      return null;
    }
    final text = raw.toString().trim().replaceAll('_', '');
    if (text.isEmpty) {
      if (required) throw AnalysisException('缺少必填参数: $key');
      return null;
    }
    try {
      if (text.startsWith('0x') || text.startsWith('0X')) {
        return int.parse(text.substring(2), radix: 16);
      }
      final parsed = int.tryParse(text);
      if (parsed != null) return parsed;
      return int.parse(text, radix: 16);
    } catch (_) {
      throw AnalysisException('无法解析地址 $key=$text');
    }
  }

  Uint8List _decodeHex(String text) {
    final cleaned = text.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
    if (cleaned.length.isOdd) {
      throw const AnalysisException('hex 内容长度必须为偶数');
    }
    final bytes = Uint8List(cleaned.length ~/ 2);
    for (var index = 0; index < bytes.length; index++) {
      bytes[index] = int.parse(
        cleaned.substring(index * 2, index * 2 + 2),
        radix: 16,
      );
    }
    return bytes;
  }

  String _humanBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}

class _MemorySnapshot {
  const _MemorySnapshot({
    required this.id,
    required this.address,
    required this.bytes,
    required this.label,
  });

  final String id;
  final int address;
  final Uint8List bytes;
  final String label;
}

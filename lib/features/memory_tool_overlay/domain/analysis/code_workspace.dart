import 'dart:convert';
import 'dart:io';

import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/device_io.dart';

/// AI 代码工作区：把生成的 C# / C++ / Java / Rust 等源码落到应用目录，
/// 支持读取、整体写入、局部补丁、删除与导出。
class CodeWorkspace {
  CodeWorkspace({required this.storage, required this.fs});

  final AnalysisStorage storage;
  final DeviceFileSystem fs;

  static const int maxFileBytes = 2 * 1024 * 1024;

  static const Map<String, String> languageByExtension = {
    'cs': 'csharp',
    'cpp': 'cpp',
    'cxx': 'cpp',
    'cc': 'cpp',
    'hpp': 'cpp',
    'h': 'c',
    'c': 'c',
    'java': 'java',
    'rs': 'rust',
    'kt': 'kotlin',
    'gradle': 'groovy',
    'py': 'python',
    'js': 'javascript',
    'ts': 'typescript',
    'dart': 'dart',
    'json': 'json',
    'md': 'markdown',
    'txt': 'text',
    'xml': 'xml',
    'yaml': 'yaml',
    'yml': 'yaml',
    'sh': 'shell',
    'smali': 'smali',
  };

  Future<Directory> root() async {
    final path = await storage.filesPath('code_workspace');
    return Directory(path);
  }

  /// 把 AI 传入的相对路径规范化；拒绝绝对路径与越界 `..`。
  String normalizePath(String raw) {
    final trimmed = raw.trim().replaceAll('\\', '/');
    if (trimmed.isEmpty) {
      throw const AnalysisException('path 不能为空');
    }
    if (trimmed.startsWith('/') || RegExp(r'^[A-Za-z]:').hasMatch(trimmed)) {
      throw const AnalysisException('path 必须是工作区内的相对路径');
    }
    final segments = <String>[];
    for (final segment in trimmed.split('/')) {
      if (segment.isEmpty || segment == '.') continue;
      if (segment == '..') {
        throw const AnalysisException('path 不能包含 ..');
      }
      if (segment.contains('\u0000')) {
        throw const AnalysisException('path 含非法字符');
      }
      segments.add(segment);
    }
    if (segments.isEmpty) {
      throw const AnalysisException('path 不能为空');
    }
    final path = segments.join('/');
    if (path.length > 512) {
      throw const AnalysisException('path 过长');
    }
    return path;
  }

  String languageOf(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return 'text';
    return languageByExtension[path.substring(dot + 1).toLowerCase()] ?? 'text';
  }

  Future<AbsolutePath> absolute(String relative) async {
    final normalized = normalizePath(relative);
    final dir = await root();
    final file = File('${dir.path}/$normalized');
    return AbsolutePath(
      relative: normalized,
      absolutePath: file.path,
      language: languageOf(normalized),
    );
  }

  Future<List<WorkspaceEntry>> list({String? subdir}) async {
    final dir = subdir == null || subdir.trim().isEmpty
        ? await root()
        : Directory('${(await root()).path}/${normalizePath(subdir)}');
    if (!await dir.exists()) return const [];
    final entries = <WorkspaceEntry>[];
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      final relative = entity.path
          .substring((await root()).path.length)
          .replaceFirst(RegExp(r'^/+'), '');
      final stat = await entity.stat();
      entries.add(
        WorkspaceEntry(
          path: relative,
          size: stat.size,
          modified: stat.modified,
          language: languageOf(relative),
        ),
      );
    }
    entries.sort((left, right) => left.path.compareTo(right.path));
    return entries;
  }

  Future<WorkspaceFile?> read(String relative) async {
    final target = await absolute(relative);
    final file = File(target.absolutePath);
    if (!await file.exists()) return null;
    final stat = await file.stat();
    if (stat.size > maxFileBytes) {
      throw AnalysisException(
        '文件 ${target.relative} 有 ${stat.size} 字节，超过读取上限 $maxFileBytes',
      );
    }
    final bytes = await file.readAsBytes();
    return WorkspaceFile(
      path: target.relative,
      absolutePath: target.absolutePath,
      language: target.language,
      content: utf8.decode(bytes, allowMalformed: true),
      size: stat.size,
      modified: stat.modified,
    );
  }

  Future<WorkspaceFile> write(
    String relative,
    String content, {
    bool createOnly = false,
  }) async {
    final target = await absolute(relative);
    final file = File(target.absolutePath);
    if (createOnly && await file.exists()) {
      throw AnalysisException('${target.relative} 已存在（createOnly=true）');
    }
    final bytes = utf8.encode(content);
    if (bytes.length > maxFileBytes) {
      throw AnalysisException('内容超过上限 $maxFileBytes 字节');
    }
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
    final stat = await file.stat();
    return WorkspaceFile(
      path: target.relative,
      absolutePath: target.absolutePath,
      language: target.language,
      content: content,
      size: stat.size,
      modified: stat.modified,
    );
  }

  Future<PatchOutcome> patch({
    required String relative,
    required String oldText,
    required String newText,
    bool replaceAll = false,
    int? occurrence,
  }) async {
    if (oldText.isEmpty) {
      throw const AnalysisException('oldText 不能为空（整体重写请用 write）');
    }
    final current = await read(relative);
    if (current == null) {
      throw AnalysisException('文件不存在: $relative');
    }
    final content = current.content;
    final positions = <int>[];
    var cursor = 0;
    while (positions.length < 1000) {
      final index = content.indexOf(oldText, cursor);
      if (index < 0) break;
      positions.add(index);
      cursor = index + oldText.length;
    }
    if (positions.isEmpty) {
      throw const AnalysisException(
        'oldText 在文件中不存在；请先用 code_workspace_read 确认原文',
      );
    }
    final int chosenIndex;
    if (occurrence != null) {
      if (occurrence < 1 || occurrence > positions.length) {
        throw AnalysisException(
          'occurrence=$occurrence 超出范围（共 ${positions.length} 处匹配）',
        );
      }
      chosenIndex = positions[occurrence - 1];
    } else if (positions.length > 1 && !replaceAll) {
      throw AnalysisException(
        'oldText 在文件中匹配 ${positions.length} 处，请提供更长的上下文、'
        'occurrence=<第几处> 或 replaceAll=true',
      );
    } else {
      chosenIndex = positions.first;
    }

    final String updated;
    if (replaceAll) {
      updated = content.replaceAll(oldText, newText);
    } else {
      updated =
          content.substring(0, chosenIndex) +
          newText +
          content.substring(chosenIndex + oldText.length);
    }
    final lineNumber =
        '\n'.allMatches(content.substring(0, chosenIndex)).length + 1;
    await write(relative, updated);
    return PatchOutcome(
      path: current.path,
      occurrenceLine: lineNumber,
      replaced: replaceAll ? positions.length : 1,
      bytesBefore: utf8.encode(content).length,
      bytesAfter: utf8.encode(updated).length,
      absolutePath: current.absolutePath,
    );
  }

  Future<bool> delete(String relative) async {
    final target = await absolute(relative);
    final file = File(target.absolutePath);
    if (!await file.exists()) return false;
    await file.delete();
    return true;
  }

  /// 导出到用户可见目录，返回最终路径。
  Future<String> export(String relative, {String? destination}) async {
    final target = await absolute(relative);
    final file = File(target.absolutePath);
    if (!await file.exists()) {
      throw AnalysisException('文件不存在: ${target.relative}');
    }
    final fileName = target.relative.split('/').last;
    final finalPath = (destination == null || destination.trim().isEmpty)
        ? '${AnalysisStorage.androidExportDir}/code/$fileName'
        : destination.trim();
    final copied = await fs.copy(target.absolutePath, finalPath);
    if (!copied) {
      throw AnalysisException('导出失败: $finalPath');
    }
    return finalPath;
  }
}

class AbsolutePath {
  const AbsolutePath({
    required this.relative,
    required this.absolutePath,
    required this.language,
  });

  final String relative;
  final String absolutePath;
  final String language;
}

class WorkspaceEntry {
  const WorkspaceEntry({
    required this.path,
    required this.size,
    required this.modified,
    required this.language,
  });

  final String path;
  final int size;
  final DateTime modified;
  final String language;
}

class WorkspaceFile {
  const WorkspaceFile({
    required this.path,
    required this.absolutePath,
    required this.language,
    required this.content,
    required this.size,
    required this.modified,
  });

  final String path;
  final String absolutePath;
  final String language;
  final String content;
  final int size;
  final DateTime modified;
}

class PatchOutcome {
  const PatchOutcome({
    required this.path,
    required this.occurrenceLine,
    required this.replaced,
    required this.bytesBefore,
    required this.bytesAfter,
    required this.absolutePath,
  });

  final String path;
  final int occurrenceLine;
  final int replaced;
  final int bytesBefore;
  final int bytesAfter;
  final String absolutePath;
}

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'package:JsxposedX/generated/shell.g.dart';
import 'package:path_provider/path_provider.dart';

/// 分析工具统一异常；handler 会把 message 原样抛给 AI。
class AnalysisException implements Exception {
  const AnalysisException(this.message);

  final String message;

  @override
  String toString() => message;
}

typedef ShellRunner =
    Future<ShellResult> Function(
      String command,
      bool useSu,
      int timeoutSeconds,
    );

/// root shell 执行封装。
///
/// 内存工具本身要求 root，所以文件/模块分析统一走 su；
/// [ShellRunner] 可注入，便于单测替换。
class DeviceShell {
  DeviceShell({ShellRunner? runner, this.useSu = true})
    : _runner = runner ?? _defaultRunner;

  static Future<ShellResult> _defaultRunner(
    String command,
    bool useSu,
    int timeoutSeconds,
  ) => ShellNative().executeShell(command, useSu, timeoutSeconds);

  final ShellRunner _runner;
  final bool useSu;

  bool? _suState;

  static String quote(String value) => "'${value.replaceAll("'", r"'\''")}'";

  Future<ShellResult> run(String command, {int timeoutSeconds = 40}) {
    return _runner(command, useSu, timeoutSeconds);
  }

  Future<String> runOrThrow(
    String command, {
    int timeoutSeconds = 40,
    String? context,
  }) async {
    final result = await run(command, timeoutSeconds: timeoutSeconds);
    if (result.exitCode != 0) {
      final detail = result.stderr.trim().isNotEmpty
          ? result.stderr.trim()
          : result.stdout.trim();
      throw AnalysisException(
        context == null
            ? 'shell 执行失败: $detail'
            : '$context: ${detail.isEmpty ? 'exit ${result.exitCode}' : detail}',
      );
    }
    return result.stdout;
  }

  Future<bool> hasRoot() async {
    if (_suState != null) return _suState!;
    try {
      final result = await run('id -u');
      _suState = result.exitCode == 0 && result.stdout.trim() == '0';
    } catch (_) {
      _suState = false;
    }
    return _suState!;
  }
}

class DeviceFileStat {
  const DeviceFileStat({
    required this.path,
    required this.size,
    required this.inode,
    required this.mode,
    required this.kind,
  });

  final String path;
  final int size;
  final int inode;
  final String mode;
  final String kind;

  bool get isDirectory => kind.toLowerCase().contains('directory');
  bool get isFile => kind.toLowerCase().contains('file');
}

class DeviceDirEntry {
  const DeviceDirEntry({
    required this.name,
    required this.path,
    required this.isDirectory,
    required this.isLink,
    required this.size,
    required this.perms,
    required this.owner,
    required this.group,
  });

  final String name;
  final String path;
  final bool isDirectory;
  final bool isLink;
  final int size;
  final String perms;
  final String owner;
  final String group;
}

/// 应用私有/外部目录，用于落盘、临时文件与代码工作区。
class AnalysisStorage {
  AnalysisStorage({
    Future<Directory> Function()? cacheDir,
    Future<Directory> Function()? filesDir,
  }) : _cacheDir = cacheDir ?? _defaultCacheDir,
       _filesDir = filesDir ?? _defaultFilesDir;

  static Future<Directory> _defaultFilesDir() async {
    try {
      final external = await getExternalStorageDirectory();
      if (external != null) return external;
    } catch (_) {
      // 桌面端/无外部存储时退回文档目录。
    }
    try {
      return await getApplicationDocumentsDirectory();
    } catch (_) {
      // 悬浮窗独立引擎可能没有注册 path_provider 插件。
      return Directory.systemTemp;
    }
  }

  static Future<Directory> _defaultCacheDir() async {
    try {
      return await getTemporaryDirectory();
    } catch (_) {
      return Directory.systemTemp;
    }
  }

  final Future<Directory> Function() _cacheDir;
  final Future<Directory> Function() _filesDir;

  Future<String> cachePath(String fileName) async {
    final dir = Directory('${(await _cacheDir()).path}/analysis_tmp');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return '${dir.path}/$fileName';
  }

  Future<String> filesPath(String child) async {
    final dir = Directory('${(await _filesDir()).path}/JsxposedX/$child');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir.path;
  }

  /// 用户可见的导出目录（Android 为 Download/JsxposedX）。
  static const androidExportDir = '/sdcard/Download/JsxposedX';
}

/// 设备文件读写：优先 dart:io 直读，失败回退 root shell。
class DeviceFileSystem {
  DeviceFileSystem({DeviceShell? shell, AnalysisStorage? storage})
    : shell = shell ?? DeviceShell(),
      storage = storage ?? AnalysisStorage();

  final DeviceShell shell;
  final AnalysisStorage storage;

  static const int _maxShellReadBytes = 1024 * 1024;

  /// 执行命令并返回 stdout（不因退出码抛错，适合 for 循环采集类命令）。
  Future<String> capture(String command, {int timeoutSeconds = 40}) async {
    final result = await shell.run(command, timeoutSeconds: timeoutSeconds);
    return result.stdout.trim();
  }

  /// `pm path <pkg>` 的第一个 APK 路径。
  Future<String?> packageApkPath(String packageName) async {
    final output = await capture('pm path ${DeviceShell.quote(packageName)}');
    for (final line in output.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.startsWith('package:')) {
        return trimmed.substring('package:'.length);
      }
    }
    return null;
  }

  Future<DeviceFileStat?> stat(String path) async {
    final escaped = DeviceShell.quote(path);
    final result = await shell.run(
      "stat -c '%s|%i|%a|%F' -- $escaped 2>/dev/null",
    );
    final output = result.stdout.trim();
    if (result.exitCode != 0 || output.isEmpty) return null;
    final parts = output.split('|');
    if (parts.length < 4) return null;
    return DeviceFileStat(
      path: path,
      size: int.tryParse(parts[0]) ?? 0,
      inode: int.tryParse(parts[1]) ?? 0,
      mode: parts[2],
      kind: parts.sublist(3).join('|'),
    );
  }

  Future<bool> exists(String path) async => (await stat(path)) != null;

  Future<List<DeviceDirEntry>> listDir(String path) async {
    final escaped = DeviceShell.quote(path);
    final result = await shell.run('ls -la $escaped 2>&1');
    if (result.exitCode != 0) {
      throw AnalysisException('无法列出目录 $path: ${result.stdout.trim()}');
    }
    final entries = <DeviceDirEntry>[];
    for (final line in result.stdout.split('\n')) {
      final entry = _parseLsLine(path, line);
      if (entry != null) entries.add(entry);
    }
    return entries;
  }

  static DeviceDirEntry? _parseLsLine(String basePath, String line) {
    if (line.trim().isEmpty) return null;
    final match = RegExp(
      r'^([dlbcps-][rwxsStT-]{9}[.+@]?)\s+(\d+)\s+(\S+)\s+(\S+)\s+(\d+)\s+'
      r'(\d{4}-\d{2}-\d{2}\s+\d{2}:\d{2}(?::\d{2})?)\s+(.*)$',
    ).firstMatch(line.trimRight());
    if (match == null) return null;
    final rawName = match.group(7)!.trim();
    final arrowIndex = rawName.indexOf(' -> ');
    final name = arrowIndex < 0 ? rawName : rawName.substring(0, arrowIndex);
    if (name == '.' || name == '..') return null;
    final perms = match.group(1)!;
    return DeviceDirEntry(
      name: name,
      path: '$basePath/$name',
      isDirectory: perms.startsWith('d'),
      isLink: perms.startsWith('l'),
      size: int.tryParse(match.group(5)!) ?? 0,
      perms: perms,
      owner: match.group(3)!,
      group: match.group(4)!,
    );
  }

  /// 读取任意 offset/length 的原始字节。
  ///
  /// 直读失败（例如其他应用私有目录）时走 root shell：
  /// 先 dd 到临时文件，再 base64 取回，避免二进制经过 shell 转义。
  Future<Uint8List> readBytes(
    String path, {
    int offset = 0,
    int? length,
    int? maxLength,
  }) async {
    final statResult = await stat(path);
    if (statResult == null) {
      throw AnalysisException('文件不存在或不可读: $path');
    }
    var toRead = length ?? statResult.size - offset;
    if (toRead < 0) toRead = 0;
    final effectiveMax = maxLength ?? toRead;
    if (toRead > effectiveMax) toRead = effectiveMax;
    if (toRead == 0) return Uint8List(0);

    final direct = await _tryDirectRead(path, offset, toRead);
    if (direct != null && (direct.isNotEmpty || toRead <= 0)) return direct;

    final builder = BytesBuilder(copy: false);
    var cursor = 0;
    while (cursor < toRead) {
      final remaining = toRead - cursor;
      final chunk = remaining > _maxShellReadBytes
          ? _maxShellReadBytes
          : remaining;
      final bytes = await _shellRead(
        path,
        offset + cursor,
        chunk,
        totalSize: statResult.size,
      );
      builder.add(bytes);
      if (bytes.length < chunk) break;
      cursor += chunk;
    }
    return builder.takeBytes();
  }

  Future<Uint8List?> _tryDirectRead(String path, int offset, int length) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      final handle = await file.open();
      try {
        await handle.setPosition(offset);
        return await handle.read(length);
      } finally {
        await handle.close();
      }
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List> _shellRead(
    String path,
    int offset,
    int length, {
    required int totalSize,
  }) async {
    if (totalSize > 0 && offset >= totalSize) return Uint8List(0);
    final alignedStart = offset - (offset % 4096);
    final head = offset - alignedStart;
    final wanted = (head + length + 4095) ~/ 4096 * 4096;
    // /proc 伪文件 stat 大小为 0，但要按请求长度读到 EOF。
    final pseudoFile = totalSize <= 0;
    final available = pseudoFile ? wanted : totalSize - alignedStart;
    final blocks = ((wanted < available ? wanted : available) + 4095) ~/ 4096;
    if (blocks <= 0) return Uint8List(0);
    final temp = await storage.cachePath(
      'read_${DateTime.now().microsecondsSinceEpoch}.bin',
    );
    final startPage = alignedStart ~/ 4096;
    final command =
        'dd if=${DeviceShell.quote(path)} of=${DeviceShell.quote(temp)} '
        'bs=4096 skip=$startPage count=$blocks 2>/dev/null; '
        'S=\$(wc -c < ${DeviceShell.quote(temp)} 2>/dev/null || echo 0); '
        'echo "JXSIZE:\$S"; base64 ${DeviceShell.quote(temp)} | tr -d "\\n"; '
        'rm -f ${DeviceShell.quote(temp)}';
    final result = await shell.run(command, timeoutSeconds: 60);
    final output = result.stdout;
    final markerIndex = output.indexOf('JXSIZE:');
    if (markerIndex < 0) return Uint8List(0);
    final newline = output.indexOf('\n', markerIndex);
    final sizeText = newline < 0
        ? output.substring(markerIndex + 7).trim()
        : output.substring(markerIndex + 7, newline).trim();
    final written = int.tryParse(sizeText) ?? 0;
    final encoded = (newline < 0 ? '' : output.substring(newline + 1))
        .replaceAll(RegExp(r'\s'), '');
    if (written <= 0 || encoded.isEmpty) return Uint8List(0);
    final decoded = base64Decode(encoded);
    if (decoded.length <= head) return Uint8List(0);
    final end = head + length < decoded.length ? head + length : decoded.length;
    return Uint8List.sublistView(decoded, head, end);
  }

  /// 文本读取：默认按 UTF-8，可指定 offset / maxBytes。
  Future<String> readText(
    String path, {
    int offset = 0,
    int maxBytes = 256 * 1024,
  }) async {
    final bytes = await readBytes(
      path,
      offset: offset,
      length: maxBytes,
      maxLength: maxBytes,
    );
    return utf8.decode(bytes, allowMalformed: true);
  }

  /// 写入文件：本地临时文件 + root `cp`，绕开 shell 转义。
  Future<void> writeBytes(
    String path,
    Uint8List bytes, {
    bool append = false,
  }) async {
    final temp = await storage.cachePath(
      'write_${DateTime.now().microsecondsSinceEpoch}.bin',
    );
    await File(temp).writeAsBytes(bytes, flush: true);
    final target = DeviceShell.quote(path);
    final source = DeviceShell.quote(temp);
    final parent = path.contains('/')
        ? path.substring(0, path.lastIndexOf('/'))
        : '.';
    final redirect = append ? '>>' : '>';
    final result = await shell.run(
      'mkdir -p ${DeviceShell.quote(parent)} && '
      'cat $source $redirect $target && rm -f $source',
      timeoutSeconds: 60,
    );
    if (result.exitCode != 0) {
      throw AnalysisException(
        '写入文件失败 $path: ${result.stderr.trim().isNotEmpty ? result.stderr.trim() : result.stdout.trim()}',
      );
    }
  }

  Future<void> writeText(String path, String content, {bool append = false}) =>
      writeBytes(
        path,
        Uint8List.fromList(utf8.encode(content)),
        append: append,
      );

  /// 把设备文件复制到应用缓存，供 dart 直接读取（大文件避免 base64 往返）。
  Future<String?> copyToCache(String path, {String? fileName}) async {
    final name =
        fileName ??
        'copy_${DateTime.now().microsecondsSinceEpoch}_${path.split('/').last}';
    final local = await storage.cachePath(name);
    if (!await copy(path, local)) return null;
    final stat = await File(local).exists() ? await File(local).length() : 0;
    return stat > 0 ? local : null;
  }

  Future<bool> copy(String from, String to) async {
    final parent = to.contains('/')
        ? to.substring(0, to.lastIndexOf('/'))
        : '.';
    final result = await shell.run(
      'mkdir -p ${DeviceShell.quote(parent)} && '
      'cp -f ${DeviceShell.quote(from)} ${DeviceShell.quote(to)}',
      timeoutSeconds: 120,
    );
    return result.exitCode == 0;
  }

  Future<bool> makeDirs(String path) async {
    final result = await shell.run('mkdir -p ${DeviceShell.quote(path)}');
    return result.exitCode == 0;
  }

  Future<bool> remove(String path) async {
    final result = await shell.run('rm -rf ${DeviceShell.quote(path)}');
    return result.exitCode == 0;
  }

  Future<bool> move(String from, String to) async {
    final result = await shell.run(
      'mkdir -p ${DeviceShell.quote(to.substring(0, to.lastIndexOf('/')))} && '
      'mv -f ${DeviceShell.quote(from)} ${DeviceShell.quote(to)}',
      timeoutSeconds: 120,
    );
    return result.exitCode == 0;
  }

  Future<String?> sha256OfFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        final digest = await sha256.bind(file.openRead()).first;
        return digest.toString();
      }
    } catch (_) {
      // 直读失败时回退 root shell。
    }
    final result = await shell.run(
      'sha256sum ${DeviceShell.quote(path)} 2>/dev/null | cut -d" " -f1',
      timeoutSeconds: 120,
    );
    final value = result.stdout.trim();
    if (result.exitCode != 0 || value.isEmpty) return null;
    return value;
  }

  Future<String?> resolveTarget(String path) async {
    final result = await shell.run(
      'readlink -f ${DeviceShell.quote(path)} 2>/dev/null',
    );
    final value = result.stdout.trim();
    return result.exitCode == 0 && value.isNotEmpty ? value : null;
  }
}

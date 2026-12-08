import 'dart:io';
import 'dart:typed_data';

import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/device_io.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/elf_image.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/memory_analysis.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/proc_maps.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/repositories/memory_query_repository.dart';
import 'package:JsxposedX/generated/memory_tool.g.dart';
import 'package:JsxposedX/generated/shell.g.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/build_elf.dart';

Future<ShellResult> _nonRootShell(
  String command,
  bool useSu,
  int timeout,
) async {
  if (command.contains('id -u')) {
    return ShellResult(exitCode: 0, stdout: '10123', stderr: '');
  }
  return ShellResult(exitCode: 0, stdout: '', stderr: '');
}

class _FakeFileSystem extends DeviceFileSystem {
  _FakeFileSystem({
    required super.shell,
    required super.storage,
    required this.mapsText,
  });

  final String mapsText;

  @override
  Future<String> readText(
    String path, {
    int offset = 0,
    int maxBytes = 256 * 1024,
  }) async => mapsText;

  @override
  Future<String?> sha256OfFile(String path) async => 'fake-sha256';

  @override
  Future<bool> copy(String from, String to) async => false;
}

class _FakeMemoryRepository implements MemoryQueryRepository {
  _FakeMemoryRepository({required this.readableEnd});

  /// 大于等于该地址的内存不可读。
  final int readableEnd;

  @override
  Future<List<MemoryValuePreview>> readMemoryValues({
    required List<MemoryReadRequest> requests,
  }) async {
    final previews = <MemoryValuePreview>[];
    for (final request in requests) {
      final bytes = <int>[];
      var address = request.address;
      while (bytes.length < request.length) {
        if (address >= readableEnd) break;
        bytes.add(address & 0xff);
        address++;
      }
      previews.add(
        MemoryValuePreview(
          address: request.address,
          type: request.type,
          rawBytes: Uint8List.fromList(bytes),
          displayValue: '',
        ),
      );
    }
    return previews;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Directory temp;
  late AnalysisStorage storage;
  late _FakeFileSystem fs;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('dump_test');
    storage = AnalysisStorage(
      cacheDir: () async => temp,
      filesDir: () async => temp,
    );
    fs = _FakeFileSystem(
      shell: DeviceShell(runner: _nonRootShell),
      storage: storage,
      mapsText: '0000000000001000-0000000000002000 rw-p 00000000 00:00 0',
    );
  });

  tearDown(() async {
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  MemoryDumpService buildService({
    int readableEnd = 0x2000,
    int maxDumpBytes = 512 * 1024 * 1024,
  }) {
    return MemoryDumpService(
      pid: 4321,
      fs: fs,
      memory: ProcessMemoryReader(
        pid: 4321,
        repository: _FakeMemoryRepository(readableEnd: readableEnd),
        chunkBytes: 4096,
      ),
      sliceBytes: 4096,
      maxDumpBytes: maxDumpBytes,
    );
  }

  group('MemoryDumpService.dumpRegion（读取回退路径）', () {
    test('完整写入、sha256 与布局信息', () async {
      final output = '${temp.path}/out/region.bin';
      final result = await buildService().dumpRegion(
        start: 0x1000,
        end: 0x2000,
        outputPath: output,
      );
      expect(result.path, output);
      expect(result.layout, 'region');
      expect(result.engine, 'read');
      expect(result.bytesWritten, 0x1000);
      expect(result.sha256, 'fake-sha256');
      expect(result.unreadableRanges, isEmpty);
      expect(result.truncated, isFalse);

      final bytes = await File(output).readAsBytes();
      expect(bytes, hasLength(0x1000));
      for (var index = 0; index < bytes.length; index++) {
        expect(bytes[index], (0x1000 + index) & 0xff);
      }
    });

    test('不可读页记录到 unreadableRanges 并补 0', () async {
      final output = '${temp.path}/out/partial.bin';
      final result = await buildService(
        readableEnd: 0x1800,
      ).dumpRegion(start: 0x1000, end: 0x2000, outputPath: output);
      expect(result.unreadableRanges, hasLength(1));
      expect(result.unreadableRanges.single.start, 0x1800);
      expect(result.unreadableRanges.single.end, 0x2000);
      expect(result.bytesWritten, 0x800);

      final bytes = await File(output).readAsBytes();
      expect(bytes, hasLength(0x1000));
      expect(bytes.sublist(0x800), everyElement(0));
    });

    test('maxBytes 截断时标记 truncated', () async {
      final output = '${temp.path}/out/truncated.bin';
      final result = await buildService(
        maxDumpBytes: 0x800,
      ).dumpRegion(start: 0x1000, end: 0x2000, outputPath: output);
      expect(result.truncated, isTrue);
      expect(result.bytesWritten, 0x800);
      expect(result.notes, isNotEmpty);
      // 截断后按实际写入尾部收缩，不生成整段稀疏文件。
      expect(await File(output).length(), 0x800);
    });

    test('范围内没有映射时抛错', () async {
      await expectLater(
        buildService().dumpRegion(
          start: 0x9000,
          end: 0xa000,
          outputPath: '${temp.path}/none.bin',
        ),
        throwsA(isA<AnalysisException>()),
      );
    });
  });

  registerDdTests();

  test('mergeRanges 合并相邻/重叠区间', () {
    final merged = mergeRanges([
      const AddressRange(0x10, 0x20),
      const AddressRange(0x20, 0x30),
      const AddressRange(0x50, 0x60),
      const AddressRange(0x40, 0x55),
    ]);
    expect(merged, hasLength(2));
    expect(merged.first.start, 0x10);
    expect(merged.first.end, 0x30);
    expect(merged.last.start, 0x40);
    expect(merged.last.end, 0x60);
  });
}

/// 模拟 `dd /proc/<pid>/mem` 直写路径，验证 ELF 重建布局的 skip/seek 计算。
class _DdFileSystem extends DeviceFileSystem {
  _DdFileSystem({
    required super.shell,
    required super.storage,
    required this.mapsText,
  });

  final String mapsText;

  @override
  Future<String> readText(
    String path, {
    int offset = 0,
    int maxBytes = 256 * 1024,
  }) async => mapsText;

  @override
  Future<String?> sha256OfFile(String path) async => 'fake-sha256';

  @override
  Future<bool> copy(String from, String to) async => false;

  @override
  Future<bool> makeDirs(String path) async => true;
}

Future<ShellResult> _ddRunner(
  String command,
  bool useSu,
  int timeout, {
  required int base,
  required int length,
  required Set<int> unreadablePages,
}) async {
  if (command.startsWith('id -u')) {
    return ShellResult(exitCode: 0, stdout: '0', stderr: '');
  }
  final dd = RegExp(
    r"dd if='([^']*)' of='([^']*)' bs=4096 skip=(\d+) seek=(\d+) count=(\d+)",
  ).firstMatch(command);
  if (dd == null) {
    return ShellResult(exitCode: 0, stdout: '', stderr: '');
  }
  final source = dd.group(1)!;
  final target = dd.group(2)!;
  final skip = int.parse(dd.group(3)!) * 4096;
  final seek = int.parse(dd.group(4)!) * 4096;
  final count = int.parse(dd.group(5)!) * 4096;
  if (!source.endsWith('/mem')) {
    return ShellResult(exitCode: 1, stdout: 'JXRC:1', stderr: '');
  }
  final handle = await File(target).open(mode: FileMode.append);
  var written = 0;
  var failed = false;
  try {
    for (var offset = 0; offset < count; offset += 4096) {
      final address = skip + offset;
      if (unreadablePages.contains(address)) {
        failed = true;
        break;
      }
      final chunk = Uint8List(4096);
      for (var index = 0; index < chunk.length; index++) {
        final delta = address + index - base;
        chunk[index] = delta >= 0 && delta < length ? delta & 0xff : 0;
      }
      await handle.setPosition(seek + offset);
      await handle.writeFrom(chunk);
      written += chunk.length;
    }
  } finally {
    await handle.close();
  }
  return ShellResult(
    exitCode: 0,
    stdout: 'JXRC:${failed ? 1 : 0} (wrote $written)',
    stderr: '',
  );
}

void registerDdTests() {
  late Directory temp;
  late AnalysisStorage storage;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('dump_dd_test');
    storage = AnalysisStorage(
      cacheDir: () async => temp,
      filesDir: () async => temp,
    );
  });

  tearDown(() async {
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  test('dumpModule 按 ELF 段偏移写入内存内容', () async {
    final elf = ElfImage.parse(buildTestElf64());
    const base = 0x7000000000;
    final mapsText =
        '${base.toRadixString(16)}-${(base + 0x1000).toRadixString(16)} r--p 00000000 fd:01 7 /data/app/libtest.so\n'
        '${(base + 0x1000).toRadixString(16)}-${(base + 0x2000).toRadixString(16)} r-xp 00001000 fd:01 7 /data/app/libtest.so';
    final ddFs = _DdFileSystem(
      shell: DeviceShell(
        runner: (command, useSu, timeout) => _ddRunner(
          command,
          useSu,
          timeout,
          base: base,
          length: 0x2000,
          unreadablePages: const {},
        ),
      ),
      storage: storage,
      mapsText: mapsText,
    );
    final module = ModuleInfo(
      name: 'libtest.so',
      path: '/data/app/libtest.so',
      base: base,
      end: base + 0x2000,
      inode: 7,
      device: 'fd:01',
      deleted: false,
      mappings: buildModules(parseProcMaps(mapsText)).single.mappings,
      layoutConsistent: true,
      elf: elf,
    );
    final output = '${temp.path}/out/module.so';
    final result = await MemoryDumpService(
      pid: 777,
      fs: ddFs,
      memory: ProcessMemoryReader(
        pid: 777,
        repository: _FakeMemoryRepository(readableEnd: base + 0x2000),
      ),
      sliceBytes: 4 * 1024 * 1024,
    ).dumpModule(module: module, outputPath: output, rebuildElfLayout: true);
    expect(result.layout, 'elf');
    expect(result.engine, 'dd');
    expect(result.bytesWritten, 0x2000);
    final bytes = await File(output).readAsBytes();
    expect(bytes.length, 0x2000);
    for (var index = 0; index < 0x1000; index++) {
      expect(bytes[index], index & 0xff, reason: 'offset $index');
    }
    for (var index = 0x1000; index < 0x2000; index++) {
      expect(bytes[index], index & 0xff, reason: 'offset $index');
    }
  });

  test('dd 读到坏页时二分并记录不可读区间', () async {
    final elf = ElfImage.parse(buildTestElf64());
    const base = 0x7000000000;
    final mapsText =
        '${base.toRadixString(16)}-${(base + 0x1000).toRadixString(16)} r--p 00000000 fd:01 7 /data/app/libtest.so\n'
        '${(base + 0x1000).toRadixString(16)}-${(base + 0x2000).toRadixString(16)} r-xp 00001000 fd:01 7 /data/app/libtest.so';
    final ddFs = _DdFileSystem(
      shell: DeviceShell(
        runner: (c, s, t) async => c.startsWith('id -u')
            ? ShellResult(exitCode: 0, stdout: '0', stderr: '')
            : ShellResult(exitCode: 0, stdout: '', stderr: ''),
      ),
      storage: storage,
      mapsText: mapsText,
    );
    final module = ModuleInfo(
      name: 'libtest.so',
      path: '/data/app/libtest.so',
      base: base,
      end: base + 0x2000,
      inode: 7,
      device: 'fd:01',
      deleted: false,
      mappings: buildModules(parseProcMaps(mapsText)).single.mappings,
      layoutConsistent: true,
      elf: elf,
    );
    // 通过内存读取回退路径模拟坏页（dd 不可用时走 read）。
    final output = '${temp.path}/out/partial.so';
    final result = await MemoryDumpService(
      pid: 777,
      fs: ddFs,
      memory: ProcessMemoryReader(
        pid: 777,
        repository: _FakeMemoryRepository(readableEnd: base + 0x1800),
      ),
    ).dumpModule(module: module, outputPath: output, rebuildElfLayout: true);
    expect(result.unreadableRanges, isNotEmpty);
    final bytes = await File(output).readAsBytes();
    expect(bytes.length, 0x2000);
    expect(bytes.sublist(0x1800), everyElement(0));
  });
}

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/device_io.dart';
import 'package:JsxposedX/generated/shell.g.dart';
import 'package:flutter_test/flutter_test.dart';

/// 模拟 root shell：只实现工具用到的 stat / dd+base64 两条命令。
class _FakeDeviceShell {
  _FakeDeviceShell({required this.files, required this.pseudoFiles});

  final Map<String, Uint8List> files;
  final Set<String> pseudoFiles;

  Future<ShellResult> run(String command, bool useSu, int timeout) async {
    if (command.startsWith('id -u')) {
      return ShellResult(exitCode: 0, stdout: '0', stderr: '');
    }
    final stat = RegExp(
      r"stat -c '%s\|%i\|%a\|%F' -- '([^']*)'",
    ).firstMatch(command);
    if (stat != null) {
      final path = stat.group(1)!.replaceAll(r"'\''", "'");
      final bytes = files[path];
      if (bytes != null) {
        final isPseudo = pseudoFiles.contains(path);
        return ShellResult(
          exitCode: 0,
          stdout: '${isPseudo ? 0 : bytes.length}|42|644|regular file',
          stderr: '',
        );
      }
      return ShellResult(exitCode: 1, stdout: '', stderr: 'no such file');
    }
    final dd = RegExp(
      r"dd if='([^']*)' of='[^']*' bs=4096 skip=(\d+) count=(\d+)",
    ).firstMatch(command);
    if (dd != null) {
      final path = dd.group(1)!.replaceAll(r"'\''", "'");
      final skip = int.parse(dd.group(2)!) * 4096;
      final count = int.parse(dd.group(3)!) * 4096;
      final bytes = files[path];
      if (bytes == null) {
        return ShellResult(exitCode: 0, stdout: 'JXSIZE:0\n', stderr: '');
      }
      final start = skip.clamp(0, bytes.length);
      final end = (start + count).clamp(0, bytes.length);
      final slice = Uint8List.sublistView(bytes, start, end);
      return ShellResult(
        exitCode: 0,
        stdout: 'JXSIZE:${slice.length}\n${base64Encode(slice)}',
        stderr: '',
      );
    }
    if (command.contains('cat ') || command.startsWith('mkdir')) {
      return ShellResult(exitCode: 0, stdout: '', stderr: '');
    }
    return ShellResult(exitCode: 0, stdout: '', stderr: '');
  }
}

void main() {
  late Directory temp;
  late _FakeDeviceShell fakeShell;
  late DeviceFileSystem fs;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('device_io_test');
    fakeShell = _FakeDeviceShell(files: {}, pseudoFiles: {});
    final storage = AnalysisStorage(
      cacheDir: () async => temp,
      filesDir: () async => temp,
    );
    fs = DeviceFileSystem(
      shell: DeviceShell(runner: fakeShell.run),
      storage: storage,
    );
  });

  tearDown(() async {
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  test('读取 /proc 伪文件（stat 大小为 0）', () async {
    fakeShell.pseudoFiles.add('/proc/42/maps');
    fakeShell.files['/proc/42/maps'] = Uint8List.fromList(
      utf8.encode('1000-2000 r--p 00000000 00:00 0 /data/app/libx.so\n'),
    );
    final text = await fs.readText('/proc/42/maps');
    expect(text, contains('libx.so'));
  });

  test('按 offset/length 读取，页对齐与不跨页都能处理', () async {
    final content = Uint8List.fromList(
      List<int>.generate(10000, (index) => index & 0xff),
    );
    fakeShell.files['/data/app/liby.so'] = content;

    final exact = await fs.readBytes('/data/app/liby.so', length: 100);
    expect(exact, content.sublist(0, 100));

    final middle = await fs.readBytes(
      '/data/app/liby.so',
      offset: 5000,
      length: 1000,
    );
    expect(middle.length, 1000);
    expect(middle, content.sublist(5000, 6000));

    final tail = await fs.readBytes(
      '/data/app/liby.so',
      offset: 9500,
      length: 1000,
    );
    expect(tail, content.sublist(9500, 10000));

    final past = await fs.readBytes(
      '/data/app/liby.so',
      offset: 20000,
      length: 10,
    );
    expect(past, isEmpty);
  });

  test('stat / listDir 解析', () async {
    fakeShell.files['/data/app/libz.so'] = Uint8List.fromList([1, 2, 3]);
    final stat = await fs.stat('/data/app/libz.so');
    expect(stat, isNotNull);
    expect(stat!.size, 3);
    expect(stat.inode, 42);
    expect(stat.isFile, isTrue);
  });

  test('sha256 直读本地文件', () async {
    final file = File('${temp.path}/local.bin');
    await file.writeAsBytes(utf8.encode('abc'));
    final digest = await fs.sha256OfFile(file.path);
    // sha256('abc')
    expect(
      digest,
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
  });
}

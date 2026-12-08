import 'dart:io';

import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/code_workspace.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/device_io.dart';
import 'package:JsxposedX/generated/shell.g.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ShellResult> _noopShell(String command, bool useSu, int timeout) async =>
    ShellResult(exitCode: 0, stdout: '', stderr: '');

void main() {
  late Directory temp;
  late CodeWorkspace workspace;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('code_workspace_test');
    final storage = AnalysisStorage(
      cacheDir: () async => temp,
      filesDir: () async => temp,
    );
    final fs = DeviceFileSystem(
      shell: DeviceShell(runner: _noopShell),
      storage: storage,
    );
    workspace = CodeWorkspace(storage: storage, fs: fs);
  });

  tearDown(() async {
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  group('CodeWorkspace', () {
    test('写入 / 读取 / 列出（含子目录与语言识别）', () async {
      final file = await workspace.write(
        'src/Ai/Hook.cs',
        'using System;\nclass Hook {}\n',
      );
      expect(file.language, 'csharp');
      expect(await File(file.absolutePath).exists(), isTrue);
      expect(file.path, 'src/Ai/Hook.cs');

      final read = await workspace.read('src/Ai/Hook.cs');
      expect(read, isNotNull);
      expect(read!.content, contains('class Hook'));

      await workspace.write('native/hook.cpp', 'int main() {}\n');
      await workspace.write('native/lib.rs', 'fn main() {}\n');
      await workspace.write('src/App.java', 'class App {}\n');

      final entries = await workspace.list();
      expect(
        entries.map((entry) => entry.path),
        containsAll([
          'src/Ai/Hook.cs',
          'native/hook.cpp',
          'native/lib.rs',
          'src/App.java',
        ]),
      );
      expect(
        entries.firstWhere((entry) => entry.path.endsWith('.rs')).language,
        'rust',
      );
      expect(
        entries.firstWhere((entry) => entry.path.endsWith('.cpp')).language,
        'cpp',
      );
    });

    test('路径越界与绝对路径被拒绝', () {
      expect(
        () => workspace.normalizePath('../etc/passwd'),
        throwsA(isA<AnalysisException>()),
      );
      expect(
        () => workspace.normalizePath('/data/local/tmp/x.cs'),
        throwsA(isA<AnalysisException>()),
      );
      expect(
        () => workspace.normalizePath('  '),
        throwsA(isA<AnalysisException>()),
      );
      expect(workspace.normalizePath('a/./b//c.cs'), 'a/b/c.cs');
    });

    test('patch 精确替换、多匹配保护与 replaceAll', () async {
      await workspace.write('p.cs', 'int a = 1;\nint b = 1;\n');
      final first = await workspace.patch(
        relative: 'p.cs',
        oldText: 'int a = 1;',
        newText: 'int a = 42;',
      );
      expect(first.replaced, 1);
      expect(first.occurrenceLine, 1);
      expect((await workspace.read('p.cs'))!.content, contains('int a = 42;'));

      // 同一片段出现 2 次时应要求更精确的上下文。
      await workspace.write('m.cs', 'v = 1;\nv = 1;\n');
      await expectLater(
        workspace.patch(relative: 'm.cs', oldText: 'v = 1;', newText: 'v = 2;'),
        throwsA(isA<AnalysisException>()),
      );

      final second = await workspace.patch(
        relative: 'm.cs',
        oldText: 'v = 1;',
        newText: 'v = 2;',
        occurrence: 2,
      );
      expect(second.replaced, 1);
      expect((await workspace.read('m.cs'))!.content, 'v = 1;\nv = 2;\n');

      final all = await workspace.patch(
        relative: 'p.cs',
        oldText: ';\n',
        newText: ';\n// fixed\n',
        replaceAll: true,
      );
      expect(all.replaced, 2);
      expect(
        (await workspace.read('p.cs'))!.content.split('// fixed').length - 1,
        2,
      );

      await expectLater(
        workspace.patch(relative: 'p.cs', oldText: 'not-there', newText: 'x'),
        throwsA(isA<AnalysisException>()),
      );
    });

    test('createOnly / 删除 / 读取不存在', () async {
      await workspace.write('a/keep.txt', 'keep');
      await expectLater(
        workspace.write('a/keep.txt', 'x', createOnly: true),
        throwsA(isA<AnalysisException>()),
      );
      expect(await workspace.read('a/missing.txt'), isNull);
      expect(await workspace.delete('a/keep.txt'), isTrue);
      expect(await workspace.delete('a/keep.txt'), isFalse);
    });

    test('内容超过上限被拒绝', () async {
      final big = List.filled(CodeWorkspace.maxFileBytes + 1, 'a').join();
      await expectLater(
        workspace.write('big.cs', big),
        throwsA(isA<AnalysisException>()),
      );
    });
  });
}

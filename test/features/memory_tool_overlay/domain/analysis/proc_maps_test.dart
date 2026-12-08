import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/elf_image.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/proc_maps.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/build_elf.dart';

const _libil2cppPath =
    '/data/app/~~abc==/com.example.game-xyz==/lib/arm64/libil2cpp.so';

String _sampleMaps() =>
    '''
7000000000-7000080000 r-xp 00000000 fd:01 1001 $_libil2cppPath
7000080000-7000200000 r--p 00080000 fd:01 1001 $_libil2cppPath
7000200000-7000210000 rw-p 00200000 fd:01 1001 $_libil2cppPath
7001000000-7001002000 r-xp 00000000 fd:01 2002 /data/local/tmp/libhook.so (deleted)
7100000000-7100001000 rw-p 00000000 00:00 0
7ffffff000-8000000000 rw-p 00000000 00:00 0 [stack]
''';

void main() {
  group('parseProcMaps', () {
    test('解析字段、路径与删除标记', () {
      final maps = parseProcMaps(_sampleMaps());
      expect(maps, hasLength(6));
      final first = maps.first;
      expect(first.start, 0x7000000000);
      expect(first.end, 0x7000080000);
      expect(first.perms, 'r-xp');
      expect(first.offset, 0);
      expect(first.inode, 1001);
      expect(first.path, _libil2cppPath);
      expect(first.isExecutable, isTrue);
      expect(first.isWritable, isFalse);
      expect(first.isReadable, isTrue);

      final deleted = maps.firstWhere(
        (entry) => entry.path!.contains('libhook.so'),
      );
      expect(deleted.isDeleted, isTrue);
      expect(deleted.cleanPath, '/data/local/tmp/libhook.so');

      final stack = maps.firstWhere((entry) => entry.path == '[stack]');
      expect(stack.isVirtual, isTrue);

      final anonymous = maps.firstWhere((entry) => entry.path == null);
      expect(anonymous.inode, 0);
    });
  });

  group('buildModules', () {
    test('按路径聚合、计算 base/size 与段', () {
      final maps = parseProcMaps(_sampleMaps());
      final modules = buildModules(maps);
      final paths = modules.map((module) => module.path).toList();
      expect(paths, contains(_libil2cppPath));
      final lib = modules.firstWhere((module) => module.name == 'libil2cpp.so');
      expect(lib.base, 0x7000000000);
      expect(lib.end, 0x7000210000);
      expect(lib.mappings, hasLength(3));
      expect(lib.segments, hasLength(3));
      expect(lib.layoutConsistent, isTrue);
      expect(lib.deleted, isFalse);
      expect(lib.hasExecutableMapping, isTrue);
      expect(lib.segments.first.relativeStart, 0);
      expect(lib.segments[1].relativeStart, 0x80000);
      expect(lib.addressToRva(0x7000090000), 0x90000);
      expect(lib.addressToRva(0x1), isNull);
    });

    test('忽略匿名映射、保留 deleted 标记', () {
      final modules = buildModules(parseProcMaps(_sampleMaps()));
      expect(modules.any((module) => module.name == '[stack]'), isFalse);
      final hook = modules.firstWhere((module) => module.name == 'libhook.so');
      expect(hook.deleted, isTrue);
    });

    test('findModuleByName 支持路径/名字/子串', () {
      final modules = buildModules(parseProcMaps(_sampleMaps()));
      expect(findModule(modules, _libil2cppPath)!.name, 'libil2cpp.so');
      expect(findModule(modules, 'libil2cpp.so')!.name, 'libil2cpp.so');
      expect(findModule(modules, 'il2cpp')!.name, 'libil2cpp.so');
      expect(findModule(modules, 'missing'), isNull);
    });
  });

  group('ElfRebuildLayout', () {
    late ElfImage elf;

    setUp(() {
      elf = ElfImage.parse(buildTestElf64());
    });

    ModuleInfo moduleWith({required ElfImage? elfImage}) {
      final maps = parseProcMaps('''
7000000000-7000001000 r--p 00000000 fd:01 42 /data/local/tmp/libtest.so
7000001000-7000002000 r-xp 00001000 fd:01 42 /data/local/tmp/libtest.so
''');
      final module = buildModules(maps).single;
      return ModuleInfo(
        name: module.name,
        path: module.path,
        base: module.base,
        end: module.end,
        inode: module.inode,
        device: module.device,
        deleted: module.deleted,
        mappings: module.mappings,
        layoutConsistent: module.layoutConsistent,
        elf: elfImage,
      );
    }

    test('按 program header 计算文件偏移', () {
      final module = moduleWith(elfImage: elf);
      final layout = buildRebuildLayout(module);
      expect(layout.layout, 'elf');
      expect(layout.fileSize, 0x2000);
      expect(layout.segments, hasLength(2));
      expect(layout.segments[0].fileOffset, 0);
      expect(layout.segments[0].memoryStart, 0x7000000000);
      expect(layout.segments[1].fileOffset, 0x1000);
      expect(layout.segments[1].memoryStart, 0x7000001000);
      expect(moduleAddressToDumpOffset(layout, 0x7000001200), 0x1200);
      expect(moduleAddressToDumpOffset(layout, 0x1), isNull);
    });

    test('没有 ELF 时按内存地址原样拼接', () {
      final module = moduleWith(elfImage: null);
      final layout = buildRebuildLayout(module);
      expect(layout.layout, 'raw');
      expect(layout.fileSize, module.size);
      expect(layout.segments.first.fileOffset, 0);
      expect(layout.segments.last.fileOffset, 0x1000);
      expect(moduleAddressToDumpOffset(layout, 0x7000001000), 0x1000);
    });
  });
}

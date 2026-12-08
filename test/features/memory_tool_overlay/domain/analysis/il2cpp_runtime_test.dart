import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/elf_image.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/il2cpp_metadata.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/il2cpp_runtime.dart';

import 'support/build_il2cpp_so.dart';
import 'support/build_metadata.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('il2cpp_runtime_test');
  });

  tearDown(() async {
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  Future<Il2CppRuntime?> locate(Uint8List so, Il2CppMetadata metadata) async {
    final file = File('${tempDir.path}/libil2cpp.so');
    await file.writeAsBytes(so);
    return Il2CppRuntime.locate(
      elf: ElfImage.parse(so, nameHint: 'libil2cpp.so'),
      metadata: metadata,
      file: file,
    );
  }

  test(
    'dò được CodeRegistration và ánh xạ token sang method pointer',
    () async {
      final metadata = Il2CppMetadata.parse(
        buildTestMetadataV29(includeMscorlibImage: true),
      );
      final runtime = await locate(buildTestIl2CppSo(), metadata);

      expect(runtime, isNotNull);
      expect(runtime!.codeRegistrationVa, TestIl2CppLayout.codeRegistrationVa);
      expect(runtime.pointerSize, 8);
      expect(runtime.modules.map((module) => module.name), [
        'Assembly-CSharp.dll',
        'mscorlib.dll',
      ]);

      final module = runtime.moduleForImage('Assembly-CSharp');
      expect(module, isNotNull);
      expect(module!.methodPointerCount, 2);
      expect(
        module.methodPointersVa,
        TestIl2CppLayout.assemblyMethodPointersVa,
      );

      expect(runtime.moduleForImage('Assembly-CSharp.dll'), isNotNull);
      expect(runtime.moduleForImage('mscorlib'), isNotNull);
      expect(runtime.moduleForImage('Game.dll'), isNull);
    },
  );

  test('找不到 mscorlib 引用链时返回 null', () async {
    final so = buildTestIl2CppSo();
    // 抹掉 CodeRegistration 里的模块计数，使结构自校验失败。
    so[TestIl2CppLayout.codeGenModulesCountVa] = 0;
    so[TestIl2CppLayout.codeGenModulesCountVa + 1] = 0;
    so[TestIl2CppLayout.codeGenModulesCountVa + 2] = 0;
    so[TestIl2CppLayout.codeGenModulesCountVa + 3] = 0;
    so[TestIl2CppLayout.codeGenModulesCountVa + 4] = 0;
    so[TestIl2CppLayout.codeGenModulesCountVa + 5] = 0;
    so[TestIl2CppLayout.codeGenModulesCountVa + 6] = 0;
    so[TestIl2CppLayout.codeGenModulesCountVa + 7] = 0;
    final runtime = await locate(
      so,
      Il2CppMetadata.parse(buildTestMetadataV29(includeMscorlibImage: true)),
    );
    expect(runtime, isNull);
  });

  test('没有 mscorlib.dll 字符串时返回 null', () async {
    final so = buildTestIl2CppSo();
    for (var offset = 0; offset < 'mscorlib.dll'.length; offset++) {
      so[TestIl2CppLayout.mscorlibNameVa + offset] = 0x58; // 'X'
    }
    final runtime = await locate(
      so,
      Il2CppMetadata.parse(buildTestMetadataV29(includeMscorlibImage: true)),
    );
    expect(runtime, isNull);
  });

  test('按 token 解析真实方法 RVA（含指针表预加载）', () async {
    final metadata = Il2CppMetadata.parse(
      buildTestMetadataV29(includeMscorlibImage: true),
    );
    final runtime = await locate(buildTestIl2CppSo(), metadata);
    expect(runtime, isNotNull);
    final module = runtime!.moduleForImage('Assembly-CSharp');
    expect(module, isNotNull);

    expect(metadata.methodDefs, hasLength(2));
    expect(await runtime.methodRva(module!, metadata.methodDefs[0]), 0x1800);
    expect(await runtime.methodRva(module, metadata.methodDefs[1]), 0x1810);

    await runtime.preloadTable(module);
    expect(runtime.rvaAtIndex(module, metadata.methodDefs[1]), 0x1810);
    await runtime.close();
  });

  test('dump.cs 在解析到地址后写入方法 RVA', () async {
    final metadata = Il2CppMetadata.parse(
      buildTestMetadataV29(includeMscorlibImage: true),
    );
    final runtime = await locate(buildTestIl2CppSo(), metadata);
    final module = runtime!.moduleForImage('Assembly-CSharp')!;
    await runtime.preloadTable(module);
    final dumpCs = metadata.dumpCSharp(
      methodRva: (_, method) => runtime.rvaAtIndex(module, method) ?? -1,
    );
    expect(dumpCs, contains('RVA: 0x1800'));
    expect(dumpCs, contains('RVA: 0x1810'));
    expect(dumpCs, isNot(contains('RVA: -1')));
    await runtime.close();
  });
}

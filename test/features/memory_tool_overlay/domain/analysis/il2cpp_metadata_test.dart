import 'dart:typed_data';

import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/il2cpp_metadata.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/build_metadata.dart';

void main() {
  group('Il2CppMetadata v29', () {
    late Uint8List bytes;
    late Il2CppMetadata metadata;

    setUp(() {
      bytes = buildTestMetadataV29();
      metadata = Il2CppMetadata.parse(bytes);
    });

    test('header 与实际版本/表大小一致', () {
      expect(metadata.version, 29);
      // 2 个类型 × 88 字节、2 个方法 × 32 字节（结构体大小与 Il2CppDumper 一致）。
      expect(metadata.tables['typeDefinitions']!.size, 2 * 88);
      expect(metadata.tables['methods']!.size, 2 * 32);
      expect(metadata.tables['images']!.size, 40);
      expect(metadata.tables['assemblies']!.size, 64);
      expect(metadata.tables['fields']!.size, 12);
      expect(metadata.tables['stringLiteral']!.size, 16);
      expect(metadata.warnings, isEmpty);
    });

    test('类型 / 方法 / 字段 / 镜像解析正确', () {
      expect(metadata.imageDefs, hasLength(1));
      expect(
        metadata.stringAt(metadata.imageDefs.single.nameIndex),
        'Assembly-CSharp',
      );
      expect(metadata.assemblyDefs, hasLength(1));
      expect(
        metadata.stringAt(metadata.assemblyDefs.single.name.nameIndex),
        'Assembly-CSharp',
      );
      expect(metadata.typeDefs, hasLength(2));
      final main = metadata.typeDefs[0];
      expect(metadata.fullTypeName(main), 'Game.GameManager');
      expect(main.methodCount, 2);
      expect(main.fieldCount, 1);
      expect(main.token, 0x02000001);

      final update = metadata.methodsOf(main).first;
      expect(metadata.methodName(update), 'Update');
      expect(update.parameterCount, 0);
      expect(update.token, 0x06000001);
      expect(metadata.methodsOf(main).last.nameIndex, greaterThan(0));

      final field = metadata.fieldsOf(main).single;
      expect(metadata.stringAt(field.nameIndex), 'hp');
      expect(field.token, 0x04000001);

      final nested = metadata.typeDefs[1];
      expect(metadata.fullTypeName(nested), 'Game.Inner');
      expect(nested.isValueType, isTrue);
    });

    test('字符串字面量可解码并可按子串检索', () {
      expect(metadata.stringLiterals, hasLength(2));
      final first = metadata.stringLiteralValue(metadata.stringLiterals.first);
      expect(first, 'Hello');
      final hits = metadata.searchStringLiterals('wor');
      expect(hits, hasLength(1));
      expect(hits.single.value, 'World');
      final dataTable = metadata.tables['stringLiteralData']!;
      expect(hits.single.dataOffset, dataTable.offset + 6);
    });

    test('dump.cs / classes.csv / string_literals.json 内容完整', () {
      final dump = metadata.dumpCSharp();
      expect(dump, contains('namespace Game'));
      expect(dump, contains('class GameManager'));
      expect(dump, contains('method: Update'));
      expect(dump.contains('RVA') || dump.contains('rva'), isTrue);
      expect(dump, contains('-1'));

      final csv = metadata.buildClassesCsv();
      expect(csv.split('\n').first, startsWith('namespace,class,token'));
      expect(csv, contains('"Game","GameManager",0x2000001,2,1'));

      final literals = metadata.buildStringLiteralsJson();
      expect(literals, contains('"Hello"'));
      expect(literals, contains('"World"'));
    });

    test('magic / version 校验', () {
      final badMagic = Uint8List.fromList(bytes);
      badMagic[0] = 0;
      expect(
        () => Il2CppMetadata.parse(badMagic),
        throwsA(isA<FormatException>()),
      );

      final oldVersion = Uint8List.fromList(bytes);
      ByteData.sublistView(oldVersion).setInt32(4, 24, Endian.little);
      expect(
        () => Il2CppMetadata.parse(oldVersion),
        throwsA(isA<FormatException>()),
      );
    });

    test('v31 方法结构多出 returnParameterToken 仍能解析', () {
      final v31 = Il2CppMetadata.parse(buildTestMetadataV29(version: 31));
      expect(v31.version, 31);
      expect(v31.tables['methods']!.size, 2 * 36);
      final type = v31.typeDefs.first;
      final methods = v31.methodsOf(type);
      expect(methods, hasLength(2));
      expect(v31.methodName(methods.first), 'Update');
      expect(methods.first.token, 0x06000001);
      expect(methods.last.parameterCount, 0);
    });

    test('空字符串表被容忍并记录 warning', () {
      final truncated = Uint8List.sublistView(bytes, 0, 300);
      final parsed = Il2CppMetadata.parse(truncated);
      expect(parsed.typeDefs, isEmpty);
      expect(parsed.warnings, isNotEmpty);
    });
  });
}

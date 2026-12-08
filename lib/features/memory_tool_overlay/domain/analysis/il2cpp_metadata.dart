import 'dart:convert';
import 'dart:typed_data';

/// global-metadata.dat 解析（Unity IL2CPP）。
///
/// 结构体布局按 Il2CppDumper 的版本表推导，支持 metadata version 22–31；
/// 主要针对 27 / 29 / 31（Unity 2021–Unity 6），24 的次版本差异按
/// Il2CppDumper 的启发式判断。
class Il2CppMetadata {
  Il2CppMetadata._({
    required this.bytes,
    required this.version,
    required this.endian,
    required this.tables,
    required this.warnings,
    required this.imageDefs,
    required this.assemblyDefs,
    required this.typeDefs,
    required this.methodDefs,
    required this.fieldDefs,
    required this.parameterDefs,
    required this.propertyDefs,
    required this.stringLiterals,
  });

  static const int magic = 0xFAB11BAF;

  final Uint8List bytes;
  final double version;
  final Endian endian;

  /// 表名 -> (offset, size)。
  final Map<String, Il2CppTable> tables;
  final List<String> warnings;

  final List<Il2CppImageDefinition> imageDefs;
  final List<Il2CppAssemblyDefinition> assemblyDefs;
  final List<Il2CppTypeDefinition> typeDefs;
  final List<Il2CppMethodDefinition> methodDefs;
  final List<Il2CppFieldDefinition> fieldDefs;
  final List<Il2CppParameterDefinition> parameterDefs;
  final List<Il2CppPropertyDefinition> propertyDefs;
  final List<Il2CppStringLiteral> stringLiterals;

  late final _Reader _reader = _Reader(bytes, endian);

  String stringAt(int index) {
    final table = tables['string'];
    if (table == null || table.size <= 0) return '';
    if (index < 0 || index >= table.size) return '';
    return _reader.cstring(table.offset + index, table.offset + table.size);
  }

  String? stringLiteralValue(Il2CppStringLiteral literal) {
    final table = tables['stringLiteralData'];
    if (table == null) return null;
    final start = table.offset + literal.dataIndex;
    if (literal.dataIndex < 0 || start >= table.offset + table.size) {
      return null;
    }
    final length = literal.length > 0
        ? literal.length
        : table.offset + table.size - start;
    final end = (start + length).clamp(start, table.offset + table.size);
    return utf8.decode(
      Uint8List.sublistView(bytes, start, end),
      allowMalformed: true,
    );
  }

  String fullTypeName(Il2CppTypeDefinition type) {
    final namespace = stringAt(type.namespaceIndex);
    final name = stringAt(type.nameIndex);
    return namespace.isEmpty ? name : '$namespace.$name';
  }

  String methodName(Il2CppMethodDefinition method) =>
      stringAt(method.nameIndex);

  /// 某个类型下的方法（按 methodStart/method_count 切表）。
  List<Il2CppMethodDefinition> methodsOf(Il2CppTypeDefinition type) {
    final start = type.methodStart;
    final count = type.methodCount;
    if (start < 0 || count <= 0) return const [];
    final end = (start + count).clamp(0, methodDefs.length);
    if (start >= end) return const [];
    return methodDefs.sublist(start, end);
  }

  List<Il2CppFieldDefinition> fieldsOf(Il2CppTypeDefinition type) {
    final start = type.fieldStart;
    final count = type.fieldCount;
    if (start < 0 || count <= 0) return const [];
    final end = (start + count).clamp(0, fieldDefs.length);
    if (start >= end) return const [];
    return fieldDefs.sublist(start, end);
  }

  static Il2CppMetadata parse(Uint8List bytes) {
    if (bytes.length < 0x40) {
      throw const FormatException('metadata 文件过短');
    }
    final reader = _Reader(bytes, Endian.little);
    final sanity = reader.u32(0);
    if (sanity != magic) {
      throw FormatException(
        'global-metadata.dat magic 不匹配: 0x${sanity.toRadixString(16)}',
      );
    }
    var rawVersion = reader.i32(4);
    if (rawVersion < 0 || rawVersion > 100) {
      throw FormatException('不支持的 metadata version: $rawVersion');
    }
    if (rawVersion < 27 || rawVersion > 31) {
      throw FormatException(
        '目前只支持 metadata version 27–31（该文件为 v$rawVersion）；'
        '更老的版本结构差异较大，需要用 Il2CppDumper 手工处理',
      );
    }

    final versionTenths = rawVersion * 10;
    final warnings = <String>[];

    // 先按该版本应有的字段序列读取 header。
    final layout = _HeaderLayout.forVersion(versionTenths);
    final tables = _readHeaderTables(bytes, reader, layout);
    final tableSpecs = {
      'images': _StructLayout.imageDefinition(versionTenths),
      'assemblies': _StructLayout.assemblyDefinition(versionTenths),
      'typeDefinitions': _StructLayout.typeDefinition(versionTenths),
      'methods': _StructLayout.methodDefinition(versionTenths),
      'fields': _StructLayout.fieldDefinition(versionTenths),
      'parameters': _StructLayout.parameterDefinition(versionTenths),
      'properties': _StructLayout.propertyDefinition(versionTenths),
    };

    final imageDefs = _parseList(
      bytes,
      reader,
      tables['images'],
      tableSpecs['images']!,
      Il2CppImageDefinition._fromReader,
    );
    final assemblyDefs = _parseList(
      bytes,
      reader,
      tables['assemblies'],
      tableSpecs['assemblies']!,
      Il2CppAssemblyDefinition._fromReader,
    );
    final typeDefs = _parseList(
      bytes,
      reader,
      tables['typeDefinitions'],
      tableSpecs['typeDefinitions']!,
      Il2CppTypeDefinition._fromReader,
    );
    final methodDefs = _parseList(
      bytes,
      reader,
      tables['methods'],
      tableSpecs['methods']!,
      Il2CppMethodDefinition._fromReader,
    );
    final fieldDefs = _parseList(
      bytes,
      reader,
      tables['fields'],
      tableSpecs['fields']!,
      Il2CppFieldDefinition._fromReader,
    );
    final parameterDefs = _parseList(
      bytes,
      reader,
      tables['parameters'],
      tableSpecs['parameters']!,
      Il2CppParameterDefinition._fromReader,
    );
    final propertyDefs = _parseList(
      bytes,
      reader,
      tables['properties'],
      tableSpecs['properties']!,
      Il2CppPropertyDefinition._fromReader,
    );
    final literals = _parseList(
      bytes,
      reader,
      tables['stringLiteral'],
      _StructLayout.stringLiteral,
      Il2CppStringLiteral._fromReader,
    );

    if (tables['string'] == null || tables['string']!.size <= 0) {
      warnings.add('缺少 string 表，类型名/方法名可能为空');
    }
    if (imageDefs.isEmpty) {
      warnings.add('image 表为空，可能是加密或裁剪过的 metadata');
    }

    return Il2CppMetadata._(
      bytes: bytes,
      version: versionTenths / 10,
      endian: Endian.little,
      tables: tables,
      warnings: warnings,
      imageDefs: imageDefs,
      assemblyDefs: assemblyDefs,
      typeDefs: typeDefs,
      methodDefs: methodDefs,
      fieldDefs: fieldDefs,
      parameterDefs: parameterDefs,
      propertyDefs: propertyDefs,
      stringLiterals: literals.toList(growable: false),
    );
  }

  static Map<String, Il2CppTable> _readHeaderTables(
    Uint8List bytes,
    _Reader reader,
    _HeaderLayout layout,
  ) {
    final tables = <String, Il2CppTable>{};
    for (final field in layout.fields) {
      final offset = reader.u32(field.offsetOffset);
      final size = reader.i32(field.offsetOffset + 4);
      if (offset == 0 || size <= 0) continue;
      if (offset >= bytes.length) continue;
      var clamped = size;
      if (offset + size > bytes.length) {
        clamped = bytes.length - offset;
      }
      if (clamped <= 0) continue;
      tables[field.name] = Il2CppTable(offset: offset, size: clamped);
    }
    return tables;
  }

  static List<T> _parseList<T>(
    Uint8List bytes,
    _Reader reader,
    Il2CppTable? table,
    _StructLayout layout,
    T Function(_Reader reader, int baseOffset, _StructLayout layout) parse,
  ) {
    if (table == null || table.size <= 0) return const [];
    final count = table.size ~/ layout.size;
    final result = <T>[];
    for (var index = 0; index < count; index++) {
      final base = table.offset + index * layout.size;
      if (base + layout.size > bytes.length) break;
      result.add(parse(reader, base, layout));
    }
    return result;
  }

  /// 生成 dump.cs（不含方法地址；地址需要 Il2CppCodeRegistration，metadata 里没有）。
  /// 导出 Il2CppDumper 风格的 dump.cs。
  ///
  /// [methodRva] 传入后会把方法真实 RVA 写进注释；把它与模块加载基址相加
  /// 就是运行时地址。
  String dumpCSharp({
    bool includeProperties = true,
    int Function(String imageName, Il2CppMethodDefinition method)? methodRva,
  }) {
    final typeImages = <int, String>{};
    for (final image in imageDefs) {
      final imageName = stringAt(image.nameIndex);
      for (
        var index = image.typeStart;
        index < image.typeStart + image.typeCount;
        index++
      ) {
        typeImages[index] = imageName;
      }
    }
    final buffer = StringBuffer()
      ..writeln('// Generated by JsxposedX IL2CPP metadata analyzer')
      ..writeln('// metadata version: $version')
      ..writeln(
        '// images: ${imageDefs.length}, types: ${typeDefs.length}, '
        'methods: ${methodDefs.length}, fields: ${fieldDefs.length}',
      );
    if (methodRva == null) {
      buffer.writeln(
        '// NOTE: method RVAs are not stored in global-metadata.dat; '
        'all RVA fields are -1 in this dump.',
      );
    } else {
      buffer.writeln(
        '// RVA values come from Il2CppCodeRegistration.methodPointers; '
        'runtime address = module base + RVA.',
      );
    }
    buffer.writeln();

    final byNamespace = <String, List<int>>{};
    for (var typeIndex = 0; typeIndex < typeDefs.length; typeIndex++) {
      final namespace = stringAt(typeDefs[typeIndex].namespaceIndex);
      byNamespace.putIfAbsent(namespace, () => []).add(typeIndex);
    }
    final namespaces = byNamespace.keys.toList()..sort();
    for (final namespace in namespaces) {
      if (namespace.isNotEmpty) {
        buffer.writeln('namespace $namespace {');
      }
      final indices = byNamespace[namespace]!
        ..sort(
          (a, b) => stringAt(
            typeDefs[a].nameIndex,
          ).compareTo(stringAt(typeDefs[b].nameIndex)),
        );
      for (final typeIndex in indices) {
        final type = typeDefs[typeIndex];
        final name = stringAt(type.nameIndex);
        final kind = type.isEnum
            ? 'enum'
            : type.isValueType
            ? 'struct'
            : type.isInterface
            ? 'interface'
            : 'class';
        final visibility = type.isPublic ? 'public' : 'internal';
        final modifiers = type.isAbstract && !type.isInterface
            ? ' abstract'
            : '';
        buffer.writeln(
          '    $visibility$modifiers $kind $name  // token=0x${type.token.toRadixString(16).padLeft(8, '0')}',
        );
        buffer.writeln('    {');
        for (final field in fieldsOf(type)) {
          buffer.writeln(
            '        // field: ${stringAt(field.nameIndex)} (typeIndex=${field.typeIndex})',
          );
        }
        if (includeProperties) {
          for (final property in _propertiesOf(type)) {
            buffer.writeln(
              '        // property: ${stringAt(property.nameIndex)}',
            );
          }
        }
        final imageName = typeImages[typeIndex] ?? '';
        for (final method in methodsOf(type)) {
          final rva = methodRva?.call(imageName, method) ?? -1;
          buffer.writeln(
            '        // method: ${stringAt(method.nameIndex)}(params=${method.parameterCount}) '
            'token=0x${method.token.toRadixString(16).padLeft(8, '0')} '
            'slot=${method.slot} flags=0x${method.flags.toRadixString(16)} '
            'RVA: ${rva < 0 ? '-1' : '0x${rva.toRadixString(16)}'}',
          );
        }
        buffer.writeln('    }');
      }
      if (namespace.isNotEmpty) {
        buffer.writeln('}');
      }
      buffer.writeln();
    }
    return buffer.toString();
  }

  /// 某个 typeDef 属于哪个 image（Assembly-CSharp、mscorlib…）。
  String? imageNameForTypeIndex(int typeIndex) {
    for (final image in imageDefs) {
      if (typeIndex >= image.typeStart &&
          typeIndex < image.typeStart + image.typeCount) {
        return stringAt(image.nameIndex);
      }
    }
    return null;
  }

  List<Il2CppPropertyDefinition> _propertiesOf(Il2CppTypeDefinition type) {
    final start = type.propertyStart;
    final count = type.propertyCount;
    if (start < 0 || count <= 0) return const [];
    final end = (start + count).clamp(0, propertyDefs.length);
    if (start >= end) return const [];
    return propertyDefs.sublist(start, end);
  }

  Map<String, dynamic> toJsonSummary() => {
    'version': version,
    'images': imageDefs.length,
    'assemblies': assemblyDefs.length,
    'types': typeDefs.length,
    'methods': methodDefs.length,
    'fields': fieldDefs.length,
    'parameters': parameterDefs.length,
    'properties': propertyDefs.length,
    'stringLiterals': stringLiterals.length,
    'warnings': warnings,
  };

  Map<String, dynamic> toFullJson() => {
    ...toJsonSummary(),
    'imageList': [
      for (final image in imageDefs)
        {
          'name': stringAt(image.nameIndex),
          'assemblyIndex': image.assemblyIndex,
          'typeStart': image.typeStart,
          'typeCount': image.typeCount,
          'token': image.token,
        },
    ],
    'assemblyList': [
      for (final assembly in assemblyDefs)
        {
          'name': stringAt(assembly.name.nameIndex),
          'imageIndex': assembly.imageIndex,
          'version':
              '${assembly.name.major}.${assembly.name.minor}.${assembly.name.build}.${assembly.name.revision}',
        },
    ],
    'classes': [
      for (final type in typeDefs)
        {
          'name': fullTypeName(type),
          'namespace': stringAt(type.namespaceIndex),
          'token': type.token,
          'methods': methodsOf(type)
              .map(
                (method) => {
                  'name': stringAt(method.nameIndex),
                  'token': method.token,
                  'parameterCount': method.parameterCount,
                  'slot': method.slot,
                  'flags': method.flags,
                },
              )
              .toList(),
          'fields': fieldsOf(type)
              .map(
                (field) => {
                  'name': stringAt(field.nameIndex),
                  'typeIndex': field.typeIndex,
                  'token': field.token,
                },
              )
              .toList(),
        },
    ],
  };

  /// classes.csv：类名、命名空间、token、方法数、字段数。
  String buildClassesCsv() {
    final buffer = StringBuffer(
      'namespace,class,token,methods,fields,isEnum,isValueType\n',
    );
    for (final type in typeDefs) {
      final namespace = stringAt(type.namespaceIndex);
      final name = stringAt(type.nameIndex);
      buffer.writeln(
        '"${_csv(namespace)}","${_csv(name)}",'
        '0x${type.token.toRadixString(16)},${type.methodCount},'
        '${type.fieldCount},${type.isEnum},${type.isValueType}',
      );
    }
    return buffer.toString();
  }

  static String _csv(String value) => value.replaceAll('"', '""');

  /// string_literals.json 内容（跳过无法解码的条目）。
  String buildStringLiteralsJson({int maxEntries = 200000}) {
    final buffer = StringBuffer('[');
    var written = 0;
    final dataTable = tables['stringLiteralData'];
    for (final literal in stringLiterals) {
      if (written >= maxEntries) break;
      final value = stringLiteralValue(literal);
      if (value == null) continue;
      if (written > 0) buffer.write(',');
      buffer.write(
        '{"value":${jsonEncode(value)},"dataOffset":'
        '${dataTable == null ? 0 : dataTable.offset + literal.dataIndex},'
        '"length":${literal.length}}',
      );
      written++;
    }
    buffer.write(']');
    return buffer.toString();
  }

  List<({int dataOffset, String value})> searchStringLiterals(
    String needle, {
    int limit = 200,
  }) {
    final lower = needle.toLowerCase();
    final results = <({int dataOffset, String value})>[];
    final dataTable = tables['stringLiteralData'];
    if (dataTable == null) return results;
    for (final literal in stringLiterals) {
      final value = stringLiteralValue(literal);
      if (value == null) continue;
      if (lower.isNotEmpty && !value.toLowerCase().contains(lower)) continue;
      results.add((
        dataOffset: dataTable.offset + literal.dataIndex,
        value: value,
      ));
      if (results.length >= limit) break;
    }
    return results;
  }
}

class Il2CppTable {
  const Il2CppTable({required this.offset, required this.size});

  final int offset;
  final int size;

  @override
  String toString() => 'offset=0x${offset.toRadixString(16)} size=$size';
}

class Il2CppStringLiteral {
  const Il2CppStringLiteral({required this.length, required this.dataIndex});

  final int length;
  final int dataIndex;

  static Il2CppStringLiteral _fromReader(
    _Reader reader,
    int base,
    _StructLayout layout,
  ) => Il2CppStringLiteral(
    length: reader.u32(base),
    dataIndex: reader.i32(base + 4),
  );
}

class Il2CppImageDefinition {
  const Il2CppImageDefinition({
    required this.nameIndex,
    required this.assemblyIndex,
    required this.typeStart,
    required this.typeCount,
    required this.exportedTypeStart,
    required this.exportedTypeCount,
    required this.entryPointIndex,
    required this.token,
    required this.customAttributeStart,
    required this.customAttributeCount,
  });

  final int nameIndex;
  final int assemblyIndex;
  final int typeStart;
  final int typeCount;
  final int exportedTypeStart;
  final int exportedTypeCount;
  final int entryPointIndex;
  final int token;
  final int customAttributeStart;
  final int customAttributeCount;

  static Il2CppImageDefinition _fromReader(
    _Reader reader,
    int base,
    _StructLayout layout,
  ) {
    final offsets = layout.offsets;
    int v(String name) =>
        offsets[name] == null ? 0 : reader.i32(base + offsets[name]!);
    return Il2CppImageDefinition(
      nameIndex: reader.u32(base + offsets['nameIndex']!),
      assemblyIndex: v('assemblyIndex'),
      typeStart: v('typeStart'),
      typeCount: v('typeCount'),
      exportedTypeStart: v('exportedTypeStart'),
      exportedTypeCount: v('exportedTypeCount'),
      entryPointIndex: v('entryPointIndex'),
      token: reader.u32(base + offsets['token']!),
      customAttributeStart: v('customAttributeStart'),
      customAttributeCount: v('customAttributeCount'),
    );
  }
}

class Il2CppAssemblyNameDefinition {
  const Il2CppAssemblyNameDefinition({
    required this.nameIndex,
    required this.cultureIndex,
    required this.publicKeyIndex,
    required this.hashAlg,
    required this.hashLen,
    required this.flags,
    required this.major,
    required this.minor,
    required this.build,
    required this.revision,
    required this.publicKeyToken,
  });

  final int nameIndex;
  final int cultureIndex;
  final int publicKeyIndex;
  final int hashAlg;
  final int hashLen;
  final int flags;
  final int major;
  final int minor;
  final int build;
  final int revision;
  final Uint8List publicKeyToken;
}

class Il2CppAssemblyDefinition {
  const Il2CppAssemblyDefinition({
    required this.imageIndex,
    required this.token,
    required this.referencedAssemblyStart,
    required this.referencedAssemblyCount,
    required this.name,
  });

  final int imageIndex;
  final int token;
  final int referencedAssemblyStart;
  final int referencedAssemblyCount;
  final Il2CppAssemblyNameDefinition name;

  static Il2CppAssemblyDefinition _fromReader(
    _Reader reader,
    int base,
    _StructLayout layout,
  ) {
    final offsets = layout.offsets;
    return Il2CppAssemblyDefinition(
      imageIndex: reader.i32(base + offsets['imageIndex']!),
      token: reader.u32(base + offsets['token']!),
      referencedAssemblyStart: reader.i32(
        base + offsets['referencedAssemblyStart']!,
      ),
      referencedAssemblyCount: reader.i32(
        base + offsets['referencedAssemblyCount']!,
      ),
      name: Il2CppAssemblyNameDefinition(
        nameIndex: reader.u32(base + offsets['aname.nameIndex']!),
        cultureIndex: reader.u32(base + offsets['aname.cultureIndex']!),
        publicKeyIndex: reader.u32(base + offsets['aname.publicKeyIndex']!),
        hashAlg: reader.u32(base + offsets['aname.hash_alg']!),
        hashLen: reader.i32(base + offsets['aname.hash_len']!),
        flags: reader.u32(base + offsets['aname.flags']!),
        major: reader.i32(base + offsets['aname.major']!),
        minor: reader.i32(base + offsets['aname.minor']!),
        build: reader.i32(base + offsets['aname.build']!),
        revision: reader.i32(base + offsets['aname.revision']!),
        publicKeyToken: reader.bytesAt(
          base + offsets['aname.public_key_token']!,
          8,
        ),
      ),
    );
  }
}

class Il2CppTypeDefinition {
  const Il2CppTypeDefinition({
    required this.nameIndex,
    required this.namespaceIndex,
    required this.byvalTypeIndex,
    required this.declaringTypeIndex,
    required this.parentIndex,
    required this.elementTypeIndex,
    required this.genericContainerIndex,
    required this.flags,
    required this.fieldStart,
    required this.methodStart,
    required this.eventStart,
    required this.propertyStart,
    required this.nestedTypesStart,
    required this.interfacesStart,
    required this.vtableStart,
    required this.interfaceOffsetsStart,
    required this.methodCount,
    required this.propertyCount,
    required this.fieldCount,
    required this.eventCount,
    required this.nestedTypeCount,
    required this.vtableCount,
    required this.interfacesCount,
    required this.interfaceOffsetsCount,
    required this.bitfield,
    required this.token,
  });

  final int nameIndex;
  final int namespaceIndex;
  final int byvalTypeIndex;
  final int declaringTypeIndex;
  final int parentIndex;
  final int elementTypeIndex;
  final int genericContainerIndex;
  final int flags;
  final int fieldStart;
  final int methodStart;
  final int eventStart;
  final int propertyStart;
  final int nestedTypesStart;
  final int interfacesStart;
  final int vtableStart;
  final int interfaceOffsetsStart;
  final int methodCount;
  final int propertyCount;
  final int fieldCount;
  final int eventCount;
  final int nestedTypeCount;
  final int vtableCount;
  final int interfacesCount;
  final int interfaceOffsetsCount;
  final int bitfield;
  final int token;

  bool get isValueType => (bitfield & 0x1) == 1;
  bool get isEnum => ((bitfield >> 1) & 0x1) == 1;
  bool get isInterface => (flags & 0x20) != 0;
  bool get isAbstract => (flags & 0x80) != 0;
  bool get isPublic => (flags & 0x7) == 1;
  bool get isSealed => (flags & 0x100) != 0;

  static Il2CppTypeDefinition _fromReader(
    _Reader reader,
    int base,
    _StructLayout layout,
  ) {
    final offsets = layout.offsets;
    int v(String name) => reader.i32(base + offsets[name]!);
    int u(String name) => reader.u32(base + offsets[name]!);
    return Il2CppTypeDefinition(
      nameIndex: u('nameIndex'),
      namespaceIndex: u('namespaceIndex'),
      byvalTypeIndex: v('byvalTypeIndex'),
      declaringTypeIndex: v('declaringTypeIndex'),
      parentIndex: v('parentIndex'),
      elementTypeIndex: v('elementTypeIndex'),
      genericContainerIndex: v('genericContainerIndex'),
      flags: v('flags'),
      fieldStart: v('fieldStart'),
      methodStart: v('methodStart'),
      eventStart: v('eventStart'),
      propertyStart: v('propertyStart'),
      nestedTypesStart: v('nestedTypesStart'),
      interfacesStart: v('interfacesStart'),
      vtableStart: v('vtableStart'),
      interfaceOffsetsStart: v('interfaceOffsetsStart'),
      methodCount: reader.u16(base + offsets['method_count']!),
      propertyCount: reader.u16(base + offsets['property_count']!),
      fieldCount: reader.u16(base + offsets['field_count']!),
      eventCount: reader.u16(base + offsets['event_count']!),
      nestedTypeCount: reader.u16(base + offsets['nested_type_count']!),
      vtableCount: reader.u16(base + offsets['vtable_count']!),
      interfacesCount: reader.u16(base + offsets['interfaces_count']!),
      interfaceOffsetsCount: reader.u16(
        base + offsets['interface_offsets_count']!,
      ),
      bitfield: reader.u32(base + offsets['bitfield']!),
      token: reader.u32(base + offsets['token']!),
    );
  }
}

class Il2CppMethodDefinition {
  const Il2CppMethodDefinition({
    required this.nameIndex,
    required this.declaringType,
    required this.returnType,
    required this.parameterStart,
    required this.genericContainerIndex,
    required this.token,
    required this.flags,
    required this.iflags,
    required this.slot,
    required this.parameterCount,
  });

  final int nameIndex;
  final int declaringType;
  final int returnType;
  final int parameterStart;
  final int genericContainerIndex;
  final int token;
  final int flags;
  final int iflags;
  final int slot;
  final int parameterCount;

  static Il2CppMethodDefinition _fromReader(
    _Reader reader,
    int base,
    _StructLayout layout,
  ) {
    final offsets = layout.offsets;
    return Il2CppMethodDefinition(
      nameIndex: reader.u32(base + offsets['nameIndex']!),
      declaringType: reader.i32(base + offsets['declaringType']!),
      returnType: reader.i32(base + offsets['returnType']!),
      parameterStart: reader.i32(base + offsets['parameterStart']!),
      genericContainerIndex: reader.i32(
        base + offsets['genericContainerIndex']!,
      ),
      token: reader.u32(base + offsets['token']!),
      flags: reader.u16(base + offsets['flags16']!),
      iflags: reader.u16(base + offsets['iflags']!),
      slot: reader.u16(base + offsets['slot']!),
      parameterCount: reader.u16(base + offsets['parameterCount']!),
    );
  }
}

class Il2CppFieldDefinition {
  const Il2CppFieldDefinition({
    required this.nameIndex,
    required this.typeIndex,
    required this.token,
  });

  final int nameIndex;
  final int typeIndex;
  final int token;

  static Il2CppFieldDefinition _fromReader(
    _Reader reader,
    int base,
    _StructLayout layout,
  ) {
    final offsets = layout.offsets;
    return Il2CppFieldDefinition(
      nameIndex: reader.u32(base + offsets['nameIndex']!),
      typeIndex: reader.i32(base + offsets['typeIndex']!),
      token: reader.u32(base + offsets['token']!),
    );
  }
}

class Il2CppParameterDefinition {
  const Il2CppParameterDefinition({
    required this.nameIndex,
    required this.token,
    required this.typeIndex,
  });

  final int nameIndex;
  final int token;
  final int typeIndex;

  static Il2CppParameterDefinition _fromReader(
    _Reader reader,
    int base,
    _StructLayout layout,
  ) {
    final offsets = layout.offsets;
    return Il2CppParameterDefinition(
      nameIndex: reader.u32(base + offsets['nameIndex']!),
      token: reader.u32(base + offsets['token']!),
      typeIndex: reader.i32(base + offsets['typeIndex']!),
    );
  }
}

class Il2CppPropertyDefinition {
  const Il2CppPropertyDefinition({
    required this.nameIndex,
    required this.token,
  });

  final int nameIndex;
  final int token;

  static Il2CppPropertyDefinition _fromReader(
    _Reader reader,
    int base,
    _StructLayout layout,
  ) {
    final offsets = layout.offsets;
    return Il2CppPropertyDefinition(
      nameIndex: reader.u32(base + offsets['nameIndex']!),
      token: reader.u32(base + offsets['token']!),
    );
  }
}

/// metadata header 的字段序列（按版本裁剪）。
class _HeaderLayout {
  const _HeaderLayout(this.fields, this.size);

  final List<_HeaderField> fields;
  final int size;

  factory _HeaderLayout.forVersion(int versionTenths) {
    final specs = _headerFieldSpecs;
    var cursor = 8; // magic + version
    final fields = <_HeaderField>[];
    for (final spec in specs) {
      if (!spec.present(versionTenths)) continue;
      fields.add(_HeaderField(name: spec.name, offsetOffset: cursor));
      cursor += 8;
    }
    return _HeaderLayout(fields, cursor);
  }
}

class _HeaderField {
  const _HeaderField({required this.name, required this.offsetOffset});

  final String name;
  final int offsetOffset;
}

class _FieldSpec {
  const _FieldSpec(this.name, {this.min, this.max});

  final String name;
  final int? min;
  final int? max;

  bool present(int version) =>
      (min == null || version >= min!) && (max == null || version <= max!);
}

final List<_HeaderFieldSpec> _headerFieldSpecs = [
  _HeaderFieldSpec('stringLiteral'),
  _HeaderFieldSpec('stringLiteralData'),
  _HeaderFieldSpec('string'),
  _HeaderFieldSpec('events'),
  _HeaderFieldSpec('properties'),
  _HeaderFieldSpec('methods'),
  _HeaderFieldSpec('parameterDefaultValues'),
  _HeaderFieldSpec('fieldDefaultValues'),
  _HeaderFieldSpec('fieldAndParameterDefaultValueData'),
  _HeaderFieldSpec('fieldMarshaledSizes'),
  _HeaderFieldSpec('parameters'),
  _HeaderFieldSpec('fields'),
  _HeaderFieldSpec('genericParameters'),
  _HeaderFieldSpec('genericParameterConstraints'),
  _HeaderFieldSpec('genericContainers'),
  _HeaderFieldSpec('nestedTypes'),
  _HeaderFieldSpec('interfaces'),
  _HeaderFieldSpec('vtableMethods'),
  _HeaderFieldSpec('interfaceOffsets'),
  _HeaderFieldSpec('typeDefinitions'),
  _HeaderFieldSpec('rgctxEntries', min: 190, max: 241),
  _HeaderFieldSpec('images'),
  _HeaderFieldSpec('assemblies'),
  _HeaderFieldSpec('metadataUsageLists', min: 190, max: 245),
  _HeaderFieldSpec('metadataUsagePairs', min: 190, max: 245),
  _HeaderFieldSpec('fieldRefs', min: 190),
  _HeaderFieldSpec('referencedAssemblies', min: 200),
  _HeaderFieldSpec('attributesInfo', min: 210, max: 272),
  _HeaderFieldSpec('attributeTypes', min: 210, max: 272),
  _HeaderFieldSpec('attributeData', min: 290),
  _HeaderFieldSpec('attributeDataRange', min: 290),
  _HeaderFieldSpec('unresolvedVirtualCallParameterTypes', min: 220),
  _HeaderFieldSpec('unresolvedVirtualCallParameterRanges', min: 220),
  _HeaderFieldSpec('windowsRuntimeTypeNames', min: 230),
  _HeaderFieldSpec('windowsRuntimeStrings', min: 270),
  _HeaderFieldSpec('exportedTypeDefinitions', min: 240),
];

class _HeaderFieldSpec extends _FieldSpec {
  const _HeaderFieldSpec(super.name, {super.min, super.max});
}

class _StructLayout {
  const _StructLayout(this.offsets, this.size);

  final Map<String, int> offsets;
  final int size;

  static _StructLayout _build(List<_FieldSpec> specs, int version) {
    var cursor = 0;
    final offsets = <String, int>{};
    for (final spec in specs) {
      if (!spec.present(version)) continue;
      offsets[spec.name] = cursor;
      cursor += _fieldSizes[spec.name]!;
    }
    return _StructLayout(offsets, cursor);
  }

  static const Map<String, int> _fieldSizes = {
    'nameIndex': 4,
    'namespaceIndex': 4,
    'customAttributeIndex': 4,
    'byvalTypeIndex': 4,
    'byrefTypeIndex': 4,
    'declaringTypeIndex': 4,
    'declaringType': 4,
    'parentIndex': 4,
    'elementTypeIndex': 4,
    'rgctxStartIndex': 4,
    'rgctxCount': 4,
    'genericContainerIndex': 4,
    'delegateWrapperFromManagedToNativeIndex': 4,
    'marshalingFunctionsIndex': 4,
    'ccwFunctionIndex': 4,
    'guidIndex': 4,
    'flags': 4,
    'fieldStart': 4,
    'methodStart': 4,
    'eventStart': 4,
    'propertyStart': 4,
    'nestedTypesStart': 4,
    'interfacesStart': 4,
    'vtableStart': 4,
    'interfaceOffsetsStart': 4,
    'method_count': 2,
    'property_count': 2,
    'field_count': 2,
    'event_count': 2,
    'nested_type_count': 2,
    'vtable_count': 2,
    'interfaces_count': 2,
    'interface_offsets_count': 2,
    'bitfield': 4,
    'token': 4,
    'returnType': 4,
    'returnParameterToken': 4,
    'parameterStart': 4,
    'methodIndex': 4,
    'invokerIndex': 4,
    'delegateWrapperIndex': 4,
    'flags16': 2,
    'iflags': 2,
    'slot': 2,
    'parameterCount': 2,
    'typeIndex': 4,
    'get': 4,
    'set': 4,
    'attrs': 4,
    'assemblyIndex': 4,
    'typeStart': 4,
    'typeCount': 4,
    'exportedTypeStart': 4,
    'exportedTypeCount': 4,
    'entryPointIndex': 4,
    'customAttributeStart': 4,
    'customAttributeCount': 4,
    'imageIndex': 4,
    'referencedAssemblyStart': 4,
    'referencedAssemblyCount': 4,
    'aname.nameIndex': 4,
    'aname.cultureIndex': 4,
    'aname.hashValueIndex': 4,
    'aname.publicKeyIndex': 4,
    'aname.hash_alg': 4,
    'aname.hash_len': 4,
    'aname.flags': 4,
    'aname.major': 4,
    'aname.minor': 4,
    'aname.build': 4,
    'aname.revision': 4,
    'aname.public_key_token': 8,
    'length': 4,
    'dataIndex': 4,
  };

  static _StructLayout typeDefinition(int version) => _build([
    const _FieldSpec('nameIndex'),
    const _FieldSpec('namespaceIndex'),
    const _FieldSpec('customAttributeIndex', max: 240),
    const _FieldSpec('byvalTypeIndex'),
    const _FieldSpec('byrefTypeIndex', max: 245),
    const _FieldSpec('declaringTypeIndex'),
    const _FieldSpec('parentIndex'),
    const _FieldSpec('elementTypeIndex'),
    const _FieldSpec('rgctxStartIndex', max: 241),
    const _FieldSpec('rgctxCount', max: 241),
    const _FieldSpec('genericContainerIndex'),
    const _FieldSpec('delegateWrapperFromManagedToNativeIndex', max: 220),
    const _FieldSpec('marshalingFunctionsIndex', max: 220),
    const _FieldSpec('ccwFunctionIndex', min: 210, max: 220),
    const _FieldSpec('guidIndex', min: 210, max: 220),
    const _FieldSpec('flags'),
    const _FieldSpec('fieldStart'),
    const _FieldSpec('methodStart'),
    const _FieldSpec('eventStart'),
    const _FieldSpec('propertyStart'),
    const _FieldSpec('nestedTypesStart'),
    const _FieldSpec('interfacesStart'),
    const _FieldSpec('vtableStart'),
    const _FieldSpec('interfaceOffsetsStart'),
    const _FieldSpec('method_count'),
    const _FieldSpec('property_count'),
    const _FieldSpec('field_count'),
    const _FieldSpec('event_count'),
    const _FieldSpec('nested_type_count'),
    const _FieldSpec('vtable_count'),
    const _FieldSpec('interfaces_count'),
    const _FieldSpec('interface_offsets_count'),
    const _FieldSpec('bitfield'),
    const _FieldSpec('token', min: 190),
  ], version);

  static _StructLayout methodDefinition(int version) => _build([
    const _FieldSpec('nameIndex'),
    const _FieldSpec('declaringType'),
    const _FieldSpec('returnType'),
    const _FieldSpec('returnParameterToken', min: 310),
    const _FieldSpec('parameterStart'),
    const _FieldSpec('customAttributeIndex', max: 240),
    const _FieldSpec('genericContainerIndex'),
    const _FieldSpec('methodIndex', max: 241),
    const _FieldSpec('invokerIndex', max: 241),
    const _FieldSpec('delegateWrapperIndex', max: 241),
    const _FieldSpec('rgctxStartIndex', max: 241),
    const _FieldSpec('rgctxCount', max: 241),
    const _FieldSpec('token', min: 190),
    const _FieldSpec('flags16'),
    const _FieldSpec('iflags'),
    const _FieldSpec('slot'),
    const _FieldSpec('parameterCount'),
  ], version);

  static _StructLayout fieldDefinition(int version) => _build([
    const _FieldSpec('nameIndex'),
    const _FieldSpec('typeIndex'),
    const _FieldSpec('customAttributeIndex', max: 240),
    const _FieldSpec('token', min: 190),
  ], version);

  static _StructLayout parameterDefinition(int version) => _build([
    const _FieldSpec('nameIndex'),
    const _FieldSpec('token', min: 190),
    const _FieldSpec('customAttributeIndex', max: 240),
    const _FieldSpec('typeIndex'),
  ], version);

  static _StructLayout propertyDefinition(int version) => _build([
    const _FieldSpec('nameIndex'),
    const _FieldSpec('get'),
    const _FieldSpec('set'),
    const _FieldSpec('attrs'),
    const _FieldSpec('customAttributeIndex', max: 240),
    const _FieldSpec('token', min: 190),
  ], version);

  static _StructLayout imageDefinition(int version) => _build([
    const _FieldSpec('nameIndex'),
    const _FieldSpec('assemblyIndex'),
    const _FieldSpec('typeStart'),
    const _FieldSpec('typeCount'),
    const _FieldSpec('exportedTypeStart', min: 240),
    const _FieldSpec('exportedTypeCount', min: 240),
    const _FieldSpec('entryPointIndex'),
    const _FieldSpec('token', min: 190),
    const _FieldSpec('customAttributeStart', min: 241),
    const _FieldSpec('customAttributeCount', min: 241),
  ], version);

  static _StructLayout assemblyDefinition(int version) => _build([
    const _FieldSpec('imageIndex'),
    const _FieldSpec('token', min: 241),
    const _FieldSpec('customAttributeIndex', max: 240),
    const _FieldSpec('referencedAssemblyStart', min: 200),
    const _FieldSpec('referencedAssemblyCount', min: 200),
    const _FieldSpec('aname.nameIndex'),
    const _FieldSpec('aname.cultureIndex'),
    const _FieldSpec('aname.hashValueIndex', max: 243),
    const _FieldSpec('aname.publicKeyIndex'),
    const _FieldSpec('aname.hash_alg'),
    const _FieldSpec('aname.hash_len'),
    const _FieldSpec('aname.flags'),
    const _FieldSpec('aname.major'),
    const _FieldSpec('aname.minor'),
    const _FieldSpec('aname.build'),
    const _FieldSpec('aname.revision'),
    const _FieldSpec('aname.public_key_token'),
  ], version);

  static const _StructLayout stringLiteral = _StructLayout({
    'length': 0,
    'dataIndex': 4,
  }, 8);
}

class _Reader {
  const _Reader(this.bytes, this.endian);

  final Uint8List bytes;
  final Endian endian;

  int u8(int offset) =>
      offset >= 0 && offset < bytes.length ? bytes[offset] : 0;

  int u16(int offset) {
    if (offset < 0 || offset + 2 > bytes.length) return 0;
    return ByteData.sublistView(bytes, offset, offset + 2).getUint16(0, endian);
  }

  int u32(int offset) {
    if (offset < 0 || offset + 4 > bytes.length) return 0;
    return ByteData.sublistView(bytes, offset, offset + 4).getUint32(0, endian);
  }

  int i32(int offset) {
    if (offset < 0 || offset + 4 > bytes.length) return 0;
    return ByteData.sublistView(bytes, offset, offset + 4).getInt32(0, endian);
  }

  Uint8List bytesAt(int offset, int length) {
    if (offset < 0 || offset >= bytes.length || length <= 0) {
      return Uint8List(0);
    }
    final end = (offset + length).clamp(0, bytes.length);
    return Uint8List.sublistView(bytes, offset, end);
  }

  String cstring(int start, int end) {
    if (start < 0 || start >= bytes.length) return '';
    var cursor = start;
    final limit = end < bytes.length ? end : bytes.length;
    while (cursor < limit && bytes[cursor] != 0) {
      cursor++;
    }
    return utf8.decode(
      Uint8List.sublistView(bytes, start, cursor),
      allowMalformed: true,
    );
  }
}

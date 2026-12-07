import 'dart:typed_data';

/// 构造一个 metadata v29 测试样本（结构与 Il2CppDumper 的 v29 布局一致）。
Uint8List buildTestMetadataV29({
  int version = 29,
  bool includeMscorlibImage = false,
}) {
  final strings = _StringPool();
  strings.add('');
  final nsGame = strings.add('Game');
  final gameManager = strings.add('GameManager');
  final update = strings.add('Update');
  final lateUpdate = strings.add('LateUpdate');
  final hp = strings.add('hp');
  final inner = strings.add('Inner');
  final assemblyName = strings.add('Assembly-CSharp');
  final mscorlibName = strings.add('mscorlib');

  const typeDefinitionSize = 88;
  final methodSize = version >= 31 ? 36 : 32;
  const fieldSize = 12;
  const imageSize = 40;
  const assemblySize = 64;

  final typeDefinitions = _TypeDefinitionBuilder()
    ..add(
      nameIndex: gameManager,
      namespaceIndex: nsGame,
      methodStart: 0,
      methodCount: 2,
      fieldStart: 0,
      fieldCount: 1,
      token: 0x02000001,
    )
    ..add(
      nameIndex: inner,
      namespaceIndex: nsGame,
      methodStart: 2,
      methodCount: 0,
      fieldStart: 1,
      fieldCount: 0,
      token: 0x02000002,
      valueType: true,
    );

  final methods = _MethodDefinitionBuilder(version: version)
    ..add(nameIndex: update, token: 0x06000001)
    ..add(nameIndex: lateUpdate, token: 0x06000002);

  final fields = _FieldDefinitionBuilder()
    ..add(nameIndex: hp, token: 0x04000001);

  final images = _ImageDefinitionBuilder()
    ..add(
      nameIndex: assemblyName,
      assemblyIndex: 0,
      typeStart: 0,
      typeCount: 2,
      token: 1,
    );
  if (includeMscorlibImage) {
    images.add(
      nameIndex: mscorlibName,
      assemblyIndex: 0,
      typeStart: 0,
      typeCount: 0,
      token: 2,
    );
  }

  final assemblies = _AssemblyDefinitionBuilder()..add(nameIndex: assemblyName);

  final stringLiteralData = _CStringBlob()
    ..add('Hello')
    ..add('World');
  final literalOffsets = stringLiteralData.offsets;
  final stringLiterals = _StringLiteralBuilder()
    ..add(length: 5, dataIndex: literalOffsets[0])
    ..add(length: 5, dataIndex: literalOffsets[1]);

  // v29 header 字段顺序（硬编码，避免与实现共用同一份表）。
  const headerOrder = <String>[
    'stringLiteral',
    'stringLiteralData',
    'string',
    'events',
    'properties',
    'methods',
    'parameterDefaultValues',
    'fieldDefaultValues',
    'fieldAndParameterDefaultValueData',
    'fieldMarshaledSizes',
    'parameters',
    'fields',
    'genericParameters',
    'genericParameterConstraints',
    'genericContainers',
    'nestedTypes',
    'interfaces',
    'vtableMethods',
    'interfaceOffsets',
    'typeDefinitions',
    'images',
    'assemblies',
    'fieldRefs',
    'referencedAssemblies',
    'attributeData',
    'attributeDataRange',
    'unresolvedVirtualCallParameterTypes',
    'unresolvedVirtualCallParameterRanges',
    'windowsRuntimeTypeNames',
    'windowsRuntimeStrings',
    'exportedTypeDefinitions',
  ];

  final headerSize = 8 + headerOrder.length * 8;
  final builder = _BufferBuilder(headerSize);

  final tables = <String, ({int offset, int size})>{
    'string': builder.append(strings.bytes),
    'stringLiteralData': builder.append(stringLiteralData.bytes),
    'stringLiteral': builder.append(stringLiterals.bytes),
    'typeDefinitions': builder.append(
      typeDefinitions.bytes,
      expectedCount: 2 * typeDefinitionSize,
    ),
    'methods': builder.append(methods.bytes, expectedCount: 2 * methodSize),
    'fields': builder.append(fields.bytes, expectedCount: fieldSize),
    'images': builder.append(
      images.bytes,
      expectedCount: (includeMscorlibImage ? 2 : 1) * imageSize,
    ),
    'assemblies': builder.append(assemblies.bytes, expectedCount: assemblySize),
  };

  final bytes = builder.bytes;
  final data = ByteData.sublistView(bytes);
  data.setUint32(0, 0xFAB11BAF, Endian.little);
  data.setInt32(4, version, Endian.little);
  for (var index = 0; index < headerOrder.length; index++) {
    final table = tables[headerOrder[index]];
    if (table == null) continue;
    final base = 8 + index * 8;
    data.setUint32(base, table.offset, Endian.little);
    data.setInt32(base + 4, table.size, Endian.little);
  }
  return bytes;
}

class _BufferBuilder {
  _BufferBuilder(this._headerSize)
    : _buffer = BytesBuilder(copy: false)..add(Uint8List(_headerSize));

  final int _headerSize;
  final BytesBuilder _buffer;
  int _cursor = 0;

  ({int offset, int size}) append(Uint8List bytes, {int? expectedCount}) {
    final size = bytes.length;
    if (expectedCount != null && expectedCount != size) {
      throw StateError('table size $size != $expectedCount');
    }
    // 8 字节对齐，贴近真实 metadata 布局。
    final padding = (8 - (_cursor % 8)) % 8;
    if (padding > 0) {
      _buffer.add(Uint8List(padding));
      _cursor += padding;
    }
    final offset = _headerSize + _cursor;
    _buffer.add(bytes);
    _cursor += bytes.length;
    return (offset: offset, size: size);
  }

  Uint8List get bytes => _buffer.takeBytes();
}

class _StringPool {
  final BytesBuilder _buffer = BytesBuilder(copy: false);
  final List<int> _offsets = [];
  int length = 0;

  int add(String value) {
    final offset = length;
    final encoded = value.codeUnits;
    _offsets.add(offset);
    _buffer.add(encoded);
    _buffer.addByte(0);
    length += encoded.length + 1;
    return offset;
  }

  Uint8List get bytes => _buffer.takeBytes();
}

class _CStringBlob {
  final BytesBuilder _buffer = BytesBuilder(copy: false);
  final List<int> offsets = [];
  int _length = 0;

  void add(String value) {
    offsets.add(_length);
    final encoded = value.codeUnits;
    _buffer.add(encoded);
    _buffer.addByte(0);
    _length += encoded.length + 1;
  }

  Uint8List get bytes => _buffer.takeBytes();
}

class _TypeDefinitionBuilder {
  final List<Uint8List> _items = [];

  Uint8List get bytes {
    final builder = BytesBuilder(copy: false);
    for (final item in _items) {
      builder.add(item);
    }
    return builder.takeBytes();
  }

  void add({
    required int nameIndex,
    required int namespaceIndex,
    required int methodStart,
    required int methodCount,
    required int fieldStart,
    required int fieldCount,
    required int token,
    bool valueType = false,
  }) {
    final bytes = Uint8List(88);
    final data = ByteData.sublistView(bytes);
    data.setUint32(0, nameIndex, Endian.little);
    data.setUint32(4, namespaceIndex, Endian.little);
    data.setInt32(8, 0, Endian.little); // byvalTypeIndex
    data.setInt32(12, -1, Endian.little); // declaringTypeIndex
    data.setInt32(16, -1, Endian.little); // parentIndex
    data.setInt32(20, -1, Endian.little); // elementTypeIndex
    data.setInt32(24, -1, Endian.little); // genericContainerIndex
    data.setUint32(28, 1, Endian.little); // flags: public
    data.setInt32(32, fieldStart, Endian.little);
    data.setInt32(36, methodStart, Endian.little);
    data.setInt32(40, 0, Endian.little); // eventStart
    data.setInt32(44, 0, Endian.little); // propertyStart
    data.setInt32(48, 0, Endian.little); // nestedTypesStart
    data.setInt32(52, 0, Endian.little); // interfacesStart
    data.setInt32(56, 0, Endian.little); // vtableStart
    data.setInt32(60, 0, Endian.little); // interfaceOffsetsStart
    data.setUint16(64, methodCount, Endian.little);
    data.setUint16(66, 0, Endian.little); // propertyCount
    data.setUint16(68, fieldCount, Endian.little);
    data.setUint16(70, 0, Endian.little); // eventCount
    data.setUint16(72, 0, Endian.little);
    data.setUint16(74, 0, Endian.little);
    data.setUint16(76, 0, Endian.little);
    data.setUint16(78, 0, Endian.little);
    data.setUint32(80, valueType ? 1 : 0, Endian.little);
    data.setUint32(84, token, Endian.little);
    _items.add(bytes);
  }
}

class _MethodDefinitionBuilder {
  _MethodDefinitionBuilder({required this.version});

  final int version;
  final List<Uint8List> _items = [];

  Uint8List get bytes {
    final builder = BytesBuilder(copy: false);
    for (final item in _items) {
      builder.add(item);
    }
    return builder.takeBytes();
  }

  void add({required int nameIndex, required int token}) {
    final v31 = version >= 31;
    final bytes = Uint8List(v31 ? 36 : 32);
    final data = ByteData.sublistView(bytes);
    data.setUint32(0, nameIndex, Endian.little);
    data.setInt32(4, 0, Endian.little); // declaringType
    data.setInt32(8, 0, Endian.little); // returnType
    if (v31) {
      data.setInt32(12, 0, Endian.little); // returnParameterToken
    }
    data.setInt32(v31 ? 16 : 12, 0, Endian.little); // parameterStart
    data.setInt32(v31 ? 20 : 16, -1, Endian.little); // genericContainerIndex
    data.setUint32(v31 ? 24 : 20, token, Endian.little);
    data.setUint16(v31 ? 28 : 24, 6, Endian.little); // flags: public
    data.setUint16(v31 ? 30 : 26, 0, Endian.little);
    data.setUint16(v31 ? 32 : 28, 0xffff, Endian.little); // slot
    data.setUint16(v31 ? 34 : 30, 0, Endian.little); // parameterCount
    _items.add(bytes);
  }
}

class _FieldDefinitionBuilder {
  final List<Uint8List> _items = [];

  Uint8List get bytes {
    final builder = BytesBuilder(copy: false);
    for (final item in _items) {
      builder.add(item);
    }
    return builder.takeBytes();
  }

  void add({required int nameIndex, required int token}) {
    final bytes = Uint8List(12);
    final data = ByteData.sublistView(bytes);
    data.setUint32(0, nameIndex, Endian.little);
    data.setInt32(4, 0, Endian.little);
    data.setUint32(8, token, Endian.little);
    _items.add(bytes);
  }
}

class _ImageDefinitionBuilder {
  final List<Uint8List> _items = [];

  Uint8List get bytes {
    final builder = BytesBuilder(copy: false);
    for (final item in _items) {
      builder.add(item);
    }
    return builder.takeBytes();
  }

  void add({
    required int nameIndex,
    required int assemblyIndex,
    required int typeStart,
    required int typeCount,
    required int token,
  }) {
    final bytes = Uint8List(40);
    final data = ByteData.sublistView(bytes);
    data.setUint32(0, nameIndex, Endian.little);
    data.setInt32(4, assemblyIndex, Endian.little);
    data.setInt32(8, typeStart, Endian.little);
    data.setUint32(12, typeCount, Endian.little);
    data.setInt32(16, 0, Endian.little);
    data.setUint32(20, 0, Endian.little);
    data.setInt32(24, -1, Endian.little); // entryPointIndex
    data.setUint32(28, token, Endian.little);
    data.setInt32(32, 0, Endian.little);
    data.setUint32(36, 0, Endian.little);
    _items.add(bytes);
  }
}

class _AssemblyDefinitionBuilder {
  final List<Uint8List> _items = [];

  Uint8List get bytes {
    final builder = BytesBuilder(copy: false);
    for (final item in _items) {
      builder.add(item);
    }
    return builder.takeBytes();
  }

  void add({required int nameIndex}) {
    final bytes = Uint8List(64);
    final data = ByteData.sublistView(bytes);
    data.setInt32(0, 0, Endian.little); // imageIndex
    data.setUint32(4, 0, Endian.little); // token
    data.setInt32(8, 0, Endian.little); // referencedAssemblyStart
    data.setInt32(12, 0, Endian.little); // referencedAssemblyCount
    data.setUint32(16, nameIndex, Endian.little);
    data.setUint32(20, 0, Endian.little); // culture
    data.setUint32(24, 0, Endian.little); // publicKey
    data.setUint32(28, 0, Endian.little); // hash_alg
    data.setInt32(32, 0, Endian.little); // hash_len
    data.setUint32(36, 0, Endian.little); // flags
    data.setInt32(40, 1, Endian.little); // major
    data.setInt32(44, 2, Endian.little); // minor
    data.setInt32(48, 3, Endian.little); // build
    data.setInt32(52, 4, Endian.little); // revision
    _items.add(bytes);
  }
}

class _StringLiteralBuilder {
  final BytesBuilder _buffer = BytesBuilder(copy: false);

  Uint8List get bytes => _buffer.takeBytes();

  void add({required int length, required int dataIndex}) {
    final bytes = Uint8List(8);
    final data = ByteData.sublistView(bytes);
    data.setUint32(0, length, Endian.little);
    data.setInt32(4, dataIndex, Endian.little);
    _buffer.add(bytes);
  }
}

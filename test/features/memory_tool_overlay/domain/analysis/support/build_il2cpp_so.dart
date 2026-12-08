import 'dart:typed_data';

/// 合成一个包含 Il2CppDumper 所需引用链的 `libil2cpp.so` 测试样本。
///
/// 布局（ELF64 / AArch64 / ET_DYN，两个 PT_LOAD）：
/// - 0x0000..0x2000  R|X：ELF 头、`mscorlib.dll` / `Assembly-CSharp.dll` 字符串、方法指针表
/// - 0x2000..0x4000  R|W：codeGenModules 数组、Il2CppCodeGenModule 结构、Il2CppCodeRegistration
///
/// 引用链：`mscorlib.dll` 字符串 ← 模块名指针 ← codeGenModules 数组 ← CodeRegistration。
class TestIl2CppLayout {
  static const int mscorlibNameVa = 0x400;
  static const int assemblyCSharpNameVa = 0x420;
  static const int assemblyMethodPointersVa = 0x800;
  static const int mscorlibMethodPointersVa = 0x820;
  static const int moduleArrayVa = 0x2100;
  static const int assemblyModuleVa = 0x2200;
  static const int mscorlibModuleVa = 0x2220;
  static const int codeRegistrationVa = 0x2300;
  static const int codeGenModulesCountVa = codeRegistrationVa + 13 * 8;
  static const int codeGenModulesVa = codeRegistrationVa + 14 * 8;
  static const List<int> assemblyMethodPointers = [0x1800, 0x1810];
  static const List<int> mscorlibMethodPointers = [0x1850];
}

Uint8List buildTestIl2CppSo() {
  final bytes = Uint8List(0x4000);
  final data = ByteData.sublistView(bytes);

  void writeCString(int offset, String value) {
    final encoded = value.codeUnits;
    for (var index = 0; index < encoded.length; index++) {
      bytes[offset + index] = encoded[index];
    }
  }

  void writePointer(int offset, int value) {
    data.setUint64(offset, value, Endian.little);
  }

  // ── ehdr ──
  bytes[0] = 0x7f;
  bytes[1] = 0x45;
  bytes[2] = 0x4c;
  bytes[3] = 0x46;
  bytes[4] = 2; // ELFCLASS64
  bytes[5] = 1; // LE
  bytes[6] = 1;
  data.setUint16(16, 3, Endian.little); // ET_DYN
  data.setUint16(18, 183, Endian.little); // EM_AARCH64
  data.setUint32(20, 1, Endian.little);
  data.setUint64(32, 0x40, Endian.little); // phoff
  data.setUint64(40, 0, Endian.little); // shoff
  data.setUint16(52, 64, Endian.little);
  data.setUint16(54, 56, Endian.little);
  data.setUint16(56, 2, Endian.little); // phnum
  data.setUint16(58, 0, Endian.little);
  data.setUint16(60, 0, Endian.little); // shnum
  data.setUint16(62, 0, Endian.little);

  void writeProgramHeader(
    int index, {
    required int flags,
    required int offset,
    required int vaddr,
    required int size,
  }) {
    final base = 0x40 + index * 56;
    data.setUint32(base, 1, Endian.little); // PT_LOAD
    data.setUint32(base + 4, flags, Endian.little);
    data.setUint64(base + 8, offset, Endian.little);
    data.setUint64(base + 16, vaddr, Endian.little);
    data.setUint64(base + 24, vaddr, Endian.little);
    data.setUint64(base + 32, size, Endian.little);
    data.setUint64(base + 40, size, Endian.little);
    data.setUint64(base + 48, 0x1000, Endian.little);
  }

  writeProgramHeader(0, flags: 5, offset: 0, vaddr: 0, size: 0x2000);
  writeProgramHeader(1, flags: 6, offset: 0x2000, vaddr: 0x2000, size: 0x2000);

  // ── 可执行段：字符串与方法指针表 ──
  writeCString(TestIl2CppLayout.mscorlibNameVa, 'mscorlib.dll\u0000');
  writeCString(
    TestIl2CppLayout.assemblyCSharpNameVa,
    'Assembly-CSharp.dll\u0000',
  );
  for (
    var index = 0;
    index < TestIl2CppLayout.assemblyMethodPointers.length;
    index++
  ) {
    writePointer(
      TestIl2CppLayout.assemblyMethodPointersVa + index * 8,
      TestIl2CppLayout.assemblyMethodPointers[index],
    );
  }
  for (
    var index = 0;
    index < TestIl2CppLayout.mscorlibMethodPointers.length;
    index++
  ) {
    writePointer(
      TestIl2CppLayout.mscorlibMethodPointersVa + index * 8,
      TestIl2CppLayout.mscorlibMethodPointers[index],
    );
  }

  // ── 数据段：模块结构、模块数组、CodeRegistration ──
  void writeModule(
    int va, {
    required int nameVa,
    required int count,
    required int pointersVa,
  }) {
    writePointer(va, nameVa);
    writePointer(va + 8, count);
    writePointer(va + 16, pointersVa);
  }

  writeModule(
    TestIl2CppLayout.assemblyModuleVa,
    nameVa: TestIl2CppLayout.assemblyCSharpNameVa,
    count: TestIl2CppLayout.assemblyMethodPointers.length,
    pointersVa: TestIl2CppLayout.assemblyMethodPointersVa,
  );
  writeModule(
    TestIl2CppLayout.mscorlibModuleVa,
    nameVa: TestIl2CppLayout.mscorlibNameVa,
    count: TestIl2CppLayout.mscorlibMethodPointers.length,
    pointersVa: TestIl2CppLayout.mscorlibMethodPointersVa,
  );
  writePointer(
    TestIl2CppLayout.moduleArrayVa,
    TestIl2CppLayout.assemblyModuleVa,
  );
  writePointer(
    TestIl2CppLayout.moduleArrayVa + 8,
    TestIl2CppLayout.mscorlibModuleVa,
  );
  writePointer(TestIl2CppLayout.codeGenModulesCountVa, 2);
  writePointer(
    TestIl2CppLayout.codeGenModulesVa,
    TestIl2CppLayout.moduleArrayVa,
  );

  return bytes;
}

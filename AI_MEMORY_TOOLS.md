# AI memory-analysis toolkit

Bộ công cụ mở rộng cho **AI chat của Memory Tool** (JsxposedX): dump file thật, phân tích
module/ELF, đọc `global-metadata.dat` kiểu Il2CppDumper, tìm kiếm nâng cao và trình sửa
code đa ngôn ngữ (C#, C++, Java, Rust).

Toàn bộ tool nằm trong `lib/features/memory_tool_overlay/domain/analysis/` và được đăng ký
vào cùng catalog với các tool memory hiện có (`memory_overlay_tools_v6`).

## 1. File / dump

| Tool | Việc nó làm |
| --- | --- |
| `read_proc_maps` | Đọc `/proc/<pid>/maps` đầy đủ: offset, dev, inode, perms, path |
| `get_modules` | Nguồn sự thật duy nhất về module: base, size, file size, inode, `(deleted)`, các segment |
| `dump_module_to_file` | Gom **toàn bộ** mapping của module và tái tạo layout ELF theo `p_offset` (chỗ trống = 0) |
| `dump_memory_region_to_file` | Dump một khoảng địa chỉ bất kỳ, khoảng không map được ghi 0 |
| `read_file` / `write_file` / `list_dir` | Đọc/ghi file thật, có `offset`, `maxBytes`, `hex`/`utf8`/`base64` |
| `pull_file_to_host` | Copy file ra `/sdcard/Download/JsxposedX` (tương đương `adb pull`) + sha256 |
| `list_open_files` | fd → target, kèm cờ `(deleted)` |
| `list_threads` | tid, state, tên, CPU tick, `wchan`, syscall |

> Với `libil2cpp.so` bị chia 3 cụm mapping (171 MB + 110 MB + data), **không** dump từng
> vùng rồi ghép tay. Dùng `dump_module_to_file(rebuildElfLayout=true)` để file kết quả có
> offset đúng như ELF gốc.

Dump chạy qua `dd /proc/<pid>/mem` (root, ghi trực tiếp, không đẩy byte qua chat) và tự
động rơi về chế độ đọc từng chunk nếu `dd` không dùng được. Trang bị đọc lỗi: các page
không đọc được sẽ được ghi 0 và báo lại trong `unreadableRanges`.

## 2. ELF / symbol

`get_elf_header`, `get_elf_segments`, `get_elf_sections`, `list_exports`, `list_imports`,
`resolve_symbol`, `rva_to_address`, `address_to_rva`.

- ELF được đọc **theo nhu cầu**: chỉ header, program header, section header, `shstrtab`,
  dynsym/dynstr — không nạp cả file 170 MB vào RAM.
- `list_exports filter="il2cpp_"` là cách nhanh nhất để lấy địa chỉ `il2cpp_init`,
  `il2cpp_domain_get`, `il2cpp_class_from_name`, … mà không cần disassembly mò.
- `rva_to_address` / `address_to_rva` xử lý segment không liên tục qua `p_vaddr`.

## 3. IL2CPP metadata (kiểu Il2CppDumper)

| Tool | Việc nó làm |
| --- | --- |
| `parse_global_metadata` | Parse header + bảng image/assembly/type/method/field/string literal |
| `dump_il2cpp` | Xuất `dump.cs`, `classes.csv`, `metadata.json`, `string_literals.json` |
| `list_il2cpp_classes` | Liệt kê class (namespace, token, số method/field) |
| `list_il2cpp_methods` | Method của một class: tên, token, param count, slot |
| `scan_string_literals` | Tìm string literal theo substring, trả metadata data offset |

Đường dẫn metadata được tự dò cho package hiện tại, gồm cả
`/data/data/<pkg>/files/il2cpp/Metadata/global-metadata.dat` và bản nằm trong APK
(`assets/bin/Data/Managed/Metadata/global-metadata.dat`). Có thể truyền `path` thủ công.

Giới hạn đã biết:

- Hỗ trợ metadata **version 27–31** (Unity 2021 → Unity 6). Bản cũ hơn (v24 trở xuống)
  cấu trúc khác, cần Il2CppDumper gốc.
- `global-metadata.dat` **không chứa method RVA**. Muốn có địa chỉ hàm cần
  `Il2CppCodeRegistration` trong `libil2cpp.so`; bản này chưa auto-detect cấu trúc đó nên
  `dump.cs` ghi RVA = -1. Dùng `resolve_symbol`/`list_exports` để lấy địa chỉ các hàm
  export, và `add_memory_breakpoint` để bám vào vùng code tương ứng.
- Metadata bị mã hoá section sẽ không parse được (báo lỗi magic/version rõ ràng).

## 4. Tìm kiếm & tiện ích

`hex_dump`, `get_memory_region_perms`, `search_string_pattern` (text/hex wildcard/regex),
`search_pointer_to`, `scan_unicode_strings`, `snapshot_region`, `diff_snapshot`,
`get_breakpoint_hit_context`.

- Scan mặc định có ngân sách **64 MB** (`maxScanBytes`) để không treo máy; thu hẹp bằng
  `scope=module` hoặc `scope=range`.
- `snapshot_region` + `diff_snapshot` dùng cho unknown-value scan trên struct.
- `get_breakpoint_hit_context` trả PC, module + RVA, instruction, disassembly quanh PC và
  trạng thái thread. **Register/backtrace chưa có** — engine native hiện chỉ ghi PC và
  thread id; cần mở rộng ptrace để có đủ X0–X30/SP/LR.

## 5. Trình sửa code cho AI (C# / C++ / Java / Rust)

| Tool | Việc nó làm |
| --- | --- |
| `code_workspace_list` | Liệt kê file trong workspace |
| `code_workspace_read` | Đọc kèm số dòng, phân trang |
| `code_workspace_write` | Tạo/ghi đè file, tự tạo thư mục |
| `code_workspace_patch` | Thay thế chính xác một đoạn; bắt buộc khớp duy nhất nếu không có `occurrence`/`replaceAll` |
| `code_workspace_delete` | Xoá file |
| `code_workspace_export` | Xuất ra `/sdcard/Download/JsxposedX/code/` |

Workspace nằm trong thư mục dữ liệu ứng dụng (`JsxposedX/code_workspace`). Đường dẫn
tuyệt đối và `..` bị chặn. Editor trong app đã thêm syntax highlight cho **C#** và
**Rust** (`cs`, `rs`).

## 6. Quy trình gợi ý cho một game Unity IL2CPP

```text
1. get_modules(nameFilter="il2cpp")
2. dump_module_to_file(moduleName="libil2cpp.so", rebuildElfLayout=true)
3. pull_file_to_host(path="<đường dẫn dump>")
4. parse_global_metadata()            # tự dò global-metadata.dat của package
5. dump_il2cpp()                      # dump.cs + classes.csv + string_literals.json
6. list_exports(module="libil2cpp.so", filter="il2cpp_")
7. resolve_symbol(module="libil2cpp.so", symbol="il2cpp_class_from_name")
```

Mọi tool trả đường dẫn tuyệt đối trên thiết bị; mở trực tiếp bằng file manager hoặc dùng
`pull_file_to_host` để lấy ra ngoài.

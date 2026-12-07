# JsxposedX

- Mặc định: [`README.md`](README.md)
- Tài liệu tiếng Trung: [`README_CN.md`](README_CN.md)
- Tiếng Việt: [README_VI.md](README_VI.md)
- Bản phát hành: [`Download`](https://jsxposed.org)
  
JsxposedX là một ứng dụng Flutter Android dành cho quy trình làm việc với Xposed/LSPosed và Frida. Ứng dụng kết hợp
  lớp giao diện Flutter với các hook Xposed phía Android, tích hợp dịch vụ LSPosed, các mô-đun cầu nối
  native, cấu hình chạy IDE dùng chung và các script cài đặt/gỡ lỗi dựa trên PowerShell.


Dự án này từ lâu luôn theo đuổi chia sẻ miễn phí và mã nguồn mở, nhằm hạ thấp ngưỡng học tập và thúc đẩy trao đổi kỹ thuật tích cực.

Dự án này là một công cụ nghiên cứu kỹ thuật mã nguồn mở, chỉ được dùng cho các mục đích hợp pháp như gỡ lỗi phần mềm, phân tích chương trình, tìm hiểu cơ chế bộ nhớ, kiểm thử phát triển và nghiên cứu trong môi trường được ủy quyền.

Tác giả phát triển và công bố dự án này nhằm thúc đẩy trao đổi và học tập kỹ thuật, không hỗ trợ gian lận, vượt qua cơ chế bảo vệ, cũng như không hướng dẫn việc sử dụng trái pháp luật.

Nghiêm cấm các hành vi sử dụng sau:
• Gian lận trong game trực tuyến, tạo plugin và các thao tác tự động trái pháp luật
• Can thiệp vào hoạt động bình thường của máy chủ hoặc máy khách
• Tự ý sửa đổi dữ liệu của chương trình bên thứ ba
• Phá hoại sự công bằng trong cạnh tranh
• Mọi hình thức sử dụng vi phạm pháp luật, quy định hoặc quy tắc của nền tảng

Tuyên bố trách nhiệm:

Người dùng cần đảm bảo việc sử dụng của mình tuân thủ pháp luật, quy định địa phương và các điều khoản dịch vụ liên quan. Mọi hậu quả trực tiếp hoặc gián tiếp phát sinh từ việc sử dụng, phát tán và phát triển thứ cấp dự án này do người dùng tự chịu và không liên quan đến tác giả.

Lưu ý về mã nguồn mở:

Việc công khai mã nguồn của dự án này không khuyến khích lạm dụng. Mọi hành vi sửa đổi, phân phối, thương mại hóa hoặc sử dụng trái pháp luật của bất kỳ bên thứ ba nào dựa trên dự án này đều không liên quan đến lập trường của tác giả gốc.

Tác giả bảo lưu quyền:

Tác giả có quyền từ chối hỗ trợ đối với mọi hành vi sử dụng vi phạm, và có thể điều chỉnh, tạm ngừng hoặc chấm dứt nội dung công khai của dự án bất cứ lúc nào.

Khi tiếp tục sử dụng dự án này, bạn được xem là đã đọc và đồng ý với tuyên bố này.

Định hướng của tính năng AI

Các chức năng AI tích hợp sẵn của dự án này chỉ được dùng làm mô-đun hỗ trợ thông minh đa dụng, chủ yếu phục vụ các tình huống như phân tích dữ liệu, diễn giải nội dung, sàng lọc kết quả, sắp xếp thông tin, hướng dẫn thao tác, học tập và nghiên cứu, nhằm nâng cao hiệu quả và trải nghiệm của người dùng.

Các chức năng AI là dịch vụ hỗ trợ và không trực tiếp tham gia vào việc điều khiển hoạt động, phá hủy dữ liệu, vượt qua quyền hạn, thực thi gian lận hoặc các thao tác trái pháp luật khác đối với bất kỳ chương trình mục tiêu nào.

Mô tả giao diện tích hợp sẵn

Để thuận tiện cho người dùng, dự án này cung cấp dịch vụ truy cập giao diện AI mặc định. Người dùng cũng có thể cấu hình và sử dụng các giao diện dịch vụ AI của bên thứ ba có được một cách hợp pháp theo nhu cầu của mình, và dự án này không đặt ra giới hạn bắt buộc nào.

Mô tả về chi phí

Nếu một số chức năng AI liên quan đến tài nguyên máy chủ, chi phí gọi mô hình, mức tiêu thụ sức mạnh tính toán hoặc phí giao diện, nhóm dự án có thể thu chi phí hợp lý cho các dịch vụ liên quan. Khoản phí này chỉ tương ứng với mức tiêu thụ tài nguyên dịch vụ AI và không đại diện cho sự ủng hộ hay khoản thu đối với bất kỳ hành vi sử dụng vi phạm nào.

Miễn trừ trách nhiệm về kết quả đầu ra

Nội dung do AI tạo ra được sinh tự động dựa trên mô hình và có thể chứa lỗi, thiếu sót, sai lệch hoặc không phù hợp với một số tình huống cụ thể; nội dung này chỉ mang tính tham khảo. Người dùng cần tự đánh giá và chịu trách nhiệm về việc sử dụng cuối cùng.

Quy định sử dụng

Nghiêm cấm sử dụng các tính năng AI của dự án này để thực hiện các hành vi sau:
• Tạo plugin, hỗ trợ gian lận và các thao tác tự động trái pháp luật
• Xâm nhập, tấn công hoặc can thiệp vào hệ thống của bên thứ ba
• Xâm phạm quyền và lợi ích hợp pháp của người khác
• Vi phạm pháp luật, quy định và quy tắc của nền tảng

Quy kết trách nhiệm

Mọi hành động và hậu quả do người dùng thực hiện dựa trên các chức năng AI của dự án này do người dùng tự chịu và không liên quan đến tác giả dự án.

Lập trường của tác giả

Tác giả luôn ủng hộ việc sử dụng công nghệ AI trong các tình huống nghiên cứu học tập và nâng cao hiệu suất một cách hợp pháp, chính đáng và tích cực, đồng thời phản đối mọi hành vi lạm dụng.
## Tổng quan dự án

- Tên ứng dụng: `JsxposedX`
- Ngôn ngữ: tiếng Trung giản thể, tiếng Anh và tiếng Việt
- Các tab chính: `Home`, `Project`, `Repository`, `Settings`
- Các thẻ trạng thái ở Home: `AI`, `Root`, `Xposed`, `Frida`, `Zygisk module`
- Các mục dự án: `Quick Functions`, `AI Reverse`, `Xposed Project`, `Frida Project`

## Tính năng chính

- Các trang dự án Xposed, trình soạn thảo mã và trình soạn thảo trực quan
- Các trang dự án Frida, quản lý script, chuyển đổi mục tiêu, gói hook và trình soạn thảo
- Trang AI Reverse với trò chuyện AI, ngữ cảnh APK và các công cụ phân tích SO
- Quick Functions cho các công tắc thường dùng liên quan đến hook
- Nhật ký kiểm tra mã hóa và trình soạn thảo JS
- Các trang phân tích SO với `ELF Info`, `Exports`, `Imports`, `JNI`, `Strings` và `Sections`
- AI Memory Tool: dump module/ELF ra file, `pull_file_to_host`, phân tích IL2CPP metadata
  (dump.cs / classes.csv / string literals) và trình sửa code C#/C++/Java/Rust — xem
  [`docs/ai-memory-tools.md`](AI_MEMORY_TOOLS.md)
- Tài liệu hướng dẫn tích hợp sẵn trong `assets/raws/JsxposedX_API.md`, `assets/raws/JsxposedX_API_en.md`,
  `assets/raws/Frida_API.md` và `assets/raws/Frida_API_en.md`
- Tab `Repository` hiện chỉ là trang giữ chỗ

## Kho mã liên quan

- Kho mô-đun Frida: [`dugongzi/jsxposedx-frida`](https://github.com/dugongzi/jsxposedx-frida)

## Quick Functions

Các khóa quick-function hiện có trong mã:

- `injectTip`
- `removeScreenshotDetection`
- `removeDialogs`
- `removeCaptureDetection`
- `modifiedVersion`
- `hideXposed`
- `hideRoot`
- `hideApps`
- `algorithmicTracking`

## Vì sao quy trình build và gỡ lỗi khác với một ứng dụng Flutter thông thường

Kho mã này không chỉ là một dự án giao diện Flutter.

- `android/app/src/main/AndroidManifest.xml` khai báo siêu dữ liệu mô-đun Xposed
- `android/app/src/api100/` và `android/app/src/api101/` mỗi thư mục chứa một lớp vỏ Xposed mỏng
- `android/app/src/api100/assets/xposed_init` trỏ tới `com.jsxposed.x.MainHook`
- `android/app/src/api100/resources/META-INF/xposed/module.prop` mô tả lớp vỏ `api100`
- `android/app/src/api101/resources/META-INF/xposed/module.prop` mô tả lớp vỏ `api101`
- `android/app/src/main/` giữ giao diện Flutter dùng chung, lõi hook và mã cầu nối native
- `android/app/src/main/kotlin/com/jsxposed/x/App.kt` khởi tạo dịch vụ LSPosed
- `android/app/src/main/kotlin/com/jsxposed/x/NativeProvider.kt` đăng ký các mô-đun cầu nối native cho
  `Pinia`, `StatusManagement`, `App`, `Project`, `ApkAnalysis`, `SoAnalysis`, `LSPosed` và
  `ZygiskFrida`

Do đó, việc cài đặt và kiểm chứng liên quan đến cả phía Android/Xposed lẫn phía
Flutter.

## Yêu cầu

- Flutter SDK
- Android SDK và `adb`
- Windows PowerShell cho các script dùng chung trong kho mã này
- Môi trường kiểm thử đã root cho các quy trình Xposed/LSPosed
- Môi trường Zygisk/Frida cho các quy trình Frida

## Các thư mục chính

- `lib/`: giao diện Flutter, route, provider và các trang tính năng
- `lib/pigeons/`: định nghĩa cầu nối Pigeon
- `lib/generated/`: mã cầu nối Dart được sinh tự động
- `android/app/src/main/kotlin/com/jsxposed/x/`: mã Android dùng chung, lõi hook và các triển khai
  cầu nối native
- `android/app/src/api100/`: lớp vỏ `api100`, các lớp điểm vào và tài nguyên mô-đun
- `android/app/src/api101/`: lớp vỏ `api101`, các lớp điểm vào và tài nguyên mô-đun
- `.buildScript/`: script PowerShell cho Windows và script shell cho macOS/Linux dùng để sinh mã và cài đặt bản gỡ lỗi
- `.idea/runConfigurations/`: cấu hình chạy IDE dùng chung

## Cấu hình chạy IDE dùng chung

Kho mã này commit thư mục `.idea/runConfigurations/`.

Sau khi clone, các IDE JetBrains có thể tải các cấu hình chạy dùng chung sau:

- `watch_pigeons` -> chạy `.buildScript/pigen_watch.ps1` trên Windows hoặc `.buildScript/pigen_watch.sh` trên macOS/Linux
- `build_for_xposed_type` -> chạy `.buildScript/run_install_debug.ps1 -SkipAttach`

## Sinh mã Pigeon

`.buildScript/pigen_watch.ps1` và `.buildScript/pigen_watch.sh` theo dõi `lib/pigeons/**/*.dart` và:

- sinh các tệp cầu nối Dart vào `lib/generated`
- sinh các tệp cầu nối Kotlin trong `android/app/src/main/kotlin/...`
- tạo các tệp mẫu `*NativeImpl.kt` khi chúng chưa tồn tại

Chạy từ thư mục gốc của kho mã:

```powershell
.\.buildScript\pigen_watch.ps1
```

Trên macOS/Linux:

```bash
./.buildScript/pigen_watch.sh
```

Để sinh mã một lần mà không khởi động trình theo dõi:

```bash
./.buildScript/pigen_watch.sh --once
```

## Script cài đặt bản gỡ lỗi

`.buildScript/run_install_debug.ps1` và `.buildScript/run_install_debug.sh` là các script cài đặt bản gỡ lỗi trong kho mã này.

Script này:

- mặc định chạy `:app:installDebug`, tác vụ này được ánh xạ tới `api100Debug`
- đồng bộ `versionName` và `versionCode` từ `pubspec.yaml` vào `android/local.properties`
- xác định thiết bị mục tiêu từ `-DeviceId`, `ANDROID_SERIAL`, thiết bị được chọn trong Android Studio,
  hoặc một thiết bị `adb` duy nhất đang kết nối
- dùng JDK 17 và `--no-daemon` trên macOS để tránh tái sử dụng một Gradle daemon chạy lâu đã cạn kiệt tài nguyên
- chờ sau khi cài đặt để nhận broadcast thay thế gói và LSPosed quét lại
- có thể buộc dừng ứng dụng, khởi chạy nó và chạy `flutter attach`

Chạy từ thư mục gốc của kho mã:

```powershell
.\.buildScript\run_install_debug.ps1
```

Trên macOS/Linux:

```bash
./.buildScript/run_install_debug.sh
```

Lệnh này chạy `:app:installDebug`, chờ LSPosed quét lại, khởi chạy nguội ứng dụng và bắt đầu `flutter attach`. Chạy `android/gradlew` mà không kèm tác vụ nào chỉ hiển thị trợ giúp của Gradle; nó không build hay cài đặt ứng dụng.

Để cài đặt và khởi chạy mà không tự động attach:

```bash
./.buildScript/run_install_debug.sh --skip-attach
```

Các tùy chọn hữu ích:

```powershell
.\.buildScript\run_install_debug.ps1 -SkipAttach
.\.buildScript\run_install_debug.ps1 -SkipLaunch
.\.buildScript\run_install_debug.ps1 -DeviceId <serial>
.\.buildScript\run_install_debug.ps1 -GradleTask :app:installApi101Debug
```

Các tùy chọn tương đương trên macOS/Linux:

```bash
./.buildScript/run_install_debug.sh --skip-attach
./.buildScript/run_install_debug.sh --skip-launch
./.buildScript/run_install_debug.sh --device-id <serial>
./.buildScript/run_install_debug.sh --java-home /path/to/jdk
./.buildScript/run_install_debug.sh --gradle-task :app:installApi101Debug
```

Chọn thiết bị hoặc hiển thị đầy đủ stack trace khi Gradle thất bại bằng:

```bash
./.buildScript/run_install_debug.sh --device-id <serial> --skip-attach
./.buildScript/run_install_debug.sh --skip-attach --gradle-arg --stacktrace
```

Nếu script dừng sau dòng `Installing app with Gradle task ...`, tác vụ Gradle đã trả về mã thoát khác 0. Script truyền trực tiếp đầu ra của Gradle và lưu toàn bộ nhật ký vào `build/logs/install-debug.log`; hãy thêm `--gradle-arg --stacktrace` để xem chi tiết hơn về lỗi build.

Ghi chú thêm:

- `installDebug` / `assembleDebug` vẫn mặc định nhắm tới `api100`
- cài đặt lớp vỏ `api101` một cách tường minh bằng `-GradleTask :app:installApi101Debug` trong PowerShell hoặc `--gradle-task :app:installApi101Debug` trong shell

Script này được dùng cho quy trình cài đặt bản gỡ lỗi Xposed/LSPosed. Nó không thay thế
hot reload thông thường của Flutter.

## Build tiêu chuẩn

Các lệnh build Flutter tiêu chuẩn vẫn dùng được:

```powershell
flutter build apk --debug
flutter build apk --release
flutter build apk --flavor api100 --release
flutter build apk --flavor api101 --release
flutter build appbundle --flavor api100 --release
flutter build appbundle --flavor api101 --release

```

Nếu bạn cần APK release cho `api101`, hãy chạy:

```powershell
flutter build apk --flavor api101 --release
```

Đầu ra thường là:

```text
build/app/outputs/flutter-apk/app-api101-release.apk
```

Nếu bạn muốn build trực tiếp một lớp vỏ Xposed cụ thể, hãy ưu tiên dùng các tác vụ Gradle:

```powershell
cd android
.\gradlew.bat :app:assembleApi100Debug
.\gradlew.bat :app:assembleApi101Debug
.\gradlew.bat :app:assembleApi100Release
.\gradlew.bat :app:assembleApi101Release

cd android
.\gradlew.bat :app:bundleApi100Release
.\gradlew.bat :app:bundleApi101Release

```

Sự khác biệt giữa hai kiểu lệnh:

- `flutter build apk --flavor api101 --release`: đi vào qua Flutter CLI và tạo APK release của flavor tương ứng, ví dụ `build/app/outputs/flutter-apk/app-api101-release.apk`
- `flutter build appbundle --flavor api100 --release`: đi vào qua Flutter CLI, chuẩn bị trước các asset và plugin Flutter/Dart, rồi mới gọi tác vụ biến thể Android Gradle tương ứng
- `.\gradlew.bat :app:bundleApi100Release`: đi thẳng vào Android Gradle, thường phù hợp hơn để gỡ lỗi các flavor, tài nguyên lớp vỏ Xposed, việc gộp manifest/tài nguyên và các sự cố build native
- `.\gradlew.bat :app:assembleApi101Release`: đi thẳng vào Android Gradle khi bạn muốn lấy đúng APK release tương ứng
- Với cùng một flavor, cả hai cách đều nhắm tới cùng một đầu ra của biến thể Android, ví dụ `api100` ứng với `bundleApi100Release`

`.buildScript/run_install_debug.ps1` và `.buildScript/run_install_debug.sh` xử lý quy trình cài đặt,
khởi chạy và attach để kiểm chứng trên thiết bị.

## Ký bản phát hành

Khóa ký bản phát hành được tải từ tệp cục bộ `android/key.properties`.

- `android/key.properties` không được commit
- tệp keystore không được commit
- chỉ lưu dữ liệu ký trong các tệp cục bộ

## Quy trình phát triển điển hình

```powershell
flutter pub get
.\.buildScript\pigen_watch.ps1
.\.buildScript\run_install_debug.ps1
flutter attach
```

Trên macOS/Linux:

```bash
flutter pub get
./.buildScript/pigen_watch.sh --once
./.buildScript/run_install_debug.sh --skip-attach
flutter attach
```

Sau khi cài đặt, hãy tiếp tục kiểm chứng trên thiết bị trong môi trường LSPosed/Xposed hoặc Zygisk/Frida.

## Ghi chú

- Dùng các script `.ps1` trên Windows và các script `.sh` tương ứng trên macOS/Linux; bạn không cần chạy thủ công
  các bước build, cài đặt và khởi chạy.
- `flutter run` vẫn dùng được cho vòng lặp phát triển Flutter thông thường, đồng thời kho mã này cũng giữ một quy trình
  cài đặt Android/Xposed để kiểm chứng mô-đun.

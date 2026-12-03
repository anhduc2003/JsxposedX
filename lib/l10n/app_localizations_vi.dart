// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appName => 'JSXPOSEDX';

  @override
  String get desktopNavDeviceConnection => 'Kết nối thiết bị';

  @override
  String get desktopNavWorkbench => 'Bàn làm việc';

  @override
  String get desktopNavSettings => 'Cài đặt';

  @override
  String get desktopThemeSwitchToLight => 'Chế độ sáng';

  @override
  String get desktopThemeSwitchToDark => 'Chế độ tối';

  @override
  String get desktopFeatureTodo => 'Tính năng sắp ra mắt';

  @override
  String get desktopUpdateCheck => 'Kiểm tra cập nhật';

  @override
  String get desktopUpdateCheckDescription =>
      'Kiểm tra xem có phiên bản JsxposedX mới không';

  @override
  String desktopCurrentVersion(String version, String buildNumber) {
    return 'Phiên bản hiện tại $version ($buildNumber)';
  }

  @override
  String get desktopUpdateLatest => 'Bạn đang dùng bản mới nhất';

  @override
  String get desktopUpdateCheckFailed =>
      'Kiểm tra cập nhật thất bại. Hãy thử lại sau.';

  @override
  String get desktopConnectionConnected => 'Đã kết nối';

  @override
  String get homeDesktopCardTitle => 'Kết nối PC';

  @override
  String get homeDesktopCardDisconnected => 'Đang chờ kết nối từ máy tính';

  @override
  String homeDesktopCardDeviceCount(int count) {
    return '$count thiết bị';
  }

  @override
  String get desktopConnectionConnecting => 'Đang kết nối…';

  @override
  String get desktopConnectionDisconnected => 'Đã ngắt kết nối';

  @override
  String desktopConnectionAdbActive(String device) {
    return 'Đã kết nối với $device qua ADB';
  }

  @override
  String get desktopConnectionConnect => 'Kết nối';

  @override
  String get desktopConnectionDisconnect => 'Ngắt kết nối';

  @override
  String get desktopConnectionAddressHint => 'Địa chỉ điện thoại';

  @override
  String get desktopConnectionAdb => 'ADB';

  @override
  String get desktopConnectionWifi => 'Wi-Fi';

  @override
  String get desktopConnectionRefresh => 'Làm mới thiết bị';

  @override
  String get desktopConnectionDeviceUnauthorized =>
      'Thiết bị chưa được cấp quyền. Hãy cho phép gỡ lỗi USB trên điện thoại.';

  @override
  String get desktopDeviceListTitle => 'Thiết bị';

  @override
  String get desktopDeviceListEmpty =>
      'Không tìm thấy thiết bị. Hãy kết nối điện thoại hoặc nhấn làm mới.';

  @override
  String get desktopConnectionPairAddressHint =>
      'Địa chỉ ghép nối, ví dụ 192.168.1.2:37099';

  @override
  String get desktopConnectionPairCodeHint => 'Mã ghép nối';

  @override
  String get desktopConnectionPair => 'Ghép nối';

  @override
  String get desktopConnectionAdbAddressHint =>
      'Địa chỉ kết nối, ví dụ 192.168.1.2:5555';

  @override
  String get desktopConnectionAdbConnect => 'Kết nối ADB';

  @override
  String get desktopConnectionAdbSettings => 'Cài đặt ADB';

  @override
  String get desktopConnectionConfigureAdb =>
      'Cấu hình ghép nối & kết nối không dây ADB';

  @override
  String get desktopConnectionConnectAdb => 'Kết nối qua ADB';

  @override
  String get desktopConnectionConnectWifi => 'Kết nối qua Wi-Fi';

  @override
  String get desktopConnectionPairSection => 'Ghép nối gỡ lỗi không dây';

  @override
  String get desktopConnectionWirelessSection => 'Kết nối không dây';

  @override
  String get desktopConnectionPairNextStep =>
      'Ghép nối thành công. Ghép nối không tự thêm thiết bị vào danh sách. Hãy tìm địa chỉ IP và cổng trên màn hình Gỡ lỗi không dây của điện thoại, nhập vào bên dưới, rồi chọn Kết nối ADB. Cổng kết nối thường khác cổng ghép nối.';

  @override
  String get desktopSettingsAppearance => 'Giao diện';

  @override
  String get desktopSettingsColorTheme => 'Bảng màu';

  @override
  String get desktopSettingsThemeDark => 'Tối';

  @override
  String get desktopSettingsThemeLight => 'Sáng';

  @override
  String get desktopSettingsDisplayLanguage => 'Ngôn ngữ hiển thị';

  @override
  String get desktopSettingsApplication => 'Ứng dụng';

  @override
  String get desktopSettingsCommunity => 'Cộng đồng';

  @override
  String get desktopSettingsCommunityDescription =>
      'Nhận hướng dẫn và hỗ trợ từ cộng đồng';

  @override
  String get desktopSettingsCommunityForum => 'Muxue AI';

  @override
  String get desktopSettingsOfficialMirror => 'Nguồn tải chính thức';

  @override
  String get desktopSettingsJoinDiscord => 'Tham gia Discord';

  @override
  String get desktopSettingsJoinQQGroup => 'Tham gia nhóm QQ';

  @override
  String get desktopSettingsTargetRange => 'Target Range';

  @override
  String get desktopSettingsFollowAuthor => 'Theo dõi tác giả';

  @override
  String get desktopSettingsMorePlatforms => 'Thêm nền tảng';

  @override
  String get desktopSettingsAbout => 'Giới thiệu';

  @override
  String get desktopSettingsOfficialSite => 'Trang web';

  @override
  String get desktopSettingsOfficialSiteHint => 'Hướng dẫn mới nhất';

  @override
  String get desktopSettingsRepository => 'Kho lưu trữ';

  @override
  String get desktopSettingsWechat => 'Kênh WeChat';

  @override
  String get desktopDeviceDefaultName => 'Thiết bị Android';

  @override
  String desktopDeviceSummary(String manufacturer, String api, String abi) {
    return '$manufacturer · API $api · $abi';
  }

  @override
  String get desktopDeviceCapabilities => 'Khả năng';

  @override
  String get desktopExplorerTitle => 'TRÌNH DUYỆT TỆP';

  @override
  String get desktopExplorerNewScript => 'Script mới';

  @override
  String get desktopExplorerLocalScripts => 'Script cục bộ';

  @override
  String get desktopExplorerDescription =>
      'Script được lưu cục bộ và chạy trên thiết bị đã chọn.';

  @override
  String get desktopExplorerFridaScripts => 'Script Frida';

  @override
  String get desktopExplorerXposedScripts => 'Script Xposed';

  @override
  String get desktopExplorerNoScripts => 'Chưa có script';

  @override
  String get desktopEditorSaveAndRun => 'Lưu và chạy (Ctrl/Cmd+S)';

  @override
  String get desktopEditorRunning => 'Đã lưu và đang chạy trên thiết bị';

  @override
  String get desktopEditorRestartApp =>
      'Khởi động lại ứng dụng đích sau khi lưu';

  @override
  String get desktopEditorRunScript => 'Chạy script này trên thiết bị';

  @override
  String get desktopEditorOptions => 'Cài đặt script';

  @override
  String get desktopEditorUntitled => 'Chưa chọn script';

  @override
  String get desktopEditorLoadFailed => 'Đọc script thất bại';

  @override
  String get desktopEditorCreateScript => 'Tạo hoặc mở một script cục bộ';

  @override
  String get desktopEditorConnectDevice => 'Kết nối thiết bị để bắt đầu';

  @override
  String get desktopEditorDescription =>
      'Script nằm trên PC và được đồng bộ sang thiết bị đã chọn để chạy.';

  @override
  String get desktopOutputTitle => 'ĐẦU RA';

  @override
  String get desktopOutputEmpty =>
      'Nhật ký thời gian chạy sẽ hiển thị tại đây theo thời gian thực.';

  @override
  String desktopOutputRequestCompleted(String requestId) {
    return 'Yêu cầu $requestId đã hoàn tất';
  }

  @override
  String get desktopOutputExpand => 'Mở rộng bảng đầu ra';

  @override
  String get desktopOutputCollapse => 'Thu gọn bảng đầu ra';

  @override
  String get desktopShellHint => 'Nhập lệnh shell… (↑ để xem lịch sử)';

  @override
  String get desktopShellSuTooltip => 'Chạy bằng su (root)';

  @override
  String get desktopShellRunTooltip => 'Chạy lệnh';

  @override
  String get desktopShellStatusNoDevice =>
      'Chưa kết nối thiết bị, không thể chạy lệnh';

  @override
  String get desktopShellDisconnected => 'Mất kết nối với thiết bị';

  @override
  String get desktopShellSessionClosed => 'Phiên đã đóng';

  @override
  String get desktopConsoleLogs => 'Nhật ký';

  @override
  String get desktopConsoleTerminal => 'Terminal';

  @override
  String get desktopStatusNoDevice => 'Không có thiết bị';

  @override
  String get desktopStatusQuickConnect => 'Làm mới và tự động kết nối';

  @override
  String get desktopStatusConnecting => 'Đang kết nối…';

  @override
  String desktopStatusDeviceInfo(String api, String abi) {
    return 'API $api · $abi';
  }

  @override
  String get appSubtitle =>
      'Công cụ gỡ lỗi Hook đa nền tảng dựa trên Xposed Frida';

  @override
  String get home => 'Trang chủ';

  @override
  String get project => 'Dự án';

  @override
  String get repository => 'Kho lưu trữ';

  @override
  String get news => 'Tin tức';

  @override
  String get star => 'Star';

  @override
  String get repositoryAccountInfo => 'Thông tin tài khoản';

  @override
  String get repositoryTokenLogin => 'Đăng nhập bằng Token';

  @override
  String get repositoryReplaceToken => 'Thay Token';

  @override
  String get repositoryTokenHint => 'Nhập token';

  @override
  String get repositoryTokenEmpty => 'Token không được để trống';

  @override
  String get repositoryVerifyAndLogin => 'Xác minh và đăng nhập';

  @override
  String get repositoryTokenLoginSuccess => 'Đăng nhập bằng token thành công';

  @override
  String get repositoryTokenInvalid => 'Token không hợp lệ hoặc đã hết hạn';

  @override
  String get repositoryUnnamedUser => 'Người dùng chưa đặt tên';

  @override
  String get repositoryMxid => 'MXID';

  @override
  String get repositoryVip => 'VIP';

  @override
  String get repositoryVipActive => 'Đang hoạt động';

  @override
  String get repositoryVipInactive => 'Không hoạt động';

  @override
  String get repositoryFavoriteLoginRequired => 'Cần đăng nhập';

  @override
  String get repositoryFavoriteLoginHint => 'Đăng nhập để xem mục yêu thích';

  @override
  String get settings => 'Cài đặt';

  @override
  String get language => 'Ngôn ngữ';

  @override
  String get theme => 'Giao diện';

  @override
  String get lightTheme => 'Giao diện sáng';

  @override
  String get darkTheme => 'Giao diện tối';

  @override
  String get chinese => '简体中文';

  @override
  String get english => 'English';

  @override
  String get vietnamese => 'Tiếng Việt';

  @override
  String get confirm => 'Xác nhận';

  @override
  String get cancel => 'Hủy';

  @override
  String get save => 'Lưu';

  @override
  String get delete => 'Xóa';

  @override
  String get edit => 'Sửa';

  @override
  String get add => 'Thêm';

  @override
  String get refresh => 'Làm mới';

  @override
  String get search => 'Tìm kiếm';

  @override
  String get loading => 'Đang tải...';

  @override
  String get success => 'Thành công';

  @override
  String get error => 'Lỗi';

  @override
  String get warning => 'Cảnh báo';

  @override
  String get info => 'Thông tin';

  @override
  String get hookStatus => 'Trạng thái Hook';

  @override
  String get hookEnabled => 'Hook đã bật';

  @override
  String get hookDisabled => 'Hook đã tắt';

  @override
  String get moduleInfo => 'Thông tin mô-đun';

  @override
  String get version => 'Phiên bản';

  @override
  String get about => 'Giới thiệu';

  @override
  String get disclaimer => 'Tuyên bố miễn trừ';

  @override
  String get disclaimerSubtitle =>
      'Điều khoản về sử dụng hợp pháp, kết quả AI và trách nhiệm';

  @override
  String get disclaimerDialogIntro =>
      'Nội dung sau được trích từ README của dự án. Tiếp tục sử dụng dự án đồng nghĩa với việc bạn đã đọc và đồng ý với tuyên bố này.';

  @override
  String get disclaimerLegalTitle => 'Sử dụng hợp pháp';

  @override
  String get disclaimerLegalBody =>
      'Dự án này là công cụ nghiên cứu kỹ thuật mã nguồn mở và chỉ được dùng cho các mục đích hợp pháp như gỡ lỗi phần mềm, phân tích chương trình, tìm hiểu cơ chế bộ nhớ, kiểm thử phát triển và nghiên cứu trong môi trường được ủy quyền. Dự án được phát hành nhằm thúc đẩy trao đổi và học hỏi kỹ thuật, không nhắm đến bất kỳ trò chơi, nền tảng, phần mềm hay dịch vụ trực tuyến cụ thể nào. Dự án không hỗ trợ gian lận, vượt qua cơ chế bảo vệ hay hướng dẫn sử dụng trái pháp luật.';

  @override
  String get disclaimerProhibitedTitle => 'Hành vi bị cấm';

  @override
  String get disclaimerProhibitedBody =>
      'Không dùng dự án này để gian lận trong game trực tuyến, tạo plug-in, thực hiện vi phạm tự động, can thiệp vào máy chủ hoặc máy khách, sửa đổi trái phép dữ liệu của chương trình bên thứ ba, phá hoại sự cạnh tranh công bằng, hoặc bất kỳ mục đích nào vi phạm pháp luật, quy định hay quy tắc của nền tảng.';

  @override
  String get disclaimerResponsibilityTitle => 'Trách nhiệm';

  @override
  String get disclaimerResponsibilityBody =>
      'Người dùng phải đảm bảo việc sử dụng tuân thủ luật pháp, quy định địa phương và các điều khoản dịch vụ liên quan. Mọi hậu quả trực tiếp hoặc gián tiếp phát sinh từ việc sử dụng, phân phối hoặc phát triển lại dự án này do người dùng tự chịu và không liên quan đến tác giả.';

  @override
  String get disclaimerAiTitle => 'Lưu ý về tính năng AI';

  @override
  String get disclaimerAiBody =>
      'Các tính năng AI tích hợp chỉ là mô-đun hỗ trợ chung cho phân tích dữ liệu, giải thích nội dung, lọc kết quả, sắp xếp thông tin, hướng dẫn thao tác, học tập và nghiên cứu. Kết quả của AI có thể có sai sót, thiếu sót hoặc không phù hợp với từng tình huống cụ thể. Chỉ mang tính tham khảo; người dùng phải tự đánh giá và chịu trách nhiệm cuối cùng.';

  @override
  String get community => 'Cộng đồng';

  @override
  String get officialCommunity => 'Nhận hướng dẫn và hỗ trợ từ cộng đồng';

  @override
  String get forum => 'Diễn đàn';

  @override
  String get visitForum => 'Truy cập Muxue AI';

  @override
  String get joinDiscord => 'Tham gia Discord';

  @override
  String get joinQQGroup => 'Tham gia nhóm QQ';

  @override
  String get targetRange => 'Target Range';

  @override
  String get followAuthor => 'Theo dõi tác giả';

  @override
  String get creatorPlatforms => 'Xem hướng dẫn';

  @override
  String get morePlatforms => 'Thêm nền tảng';

  @override
  String pageNotFound(String error) {
    return 'Không tìm thấy trang: $error';
  }

  @override
  String get backToHome => 'Về trang chủ';

  @override
  String get retry => 'Thử lại';

  @override
  String get loadFailedMessage => 'Tải thất bại, vui lòng thử lại';

  @override
  String get activated => 'Đã kích hoạt';

  @override
  String get notActivated => 'Chưa kích hoạt';

  @override
  String get fridaPartial => 'Một phần';

  @override
  String get fridaGlobal => 'Toàn cục';

  @override
  String get fridaUnknown => 'Không rõ';

  @override
  String get fridaNotInstalledShort => 'Chưa cài đặt';

  @override
  String get fridaInitAbnormal => 'Lỗi khởi tạo';

  @override
  String get fridaStatusEnabled => 'Bật';

  @override
  String get fridaStatusDisabled => 'Tắt';

  @override
  String get fridaTargetDisabled => 'Mục tiêu đã tắt';

  @override
  String get fridaEffective => 'Có hiệu lực';

  @override
  String get zygiskFridaModuleNotInstalled =>
      'Chưa cài đặt mô-đun Zygisk Frida';

  @override
  String get systemVersion => 'Phiên bản hệ thống';

  @override
  String get sdkVersion => 'Phiên bản SDK';

  @override
  String get deviceModel => 'Mẫu thiết bị';

  @override
  String get systemStorage => 'Bộ nhớ hệ thống';

  @override
  String get cpuArchitecture => 'Kiến trúc CPU';

  @override
  String get frameworkPackageName => 'Tên gói framework';

  @override
  String get copy => 'Sao chép';

  @override
  String get selectAll => 'Chọn tất cả';

  @override
  String get cut => 'Cắt';

  @override
  String get paste => 'Dán';

  @override
  String get comment => 'Chú thích';

  @override
  String get codeCopied => 'Đã sao chép mã vào clipboard';

  @override
  String get totalStorage => 'Tổng';

  @override
  String get available => 'Khả dụng';

  @override
  String get softwareIcon => 'Biểu tượng phần mềm';

  @override
  String get needRootPermission => 'Bạn phải cấp quyền Root';

  @override
  String get pleaseActivateXposed => 'Vui lòng kích hoạt Xposed trước';

  @override
  String get initFrida => 'Khởi tạo Frida';

  @override
  String get homeTitleAI => 'AI';

  @override
  String get homeTitleRoot => 'Root';

  @override
  String get homeTitleXposed => 'Xposed';

  @override
  String get homeTitleFrida => 'Frida';

  @override
  String get themeColor => 'Màu chủ đề';

  @override
  String get selectThemeColor => 'Chọn màu chủ đề';

  @override
  String get aiConfig => 'Cấu hình AI';

  @override
  String get aiConfigTitle => 'Cài đặt AI';

  @override
  String get aiBaseUrl => 'API Base URL';

  @override
  String get aiBaseUrlHint => 'Nhập API Base URL';

  @override
  String get aiApiKeyHint => 'Nhập API Key';

  @override
  String get aiMaxTokens => 'Max Tokens';

  @override
  String get aiMaxTokensHint => 'Nhập số token tối đa';

  @override
  String get aiModelName => 'Tên mô hình';

  @override
  String get aiModelNameHint => 'Nhập tên mô hình';

  @override
  String get aiTemperature => 'Temperature';

  @override
  String get aiMemoryRounds => 'Số lượt ghi nhớ';

  @override
  String cannotBeEmpty(Object field) {
    return '$field không được để trống';
  }

  @override
  String get saveSuccess => 'Lưu thành công';

  @override
  String get test => 'Kiểm tra';

  @override
  String get selectApp => 'Chọn ứng dụng';

  @override
  String get showSystemApps => 'Hiện ứng dụng hệ thống';

  @override
  String get searchAppsPlaceholder =>
      'Tìm toàn cục theo tên ứng dụng hoặc gói...';

  @override
  String loadedCount(int loaded, int total) {
    return 'Đã tải: $loaded / Khớp: $total';
  }

  @override
  String get systemAppLabel => 'Hệ thống';

  @override
  String alreadySelected(Object name) {
    return 'Đã chọn: $name';
  }

  @override
  String get notice => 'Thông báo';

  @override
  String get updateAvailableTitle => 'Có phiên bản mới';

  @override
  String get updateContentTitle => 'Có gì mới';

  @override
  String get updateNow => 'Cập nhật ngay';

  @override
  String get updateContentFallback =>
      '• Sửa các lỗi đã biết\n• Cải thiện trải nghiệm người dùng\n• Nâng cao hiệu năng ứng dụng';

  @override
  String get noRelatedApps => 'Không tìm thấy ứng dụng liên quan';

  @override
  String get projectListEmpty => 'Chưa có dự án, hãy tạo từ trang chủ';

  @override
  String projectLoadFailed(Object error) {
    return 'Tải thất bại: $error';
  }

  @override
  String get confirmDelete => 'Xác nhận xóa?';

  @override
  String get xposedProject => 'Dự án Xposed';

  @override
  String get fridaProject => 'Dự án Frida';

  @override
  String get quickFunctions => 'Chức năng nhanh';

  @override
  String get aiReverse => 'AI Cracker';

  @override
  String get qfPageTitle => 'Chức năng nhanh';

  @override
  String get qfSectionBasic => 'Cơ bản';

  @override
  String get qfSectionEnv => 'Môi trường';

  @override
  String get qfSectionCrypto => 'Phân tích mã hóa';

  @override
  String get qfRemoveDialogs => 'Gỡ hộp thoại';

  @override
  String get qfRemoveScreenshotDetection => 'Vượt phát hiện chụp/quay màn hình';

  @override
  String get qfRemoveCaptureDetection => 'Vượt phát hiện bắt gói';

  @override
  String get qfInjectTip => 'Mẹo chèn mã';

  @override
  String get qfModifiedVersion => 'Gỡ cập nhật';

  @override
  String get qfHideXposed => 'Ẩn Xposed';

  @override
  String get qfHideRoot => 'Ẩn Root';

  @override
  String get qfHideApps => 'Ẩn danh sách ứng dụng';

  @override
  String get qfAlgorithmicTracking => 'Theo dõi thuật toán';

  @override
  String get keywordManagement => 'Quản lý từ khóa';

  @override
  String get addKeyword => 'Thêm từ khóa';

  @override
  String get keywordPlaceholder => 'Nhập từ khóa...';

  @override
  String get noKeywords => 'Không có từ khóa';

  @override
  String get noData => 'Không có dữ liệu';

  @override
  String get encrypt => 'Mã hóa';

  @override
  String get decrypt => 'Giải mã';

  @override
  String get detailInfo => 'Thông tin chi tiết';

  @override
  String get inputLabel => 'Đầu vào';

  @override
  String get outputLabel => 'Đầu ra';

  @override
  String get algorithmLabel => 'Thuật toán';

  @override
  String get keyLabel => 'Khóa';

  @override
  String get ivLabel => 'Vector IV';

  @override
  String get stackLabel => 'Ngăn xếp';

  @override
  String get plaintextLabel => 'Văn bản gốc';

  @override
  String get hexLabel => 'HEX';

  @override
  String get base64Label => 'Base64';

  @override
  String get fingerprintLabel => 'Dấu vân tay';

  @override
  String get clear => 'Xóa sạch';

  @override
  String get clearConfirm =>
      'Bạn có chắc muốn xóa toàn bộ nhật ký theo dõi thuật toán? Hành động này không thể hoàn tác.';

  @override
  String get searchPlaceholder => 'Tìm thuật toán, nội dung hoặc ngăn xếp...';

  @override
  String get visualRulesTab => 'Quy tắc trực quan';

  @override
  String get codeSourceTab => 'Mã nguồn';

  @override
  String get noVisualRules => 'Chưa cấu hình quy tắc trực quan';

  @override
  String get addRuleBtn => 'Thêm quy tắc chặn';

  @override
  String get ruleConfig => 'Cấu hình quy tắc';

  @override
  String get targetFingerprint => 'Dấu vân tay đích';

  @override
  String get interceptDirection => 'Hướng chặn';

  @override
  String get directionInput => 'Trước khi mã hóa (Đầu vào)';

  @override
  String get directionOutput => 'Sau khi giải mã (Đầu ra)';

  @override
  String get specifyAlgorithm => 'Chỉ định thuật toán';

  @override
  String get anyAlgorithm => 'Bất kỳ thuật toán (Tất cả)';

  @override
  String get replaceData => 'Thay bằng (Văn bản gốc)';

  @override
  String get replaceDataHint => 'Nhập dữ liệu bạn muốn thay đổi...';

  @override
  String get aiNotActivated =>
      'AI chưa được kích hoạt. Vui lòng cấu hình mô hình AI.';

  @override
  String get aiSwitchSession => 'Đổi phiên';

  @override
  String get aiNewSession => 'Phiên mới';

  @override
  String get aiSessionName => 'Tên phiên';

  @override
  String get aiSessionNameHint => 'Nhập tên phiên...';

  @override
  String get aiDeleteHistory => 'Xóa lịch sử';

  @override
  String get aiDeleteConfirmTitle => 'Xác nhận xóa';

  @override
  String get aiDeleteConfirmContent =>
      'Thao tác này sẽ xóa vĩnh viễn toàn bộ lịch sử trò chuyện của ứng dụng này. Bạn có chắc không?';

  @override
  String get aiIdentifying => 'Đang nhận diện...';

  @override
  String get aiGetInfo => 'Đang lấy thông tin...';

  @override
  String get aiChatInputHint => 'Hỏi tôi bất cứ điều gì...';

  @override
  String get aiReverseSessionInitializingHint =>
      'Phiên dịch ngược đang khởi tạo…';

  @override
  String get aiReverseSessionInitFailedHint =>
      'Khởi tạo phiên dịch ngược thất bại. Không thể gửi.';

  @override
  String get aiReverseSessionInitializingBanner =>
      'Phiên dịch ngược đang khởi tạo. Chức năng gửi bị tắt cho đến khi hoàn tất.';

  @override
  String get aiReverseSessionInitFailedBanner =>
      'Khởi tạo phiên dịch ngược thất bại. Hiện không thể gửi.';

  @override
  String get aiStopGeneration => 'Dừng tạo';

  @override
  String get aiCompressContext => 'Nén ngữ cảnh';

  @override
  String get aiContext => 'Ngữ cảnh';

  @override
  String get aiContextTitle => 'Ngữ cảnh';

  @override
  String get aiContextBudget => 'Ngân sách ngữ cảnh';

  @override
  String get aiContextUsage => 'Mức sử dụng';

  @override
  String get aiContextMemoryEntries => 'Mục bộ nhớ';

  @override
  String get aiContextHighWatermark => 'Ngưỡng giới hạn';

  @override
  String get aiContextHighWatermarkReached => 'Đã đạt';

  @override
  String get aiContextHighWatermarkNotReached => 'Chưa đạt';

  @override
  String get aiContextHighWatermarkAlert =>
      'Ngữ cảnh gần đạt giới hạn dung lượng; lịch sử đã được tự động thu gọn';

  @override
  String get aiContextRemaining => 'Ngân sách còn lại';

  @override
  String get aiContextLayers => 'Các lớp đã ghép';

  @override
  String get aiContextRecentRounds => 'Các lượt thô gần đây';

  @override
  String get aiContextCheckpoint => 'Điểm kiểm tra mới nhất';

  @override
  String get aiContextNoCheckpoint => 'Chưa có điểm kiểm tra';

  @override
  String get aiContextCheckpointTime => 'Cập nhật lúc';

  @override
  String get aiContextCheckpointPrompt => 'Đầu vào mới nhất của người dùng';

  @override
  String get aiContextCheckpointMode => 'Chế độ khôi phục';

  @override
  String get aiContextLastError => 'Lỗi gần nhất';

  @override
  String get aiContextNoError => 'Không có lỗi';

  @override
  String get aiContextMigration => 'Di chuyển phiên';

  @override
  String get aiContextMigrationDone => 'Đã di chuyển từ phiên cũ';

  @override
  String get aiContextMigrationNone => 'Phiên này đã dùng cấu trúc mới';

  @override
  String get aiContextCompression => 'Nén';

  @override
  String get aiContextCompactReasonBudget => 'Đã đạt giới hạn ngân sách';

  @override
  String get aiContextCompactReasonManual => 'Nén thủ công';

  @override
  String get aiContextCompactReasonNone => 'Không nén';

  @override
  String get aiContextToolTrace => 'Dấu vết công cụ';

  @override
  String get aiContextToolTracePending => 'Có giai đoạn công cụ đang chờ';

  @override
  String get aiContextToolTraceClear => 'Chuỗi công cụ đã hoàn tất';

  @override
  String get aiContextMemory => 'Tóm tắt có cấu trúc';

  @override
  String get aiContextGoals => 'Mục tiêu của người dùng';

  @override
  String get aiContextFacts => 'Sự thật đã xác nhận';

  @override
  String get aiContextHypotheses => 'Giả thuyết còn mở';

  @override
  String get aiContextFindings => 'Phát hiện từ công cụ';

  @override
  String get aiContextTaskCurrent => 'Bước hiện tại';

  @override
  String get aiContextTaskNext => 'Bước tiếp theo';

  @override
  String get aiContextTaskBlockers => 'Trở ngại / lỗi';

  @override
  String get aiViewSummary => 'Xem tóm tắt';

  @override
  String get aiSummaryTitle => 'Tóm tắt phiên';

  @override
  String get aiSummaryEmpty => 'Chưa có nội dung tóm tắt.';

  @override
  String get aiContextCompressed => 'Đã nén ngữ cảnh';

  @override
  String get aiContextAlreadyCompact => 'Ngữ cảnh đã được thu gọn';

  @override
  String get aiRetryLastTurn => 'Thử lại lượt cuối';

  @override
  String get aiRetryInitialization => 'Thử khởi tạo lại';

  @override
  String get aiContinue => 'Tiếp tục';

  @override
  String get aiResumeToolPhase => 'Tiếp tục giai đoạn công cụ';

  @override
  String get aiRecoveryModeRetry => 'Thử lại lượt cuối';

  @override
  String get aiRecoveryModeContinue => 'Tiếp tục tạo';

  @override
  String get aiRecoveryModeTool => 'Tiếp tục giai đoạn công cụ';

  @override
  String get aiUnavailableToSend => 'Không khả dụng';

  @override
  String get aiReverseTabChat => 'Trò chuyện';

  @override
  String get aiReverseTabAnalysis => 'Phân tích';

  @override
  String get aiReverseOpenAnalysis => 'Tệp APK';

  @override
  String get aiReverseBackToChat => 'Quay lại trò chuyện';

  @override
  String get aiAssistantTitle => 'Tôi là Trợ lý dịch ngược AI của bạn';

  @override
  String get aiAssistantSubtitle =>
      'Bạn có thể hỏi về phân tích manifest, phát hiện gia cố, v.v.';

  @override
  String get aiMessageSendFailed =>
      'Gửi tin nhắn thất bại. Vui lòng kiểm tra mạng hoặc cấu hình.';

  @override
  String get aiCodeCopied => 'Đã sao chép mã vào bộ nhớ tạm';

  @override
  String get aiOneClickCopy => 'Sao chép mã';

  @override
  String get aiBubbleActionsTitle => 'Thao tác với bong bóng';

  @override
  String get aiBubbleCopyCurrent => 'Sao chép nội dung hiện tại';

  @override
  String get aiBubbleSelectText => 'Chọn văn bản';

  @override
  String get aiBubbleUserTextTitle => 'Tin nhắn người dùng';

  @override
  String get aiBubbleAssistantTextTitle => 'Phản hồi AI';

  @override
  String get aiBubbleThinkingTitle => 'Suy nghĩ';

  @override
  String get aiBubbleAnswerTitle => 'Trả lời';

  @override
  String get aiTestConnecting => 'Đang kiểm tra kết nối...';

  @override
  String aiTestSuccess(Object result) {
    return 'Kiểm tra thành công! Đã nhận phản hồi: \n$result';
  }

  @override
  String aiTestFailed(Object error) {
    return 'Kiểm tra thất bại: $error';
  }

  @override
  String get aiSavingAndTesting => 'Đang lưu và kiểm tra kết nối...';

  @override
  String aiSaveFailed(Object error) {
    return 'Lưu thất bại (Kiểm tra kết nối thất bại): \n$error';
  }

  @override
  String aiShowMoreMessages(Object count) {
    return 'Hiện tin nhắn cũ hơn ($count)';
  }

  @override
  String get aiSearchInConversation => 'Tìm trong hội thoại';

  @override
  String get aiSearchMessagesHint => 'Tìm nội dung tin nhắn...';

  @override
  String get aiSearchNoResults => 'Không có tin nhắn khớp';

  @override
  String aiSearchResultCount(int count) {
    return '$count kết quả khớp';
  }

  @override
  String get aiSearchRoleUser => 'Tôi';

  @override
  String get aiSearchRoleAssistant => 'AI';

  @override
  String get aiSearchRoleSystem => 'Hệ thống';

  @override
  String get aiSearchRoleTool => 'Công cụ';

  @override
  String get aiSearchMessageNotFound =>
      'Tin nhắn này không có trong hội thoại đã tải';

  @override
  String aiToolUnknown(String toolName) {
    return 'Công cụ không xác định: $toolName';
  }

  @override
  String get aiToolCallFailed =>
      'Gọi công cụ thất bại. Hãy gửi từ khóa \'continue\' để thử lại';

  @override
  String get aiToolCalling => 'Đang gọi công cụ...';

  @override
  String aiToolReading(String toolName) {
    return 'Đang đọc $toolName...';
  }

  @override
  String get aiToolNameManifest => 'Manifest';

  @override
  String get aiToolNameDecompile => 'Dịch ngược';

  @override
  String get aiToolNameSmali => 'Smali';

  @override
  String get aiToolNameSearch => 'Tìm kiếm';

  @override
  String get aiToolNamePackages => 'Gói';

  @override
  String get aiToolNameClasses => 'Lớp';

  @override
  String get aiContinueKeyword => 'continue';

  @override
  String get projectCreate => 'Tạo';

  @override
  String projectCreated(Object name) {
    return 'Đã tạo dự án: $name';
  }

  @override
  String get projectName => 'Tên dự án';

  @override
  String get projectNameHint => 'Vui lòng nhập tên dự án';

  @override
  String get projectType => 'Loại dự án';

  @override
  String get newProject => 'Tạo dự án';

  @override
  String get visualType => 'Trực quan';

  @override
  String get traditionalType => 'Truyền thống';

  @override
  String get xposedScripts => 'Script Xposed';

  @override
  String get projectNameEmpty => 'Tên dự án không được để trống';

  @override
  String get formatCode => 'Định dạng mã';

  @override
  String get find => 'Tìm';

  @override
  String get replace => 'Thay thế';

  @override
  String get replaceWith => 'Thay bằng...';

  @override
  String get matchCase => 'Phân biệt hoa thường';

  @override
  String get regex => 'Regex';

  @override
  String get prevMatch => 'Trước';

  @override
  String get nextMatch => 'Sau';

  @override
  String get close => 'Đóng';

  @override
  String get replaceAll => 'Thay tất cả';

  @override
  String get searchCode => 'Tìm trong mã...';

  @override
  String get toggleReplace => 'Bật/tắt thay thế';

  @override
  String get aiConfigList => 'Danh sách cấu hình';

  @override
  String get aiConfigNew => 'Mới';

  @override
  String get aiConfigCurrent => 'Hiện tại';

  @override
  String get aiConfigEmpty =>
      'Chưa có cấu hình, hãy điền biểu mẫu bên dưới để lưu';

  @override
  String get aiConfigEditTitle => 'Sửa cấu hình';

  @override
  String get aiConfigNewTitle => 'Cấu hình mới';

  @override
  String get aiConfigName => 'Tên cấu hình';

  @override
  String get aiConfigNameHint => 'vd: OpenAI GPT-4';

  @override
  String get aiConfigSwitch => 'Chuyển sang cấu hình này';

  @override
  String get aiConfigDelete => 'Xóa cấu hình';

  @override
  String aiConfigDeleteConfirm(String name) {
    return 'Xóa cấu hình \'$name\'?';
  }

  @override
  String get aiApiType => 'Loại API';

  @override
  String get aiApiTypeOpenAI => 'Tương thích OpenAI';

  @override
  String get aiApiTypeOpenAIResponses => 'OpenAI Responses';

  @override
  String get aiApiTypeAnthropic => 'Anthropic Claude';

  @override
  String get aiTutorial => 'Hướng dẫn';

  @override
  String get aiBuiltinConfigName => 'Muxue API';

  @override
  String get aiBuiltinUseConfig => 'Dùng cấu hình tích hợp';

  @override
  String get aiBuiltinSwitching => 'Đang chuyển sang máy chủ Muxue tích hợp';

  @override
  String get aiBuyCardSecret => 'Mua mã truy cập';

  @override
  String get aiApiKeyConfigured => 'Đã cấu hình API Key';

  @override
  String get aiApiKeyNotConfigured => 'Chưa cấu hình API Key';

  @override
  String aiCurrentStatus(String status) {
    return 'Trạng thái: $status';
  }

  @override
  String aiCurrentInterface(String name) {
    return 'Endpoint hiện tại: $name';
  }

  @override
  String get terminal => 'Terminal';

  @override
  String get terminalFilterHint => 'Lọc thứ cấp...';

  @override
  String get autoScroll => 'Tự cuộn';

  @override
  String get clearPanel => 'Xóa khung nhìn';

  @override
  String get consoleClearViewTooltip =>
      'Chỉ xóa khung nhìn hiện tại; nhật ký đã lưu vẫn được giữ';

  @override
  String get noLogs => 'Chưa có đầu ra';

  @override
  String get noLogsFiltered => 'Không có nhật ký khớp';

  @override
  String get logcatFullscreen => 'Toàn màn hình';

  @override
  String get consoleSourceSession => 'Phiên';

  @override
  String get consoleSourceFrida => 'Frida';

  @override
  String get consoleSourceXposed => 'Xposed';

  @override
  String get consoleSourceApp => 'Ứng dụng';

  @override
  String get consoleSourceCore => 'Lõi';

  @override
  String get consoleSourceSystem => 'Hệ thống';

  @override
  String get consoleLevelDebug => 'Debug';

  @override
  String get consoleLevelInfo => 'Info';

  @override
  String get consoleLevelWarn => 'Warn';

  @override
  String get consoleLevelError => 'Lỗi';

  @override
  String get consoleAll => 'Tất cả';

  @override
  String get consoleHistory => 'Nhật ký script đã lưu';

  @override
  String get consolePauseOutput => 'Tạm dừng đầu ra';

  @override
  String get consoleResumeOutput => 'Tiếp tục đầu ra';

  @override
  String get consoleActions => 'Thao tác bảng điều khiển';

  @override
  String get consoleCopyVisible => 'Sao chép nhật ký hiển thị';

  @override
  String get consoleExportVisible => 'Xuất nhật ký hiển thị';

  @override
  String consoleCopied(Object count) {
    return 'Đã sao chép $count nhật ký';
  }

  @override
  String consoleCopiedTruncated(Object count, Object total) {
    return 'Quá nhiều nhật ký; đã sao chép $count mục mới nhất trong $total. Hãy dùng xuất để lấy đầy đủ.';
  }

  @override
  String get consoleRegexSearch => 'Tìm kiếm Regex';

  @override
  String get consoleCaseSensitive => 'Phân biệt hoa thường';

  @override
  String get consoleExpandStack => 'Mở rộng ngăn xếp';

  @override
  String get consoleCollapseStack => 'Thu gọn ngăn xếp';

  @override
  String get consoleExportDialogTitle => 'Xuất nhật ký bảng điều khiển';

  @override
  String get consoleNoHistory => 'Không có nhật ký script đã lưu';

  @override
  String get consoleLiveBelow => 'Đầu ra trực tiếp bên dưới';

  @override
  String get consoleLoadOlder => 'Tải nhật ký cũ hơn';

  @override
  String get consoleLogCopied => 'Đã sao chép nhật ký';

  @override
  String get consoleDeleteHistory => 'Xóa nhật ký của hội thoại này';

  @override
  String get consoleDeleteHistoryConfirmTitle => 'Xóa nhật ký lịch sử?';

  @override
  String get consoleDeleteHistoryConfirmMessage =>
      'Nhật ký script đã lưu của hội thoại này sẽ bị xóa vĩnh viễn. Không thể hoàn tác.';

  @override
  String get consoleDeleteHistoryDone =>
      'Đã xóa nhật ký lịch sử của hội thoại này';

  @override
  String get consoleDeleteHistoryUnavailable =>
      'Không có bản ghi đã lưu nào liên kết với phiên này';

  @override
  String get apiManual => 'Hướng dẫn';

  @override
  String get aiApiManualTitle => 'Trợ lý AI cho API';

  @override
  String get aiApiManualSubtitle => 'Hỏi tôi về cách dùng API JsxposedX';

  @override
  String get visualEditorTab => 'Trực quan';

  @override
  String get codeEditorTab => 'Mã';

  @override
  String get addBlock => 'Thêm khối';

  @override
  String get noBlocks => 'Chưa có khối hook';

  @override
  String get noBlocksHint => 'Nhấn nút bên dưới để thêm khối đầu tiên';

  @override
  String get blockHookMethod => 'Hook phương thức';

  @override
  String get blockHookMethodDesc =>
      'Hook một phương thức với callback trước/sau/thay thế';

  @override
  String get blockHookConstructor => 'Hook hàm khởi tạo';

  @override
  String get blockHookConstructorDesc => 'Hook hàm khởi tạo của một lớp';

  @override
  String get blockReturnConst => 'Trả về hằng số';

  @override
  String get blockReturnConstDesc => 'Buộc một phương thức trả về giá trị hằng';

  @override
  String get blockLogParams => 'Ghi nhật ký tham số';

  @override
  String get blockLogParamsDesc =>
      'Ghi nhật ký mọi tham số và giá trị trả về của một phương thức';

  @override
  String get blockSetField => 'Đặt trường';

  @override
  String get blockSetFieldDesc => 'Sửa giá trị trường (tĩnh hoặc thể hiện)';

  @override
  String get blockCustomCode => 'Mã tùy chỉnh';

  @override
  String get blockCustomCodeDesc => 'Viết mã JavaScript tự do';

  @override
  String get blockClassName => 'Tên lớp';

  @override
  String get blockClassNameHint => 'vd: com.example.MyClass';

  @override
  String get blockMethodName => 'Tên phương thức';

  @override
  String get blockMethodNameHint => 'vd: login';

  @override
  String get blockParamTypes => 'Kiểu tham số';

  @override
  String get blockParamTypesHint =>
      'phân tách bằng dấu phẩy, vd: int, java.lang.String, boolean';

  @override
  String get blockTiming => 'Thời điểm';

  @override
  String get blockTimingBefore => 'Trước';

  @override
  String get blockTimingAfter => 'Sau';

  @override
  String get blockTimingReplace => 'Thay thế';

  @override
  String get blockConstValue => 'Giá trị trả về';

  @override
  String get blockConstValueHint => 'vd: true';

  @override
  String get blockConstType => 'Kiểu giá trị';

  @override
  String get blockFieldName => 'Tên trường';

  @override
  String get blockFieldNameHint => 'vd: isVip';

  @override
  String get blockFieldValue => 'Giá trị trường';

  @override
  String get blockFieldValueHint => 'vd: true';

  @override
  String get blockIsStaticField => 'Trường tĩnh';

  @override
  String get blockCustomJs => 'Mã JavaScript';

  @override
  String get blockCustomJsHint => 'Jx.log(\"hello\");';

  @override
  String get blockSelectType => 'Chọn loại khối';

  @override
  String get blockHookBefore => 'Hook trước';

  @override
  String get blockHookAfter => 'Hook sau';

  @override
  String get blockHookReplace => 'Hook thay thế';

  @override
  String get blockBeforeConstructor => 'Trước hàm khởi tạo';

  @override
  String get blockAfterConstructor => 'Sau hàm khởi tạo';

  @override
  String get blockLog => 'Nhật ký';

  @override
  String get blockLogException => 'Ghi nhật ký ngoại lệ';

  @override
  String get blockConsoleLog => 'Console Log';

  @override
  String get blockStackTrace => 'Stack Trace';

  @override
  String get blockGetField => 'Lấy trường';

  @override
  String get blockGetInt => 'Lấy Int';

  @override
  String get blockSetInt => 'Đặt Int';

  @override
  String get blockGetBool => 'Lấy Bool';

  @override
  String get blockSetBool => 'Đặt Bool';

  @override
  String get blockGetArg => 'Lấy đối số';

  @override
  String get blockSetArg => 'Đặt đối số';

  @override
  String get blockGetResult => 'Lấy kết quả';

  @override
  String get blockSetResult => 'Đặt kết quả';

  @override
  String get blockCallMethod => 'Gọi phương thức';

  @override
  String get blockCallStatic => 'Gọi phương thức tĩnh';

  @override
  String get blockNewInstance => 'Tạo thể hiện mới';

  @override
  String get blockIf => 'If / Else';

  @override
  String get blockForLoop => 'Vòng lặp For';

  @override
  String get blockVarAssign => 'Biến';

  @override
  String get blockToast => 'Toast';

  @override
  String get blockGetApplication => 'Lấy Application';

  @override
  String get blockGetPackageName => 'Lấy tên gói';

  @override
  String get blockGetSharedPrefs => 'Lấy SharedPrefs';

  @override
  String get blockGetPrefString => 'Lấy Pref String';

  @override
  String get blockGetBuild => 'Lấy thông tin bản dựng';

  @override
  String get blockStartActivity => 'Mở Activity';

  @override
  String get blockFindClass => 'Tìm lớp';

  @override
  String get blockMessage => 'Tin nhắn';

  @override
  String get blockMessageHint => 'Nội dung nhật ký';

  @override
  String get blockTag => 'Thẻ';

  @override
  String get blockTagHint => 'vd: Net.request';

  @override
  String get blockValue => 'Giá trị';

  @override
  String get blockValueHint => 'vd: true';

  @override
  String get blockIndex => 'Chỉ số';

  @override
  String get blockIndexHint => 'vd: 0';

  @override
  String get blockVarName => 'Tên biến';

  @override
  String get blockVarNameHint => 'vd: result';

  @override
  String get blockArgs => 'Đối số';

  @override
  String get blockArgsHint =>
      'phân tách bằng dấu phẩy, vd: arg0, \"hello\", 123';

  @override
  String get blockCondition => 'Điều kiện';

  @override
  String get blockConditionHint => 'vd: x > 0';

  @override
  String get blockFrom => 'Từ';

  @override
  String get blockFromHint => 'vd: 0';

  @override
  String get blockTo => 'Đến';

  @override
  String get blockToHint => 'vd: 10';

  @override
  String get blockConstTypeHint => 'Chọn kiểu';

  @override
  String get blockPrefsName => 'Tên Prefs';

  @override
  String get blockPrefsNameHint => 'vd: app_config';

  @override
  String get blockPrefKey => 'Khóa';

  @override
  String get blockPrefKeyHint => 'vd: token';

  @override
  String get blockSlotBody => 'Thân';

  @override
  String get blockSlotBefore => 'Trước';

  @override
  String get blockSlotAfter => 'Sau';

  @override
  String get blockSlotThen => 'Thì';

  @override
  String get blockSlotElse => 'Ngược lại';

  @override
  String get blockConsoleWarn => 'Console Warn';

  @override
  String get blockConsoleError => 'Console Error';

  @override
  String get blockGetClassName => 'Lấy tên lớp';

  @override
  String get blockCallMethodTyped => 'Gọi phương thức (có kiểu)';

  @override
  String get blockCallStaticAuto => 'Gọi phương thức tĩnh (tự động)';

  @override
  String get blockNewInstanceTyped => 'Tạo thể hiện mới (có kiểu)';

  @override
  String get blockGetPrefInt => 'Lấy Pref Int';

  @override
  String get blockGetPrefBool => 'Lấy Pref Bool';

  @override
  String get blockGetSystemProp => 'Lấy thuộc tính hệ thống';

  @override
  String get blockLoadClass => 'Tải lớp';

  @override
  String get blockHookAllMethods => 'Hook mọi bản nạp chồng';

  @override
  String get blockHookAllConstructors => 'Hook mọi hàm khởi tạo';

  @override
  String get blockUnhook => 'Gỡ Hook';

  @override
  String get blockGetLong => 'Lấy Long';

  @override
  String get blockSetLong => 'Đặt giá trị Long';

  @override
  String get blockGetFloat => 'Lấy Float';

  @override
  String get blockSetFloat => 'Đặt Float';

  @override
  String get blockGetDouble => 'Lấy Double';

  @override
  String get blockSetDouble => 'Đặt Double';

  @override
  String get blockGetThrowable => 'Lấy Throwable';

  @override
  String get blockSetThrowable => 'Đặt Throwable';

  @override
  String get blockGetMethods => 'Lấy danh sách phương thức';

  @override
  String get blockGetFields => 'Lấy danh sách trường';

  @override
  String get blockInstanceOf => 'Instance Of';

  @override
  String get blockSetExtra => 'Đặt dữ liệu bổ sung';

  @override
  String get blockGetExtra => 'Lấy dữ liệu bổ sung';

  @override
  String get pickVariable => 'Chọn biến';

  @override
  String get contextVariables => 'Biến ngữ cảnh';

  @override
  String get userVariables => 'Biến người dùng';

  @override
  String get noVariablesAvailable => 'Không có biến khả dụng';

  @override
  String get collapseAll => 'Thu gọn tất cả';

  @override
  String get expandAll => 'Mở rộng tất cả';

  @override
  String get importScript => 'Nhập';

  @override
  String get selectScriptType => 'Chọn loại script';

  @override
  String get traditionalScriptDesc => 'Script Hook truyền thống';

  @override
  String get visualScriptDesc => 'Script trực quan';

  @override
  String get saveScript => 'Lưu';

  @override
  String get exportScript => 'Xuất';

  @override
  String get scriptSaved => 'Đã lưu script';

  @override
  String get scriptExported => 'Đã xuất script';

  @override
  String get reservedScriptFileName =>
      'Tên tệp nội bộ được dành riêng. Vui lòng dùng tên tệp khác';

  @override
  String aiScriptSavedTo(String target, String name) {
    return 'Đã lưu vào $target: $name';
  }

  @override
  String get runScript => 'Chạy';

  @override
  String aiScriptRunning(String target, String name) {
    return 'Đã bật script $target: $name';
  }

  @override
  String get exportConversation => 'Xuất';

  @override
  String get exportingConversation => 'Đang xuất hội thoại...';

  @override
  String conversationExported(String path) {
    return 'Đã xuất hội thoại tới $path';
  }

  @override
  String exportFailed(String error) {
    return 'Xuất thất bại: $error';
  }

  @override
  String get exportFormat => 'Định dạng xuất';

  @override
  String get exportOptions => 'Tùy chọn xuất';

  @override
  String get includeToolCalls => 'Bao gồm lệnh gọi công cụ';

  @override
  String get includeToolCallsDesc =>
      'Xuất các lệnh gọi và tham số công cụ của AI';

  @override
  String get includeThinking => 'Bao gồm quá trình suy nghĩ';

  @override
  String get includeThinkingDesc => 'Xuất nội dung suy luận và suy nghĩ của AI';

  @override
  String get preview => 'Xem trước';

  @override
  String get previewTruncated => 'Nội dung xem trước đã bị cắt bớt';

  @override
  String get copyToClipboard => 'Sao chép';

  @override
  String get copiedToClipboard => 'Đã sao chép vào bộ nhớ tạm';

  @override
  String get share => 'Chia sẻ';

  @override
  String get conversationExport => 'Xuất hội thoại';

  @override
  String get exportToFile => 'Lưu tệp';

  @override
  String aiScriptSaveFailed(String error) {
    return 'Lưu thất bại: $error';
  }

  @override
  String get manifestBasicInfo => 'Thông tin cơ bản';

  @override
  String get manifestPackage => 'Gói';

  @override
  String get manifestMinSdk => 'Min SDK';

  @override
  String get manifestTargetSdk => 'Target SDK';

  @override
  String get manifestDebuggable => 'Debuggable';

  @override
  String get manifestAllowBackup => 'Allow Backup';

  @override
  String manifestPermissions(int count) {
    return 'Quyền ($count)';
  }

  @override
  String get manifestNoPermissions => 'Không có quyền';

  @override
  String get manifestActivities => 'Activity';

  @override
  String get manifestServices => 'Service';

  @override
  String get manifestReceivers => 'Receiver';

  @override
  String get manifestProviders => 'Provider';

  @override
  String manifestNoItems(String name) {
    return 'Không có $name';
  }

  @override
  String get manifestExported => 'exported';

  @override
  String get apkNoAiSession => 'Chưa liên kết phiên AI';

  @override
  String get apkAiAnalyze => 'AI phân tích';

  @override
  String apkSentToAi(String name) {
    return 'Đã gửi tới AI: đang phân tích $name';
  }

  @override
  String apkAnalyzeSmaliPrompt(String className) {
    return 'Hãy phân tích mã Smali của $className, giải thích logic và đề xuất các điểm Hook khả thi.';
  }

  @override
  String apkAnalyzeJavaPrompt(String className) {
    return 'Hãy phân tích mã Java đã dịch ngược của $className, giải thích logic và đề xuất các điểm Hook khả thi.';
  }

  @override
  String get undo => 'Hoàn tác';

  @override
  String get redo => 'Làm lại';

  @override
  String get sendToAi => 'Gửi tới AI';

  @override
  String get pressBackAgainToExit => 'Nhấn quay lại lần nữa để thoát';

  @override
  String apkAnalyzeSelectedCode(
    String className,
    String language,
    String code,
  ) {
    return 'Sau đây là đoạn mã $language từ $className, hãy giúp tôi phân tích:\n\n$code';
  }

  @override
  String get dexSearchHint => 'Tìm tên lớp...';

  @override
  String dexNoClassFound(String keyword) {
    return 'Không tìm thấy lớp nào chứa \"$keyword\"';
  }

  @override
  String dexCopied(String name) {
    return 'Đã sao chép: $name';
  }

  @override
  String get dexCopyShortName => 'Sao chép tên lớp';

  @override
  String get dexCopyFullName => 'Sao chép tên đầy đủ';

  @override
  String get soAskAi => 'Hỏi AI';

  @override
  String soSentToAi(String name) {
    return 'Đã gửi tới AI: đang phân tích $name';
  }

  @override
  String get lsposedNotAvailable =>
      'Dịch vụ LSPosed không khả dụng. Hãy đảm bảo mô-đun đã được kích hoạt trong LSPosed rồi khởi động lại ứng dụng.';

  @override
  String lsposedAddingScope(String name) {
    return 'Đang yêu cầu thêm $name vào phạm vi...';
  }

  @override
  String lsposedScopeRequestedCheckNotification(String name) {
    return 'Đã gửi yêu cầu phạm vi cho $name. Kiểm tra thanh thông báo để phê duyệt.';
  }

  @override
  String lsposedAddFailed(String name) {
    return 'Thêm $name thất bại';
  }

  @override
  String get lsposedAddFailedService =>
      'Thêm thất bại: dịch vụ LSPosed không khả dụng';

  @override
  String get aiMethodDetail => 'Chi tiết phương thức';

  @override
  String get aiMethodName => 'Tên phương thức';

  @override
  String get aiMethodModifier => 'Bổ ngữ';

  @override
  String get aiMethodReturnType => 'Kiểu trả về';

  @override
  String get aiMethodParams => 'Tham số';

  @override
  String get aiMethodClass => 'Lớp';

  @override
  String get aiMethodHookHint => 'Gợi ý Hook';

  @override
  String get aiMethodCopyFull => 'Sao chép đường dẫn đầy đủ';

  @override
  String get overlayMemoryToolTitle => 'Công cụ bộ nhớ';

  @override
  String get overlayFloatingToolWindow => 'Cửa sổ công cụ nổi';

  @override
  String get overlayWindowNotificationContent => 'Lớp phủ đang chạy';

  @override
  String get overlayWindowFallbackTitle => 'Cửa sổ lớp phủ';

  @override
  String get overlayWindowUnknownSceneTitle => 'Cảnh lớp phủ không khả dụng';

  @override
  String get overlayWindowUnknownSceneDescription =>
      'Cảnh lớp phủ được yêu cầu chưa được đăng ký nên việc hiển thị đã bị dừng.';

  @override
  String get overlayQuickWorkspace => 'Không gian làm việc nhanh';

  @override
  String get overlayQuickWorkspaceDescription =>
      'Chạm vào bong bóng nổi để mở bảng này. Dùng các nút ở góc trên bên phải để thu nhỏ hoặc đóng.';

  @override
  String get overlayBubbleFeatureTitle => 'Bong bóng nổi';

  @override
  String get overlayBubbleFeatureDescription => 'Chạm một lần để mở bảng.';

  @override
  String get overlayPanelFeatureTitle => 'Bảng ổn định';

  @override
  String get overlayPanelFeatureDescription =>
      'Dùng cách hiển thị Material thuần để giảm lỗi hình ảnh.';

  @override
  String get overlayConnected => 'Lớp phủ đã kết nối';

  @override
  String get memoryToolTabSearch => 'Tìm kiếm';

  @override
  String get memoryToolTabBrowse => 'Duyệt';

  @override
  String get memoryToolTabPointer => 'Con trỏ';

  @override
  String get memoryToolTabEdit => 'Sửa';

  @override
  String get memoryToolTabSaved => 'Đã lưu';

  @override
  String get memoryToolTabWatch => 'Theo dõi';

  @override
  String get memoryToolSearchTabTitle => 'Tham số tìm kiếm';

  @override
  String get memoryToolSearchTabSubtitle =>
      'Dùng khu vực này cho quét đầu tiên, thu hẹp kết quả và các điểm vào đọc.';

  @override
  String get memoryToolSearchModeLabel => 'Chế độ';

  @override
  String get memoryToolActionPanelTitle => 'Bảng thao tác';

  @override
  String get memoryToolActionPanelSubtitle =>
      'Dành cho quét đầu tiên, quét tiếp theo và các thao tác đọc.';

  @override
  String get memoryToolFieldValue => 'Giá trị';

  @override
  String get memoryToolFieldValuePlaceholder => '100.0';

  @override
  String get memoryToolFieldValueHint => 'Nhập giá trị cần tìm';

  @override
  String get memoryToolFieldType => 'Kiểu';

  @override
  String get memoryToolFieldTypePlaceholder => 'Int32';

  @override
  String get memoryToolFieldScope => 'Phạm vi';

  @override
  String get memoryToolFieldScopePlaceholder => 'Toàn bộ bộ nhớ';

  @override
  String get memoryToolFieldSearchMode => 'Chế độ tìm kiếm';

  @override
  String get memoryToolFieldFuzzyMode => 'Bộ lọc mờ';

  @override
  String get memoryToolFieldValueCategory => 'Loại tìm kiếm';

  @override
  String get memoryToolFieldValueTypeOption => 'Định dạng tìm kiếm';

  @override
  String get memoryToolFieldRangeSection => 'Vùng tùy chỉnh';

  @override
  String get memoryToolTextEncodingLabel => 'Mã hóa văn bản';

  @override
  String get memoryToolTextEncodingUtf8 => 'UTF-8';

  @override
  String get memoryToolTextEncodingUtf16Le => 'UTF-16LE';

  @override
  String get memoryToolSearchExact => 'Quét chính xác';

  @override
  String get memoryToolSearchFuzzy => 'Quét mờ';

  @override
  String get memoryToolSearchFuzzyUnknown => 'Giá trị đầu không xác định';

  @override
  String get memoryToolSearchFuzzyUnchanged => 'Không đổi';

  @override
  String get memoryToolSearchFuzzyChanged => 'Đã thay đổi';

  @override
  String get memoryToolSearchFuzzyIncreased => 'Tăng';

  @override
  String get memoryToolSearchFuzzyDecreased => 'Giảm';

  @override
  String get memoryToolSearchFuzzyHint =>
      'Quét mờ đầu tiên có thể bắt đầu mà không cần giá trị. Nhập giá trị hiện tại khi lọc tiếp.';

  @override
  String get memoryToolSearchFuzzyUnsupportedHint =>
      'Quét mờ hiện chỉ hỗ trợ các kiểu số có độ rộng cố định.';

  @override
  String get memoryToolSearchBytesHint => 'Ví dụ: 12 34 AB CD';

  @override
  String get memoryToolSearchTextHint => 'Nhập văn bản cần tìm';

  @override
  String get memoryToolSearchTypePendingHint =>
      'Loại tìm kiếm này chưa được nối với lõi quét.';

  @override
  String get memoryToolRangePresetPendingHint =>
      'Các lần quét hiện vẫn dùng toàn bộ bộ nhớ đọc được. Preset vùng hiện chỉ có trên giao diện.';

  @override
  String get memoryToolEndianLabel => 'Little Endian';

  @override
  String get memoryToolValueCategoryInteger => 'Số nguyên';

  @override
  String get memoryToolValueCategoryDecimal => 'Số thập phân';

  @override
  String get memoryToolValueCategoryBytes => 'Byte';

  @override
  String get memoryToolValueCategoryText => 'Văn bản';

  @override
  String get memoryToolValueCategoryGroup => 'Nhóm';

  @override
  String get memoryToolValueCategoryAdvanced => 'Nâng cao';

  @override
  String get memoryToolValueTypeI8 => 'I8';

  @override
  String get memoryToolValueTypeI16 => 'I16';

  @override
  String get memoryToolValueTypeI32 => 'I32';

  @override
  String get memoryToolValueTypeI64 => 'I64';

  @override
  String get memoryToolValueTypeF32 => 'F32';

  @override
  String get memoryToolValueTypeF64 => 'F64';

  @override
  String get memoryToolValueTypeBytes => 'AOB';

  @override
  String get memoryToolValueTypeXor => 'XOR';

  @override
  String get memoryToolValueTypeAuto => 'AUTO';

  @override
  String get memoryToolValueTypeText => 'TEXT';

  @override
  String get memoryToolValueTypeGroup => 'GROUP';

  @override
  String get memoryToolRangePresetCommon => 'Thông dụng';

  @override
  String get memoryToolRangePresetJava => 'Java';

  @override
  String get memoryToolRangePresetNative => 'Native';

  @override
  String get memoryToolRangePresetCode => 'Mã';

  @override
  String get memoryToolRangePresetAll => 'Tất cả';

  @override
  String get memoryToolRangePresetCustom => 'Tùy chỉnh';

  @override
  String get memoryToolRangeSectionAnonymous => 'Ẩn danh';

  @override
  String get memoryToolRangeSectionJava => 'Java';

  @override
  String get memoryToolRangeSectionJavaHeap => 'Java Heap';

  @override
  String get memoryToolRangeSectionCAlloc => 'C Alloc';

  @override
  String get memoryToolRangeSectionCHeap => 'C Heap';

  @override
  String get memoryToolRangeSectionCData => 'C Data';

  @override
  String get memoryToolRangeSectionCBss => 'C Bss';

  @override
  String get memoryToolRangeSectionCodeApp => 'Mã ứng dụng';

  @override
  String get memoryToolRangeSectionCodeSys => 'Mã hệ thống';

  @override
  String get memoryToolRangeSectionStack => 'Stack';

  @override
  String get memoryToolRangeSectionAshmem => 'Ashmem';

  @override
  String get memoryToolRangeSectionOther => 'Khác';

  @override
  String get memoryToolRangeSectionBad => 'Lỗi';

  @override
  String get memoryToolActionFirstScan => 'Quét lần đầu';

  @override
  String get memoryToolActionNextScan => 'Quét tiếp';

  @override
  String get memoryToolActionRead => 'Đọc';

  @override
  String get memoryToolActionReset => 'Đặt lại phiên';

  @override
  String get memoryToolEditTabTitle => 'Không gian chỉnh sửa';

  @override
  String get memoryToolEditTabSubtitle =>
      'Nơi phù hợp để ghi địa chỉ, sửa hàng loạt và đóng băng giá trị.';

  @override
  String get memoryToolEditActionWriteValue =>
      'Ghi giá trị mới vào địa chỉ đích';

  @override
  String get memoryToolEditActionFreezeValue =>
      'Thêm kết quả vào danh sách đóng băng và giữ ổn định';

  @override
  String get memoryToolEditActionBatchWrite =>
      'Ghi hàng loạt vào các kết quả đã lọc';

  @override
  String get memoryToolPatchTabTitle => 'Bản vá & Script';

  @override
  String get memoryToolPatchTabSubtitle =>
      'Phù hợp cho vá hex, sửa asm và các thao tác khôi phục.';

  @override
  String get memoryToolPatchActionHex => 'Lối vào vá hex';

  @override
  String get memoryToolPatchActionAsm => 'Lối vào sửa assembly';

  @override
  String get memoryToolPatchActionRestore => 'Khôi phục giá trị gốc và bản vá';

  @override
  String get memoryToolWatchTabTitle => 'Danh sách theo dõi';

  @override
  String get memoryToolWatchTabSubtitle =>
      'Dùng tab này cho các giá trị theo dõi lâu dài và trạng thái đóng băng.';

  @override
  String get memoryToolSessionTitle => 'Phiên tìm kiếm';

  @override
  String get memoryToolSessionEmpty =>
      'Chưa có phiên hoạt động. Hãy bắt đầu bằng quét lần đầu.';

  @override
  String get memoryToolSessionMismatch =>
      'Phiên hiện tại thuộc về tiến trình khác. Hãy quét lần đầu lại.';

  @override
  String get memoryToolSessionPid => 'PID phiên';

  @override
  String get memoryToolSessionRegionCount => 'Vùng';

  @override
  String get memoryToolSessionResultCount => 'Kết quả';

  @override
  String get memoryToolSessionSelectedCount => 'Đã chọn';

  @override
  String get memoryToolSessionPageCount => 'Trang';

  @override
  String get memoryToolSessionRenderedCount => 'Đã hiển thị';

  @override
  String get memoryToolSessionBoundToCurrent => 'Gắn với tiến trình hiện tại';

  @override
  String get memoryToolTaskFirstScanTitle => 'Đang quét lần đầu';

  @override
  String get memoryToolTaskNextScanTitle => 'Đang quét tiếp';

  @override
  String get memoryToolTaskRunningHint =>
      'Đang đọc bộ nhớ của tiến trình đích. Bạn có thể hủy quét bất cứ lúc nào.';

  @override
  String get memoryToolTaskElapsedLabel => 'Đã trôi qua';

  @override
  String get memoryToolTaskRegionsLabel => 'Vùng';

  @override
  String get memoryToolTaskEntriesLabel => 'Ứng viên';

  @override
  String get memoryToolTaskBytesLabel => 'Byte';

  @override
  String get memoryToolTaskResultCountLabel => 'Kết quả';

  @override
  String get memoryToolTaskCancelAction => 'Hủy quét';

  @override
  String get memoryToolTaskCancelled => 'Đã hủy quét.';

  @override
  String get memoryToolTaskFailedFallback => 'Quét thất bại. Vui lòng thử lại.';

  @override
  String get memoryToolResultTitle => 'Kết quả khớp';

  @override
  String get memoryToolResultEmpty => 'Chưa có kết quả khớp.';

  @override
  String get memoryToolResultInactiveHint =>
      'Hãy quét lần đầu, các địa chỉ khớp sẽ hiển thị ở đây.';

  @override
  String get memoryToolResultAddress => 'Địa chỉ';

  @override
  String get memoryToolResultRegion => 'Vùng';

  @override
  String get memoryToolResultType => 'Loại';

  @override
  String get memoryToolResultValue => 'Giá trị';

  @override
  String get memoryToolResultPreviousValue => 'Trước đó';

  @override
  String get memoryToolFrozenBadge => 'Đã đóng băng';

  @override
  String get memoryToolResultDetailTitle => 'Chi tiết kết quả';

  @override
  String get memoryToolResultDetailActionsLabel => 'Thao tác nhanh';

  @override
  String get memoryToolResultDetailActionEdit => 'Sửa';

  @override
  String get memoryToolResultDetailActionWatch => 'Thêm vào theo dõi';

  @override
  String get memoryToolResultDetailActionCopyAddress => 'Sao chép địa chỉ';

  @override
  String get memoryToolResultDetailActionCopyValue => 'Sao chép giá trị';

  @override
  String get memoryToolResultActionPointerScan => 'Quét con trỏ';

  @override
  String get memoryToolResultActionAutoChaseStatic => 'Tự động định vị';

  @override
  String get memoryToolResultActionJumpToPointer => 'Nhảy tới con trỏ';

  @override
  String get memoryToolResultActionPreviewMemoryBlock =>
      'Xem trước khối bộ nhớ';

  @override
  String get memoryToolResultActionOffsetPreview => 'Tính độ lệch';

  @override
  String get memoryToolJumpAddressTitle => 'Nhảy tới địa chỉ';

  @override
  String get memoryToolJumpAddressFieldLabel => 'Địa chỉ đích';

  @override
  String get memoryToolJumpAddressAction => 'Nhảy tới địa chỉ đích';

  @override
  String get memoryToolJumpAddressInvalid => 'Địa chỉ không hợp lệ';

  @override
  String get memoryToolResultActionCopyHex => 'Sao chép thập lục phân';

  @override
  String get memoryToolResultActionCopyReverseHex =>
      'Sao chép thập lục phân đảo ngược';

  @override
  String get memoryToolPointerScanTitle => 'Quét con trỏ';

  @override
  String get memoryToolPointerAutoChaseTitle => 'Tự động định vị';

  @override
  String get memoryToolPointerTargetAddressLabel => 'Địa chỉ đích';

  @override
  String get memoryToolPointerWidthLabel => 'Độ rộng con trỏ';

  @override
  String get memoryToolPointerMaxOffsetLabel => 'Độ lệch tối đa';

  @override
  String get memoryToolPointerMaxDepthLabel => 'Độ sâu con trỏ';

  @override
  String get memoryToolPointerAlignmentLabel => 'Căn chỉnh';

  @override
  String get memoryToolPointerAlignmentPointerWidth => 'Dùng độ rộng con trỏ';

  @override
  String get memoryToolPointerInvalidMaxOffset => 'Nhập độ lệch hợp lệ.';

  @override
  String get memoryToolPointerInvalidMaxDepth => 'Nhập độ sâu từ 1 đến 12.';

  @override
  String get memoryToolPointerActionContinueSearch =>
      'Tiếp tục tìm con trỏ cấp trên';

  @override
  String get memoryToolPointerActionJumpToTarget => 'Nhảy tới đích của con trỏ';

  @override
  String get memoryToolPointerActionCopyPointerAddress =>
      'Sao chép địa chỉ con trỏ';

  @override
  String get memoryToolPointerActionCopyPointedAddress =>
      'Sao chép địa chỉ được trỏ tới';

  @override
  String get memoryToolPointerActionCopyTargetAddress =>
      'Sao chép địa chỉ đích';

  @override
  String get memoryToolPointerActionCopyExpression => 'Sao chép biểu thức';

  @override
  String get memoryToolPointerOffsetLabel => 'Độ lệch';

  @override
  String get memoryToolPointerBaseAddressLabel => 'Địa chỉ cơ sở';

  @override
  String get memoryToolPointerPointerAddressLabel => 'Địa chỉ con trỏ';

  @override
  String get memoryToolPointerBadgeAuto => 'Đề xuất';

  @override
  String get memoryToolPointerBadgeStatic => 'Tĩnh';

  @override
  String get memoryToolPointerEmpty =>
      'Nhấn giữ một kết quả tìm kiếm, duyệt hoặc đã lưu rồi chọn Quét con trỏ.';

  @override
  String memoryToolPointerLoadedCount(int loaded, int total) {
    return 'Đã tải $loaded / Tổng $total';
  }

  @override
  String get memoryToolPointerTaskRunningTitle => 'Đang quét con trỏ';

  @override
  String get memoryToolPointerStopReasonStaticReached => 'Đã tới vùng tĩnh';

  @override
  String get memoryToolPointerStopReasonNoMorePointers =>
      'Không còn con trỏ cấp trên';

  @override
  String get memoryToolPointerStopReasonMaxDepth => 'Đã đạt độ sâu con trỏ';

  @override
  String get memoryToolPointerStopReasonCancelled => 'Đã hủy';

  @override
  String get memoryToolPointerStopReasonFailed => 'Quét thất bại';

  @override
  String get memoryToolOffsetPreviewTitle => 'Xem trước độ lệch';

  @override
  String get memoryToolOffsetPreviewOffsetLabel => 'Độ lệch';

  @override
  String get memoryToolOffsetPreviewHexLabel => 'HEX';

  @override
  String get memoryToolOffsetPreviewTargetAddress => 'Địa chỉ đích';

  @override
  String get memoryToolOffsetPreviewTargetValue => 'Giá trị đích';

  @override
  String get memoryToolOffsetPreviewInvalid => 'Nhập độ lệch hợp lệ.';

  @override
  String get memoryToolOffsetPreviewUnreadable => 'Không thể đọc địa chỉ đích.';

  @override
  String get memoryToolBrowseEmpty =>
      'Nhấn giữ một kết quả tìm kiếm rồi chọn Xem trước khối bộ nhớ.';

  @override
  String get memoryToolResultActionTitle => 'Thao tác khác';

  @override
  String get memoryToolResultActionSelectCurrent => 'Chọn mục hiện tại';

  @override
  String get memoryToolResultActionSelectCurrentHint =>
      'Thêm kết quả hiện tại vào tập đã chọn để thao tác đồng loạt sau.';

  @override
  String get memoryToolResultActionStartMultiSelect => 'Vào chế độ chọn nhiều';

  @override
  String get memoryToolResultActionStartMultiSelectHint =>
      'Bắt đầu chọn nhiều và thao tác hàng loạt từ kết quả hiện tại.';

  @override
  String get memoryToolResultActionBatchEdit => 'Sửa hàng loạt';

  @override
  String get memoryToolResultActionBatchEditHint =>
      'Dành sẵn lối vào cho luồng ghi hàng loạt và sửa theo bộ lọc trong tương lai.';

  @override
  String get memoryToolBatchEditIncrementUnsupported =>
      'Chế độ tăng dần chỉ hỗ trợ kiểu số.';

  @override
  String get memoryToolBatchEditNoReadableResults =>
      'Không có kết quả đã chọn nào đọc được.';

  @override
  String get memoryToolBatchEditIncrementLabel => 'Tăng dần';

  @override
  String get memoryToolBatchEditStepLabel => 'Bước';

  @override
  String get memoryToolBatchEditPreviewLabel => 'Xem trước';

  @override
  String get memoryToolResultActionSaveToSaved => 'Lưu vào Đã lưu';

  @override
  String get memoryToolResultActionSaveToSavedHint =>
      'Thêm kết quả hiện tại vào danh sách đã lưu để sửa và đóng băng sau.';

  @override
  String memoryToolSavedToSavedMessage(Object count) {
    return 'Đã thêm $count mục vào Đã lưu';
  }

  @override
  String get memoryToolDebugAccessRead => 'Đọc';

  @override
  String get memoryToolDebugAccessWrite => 'Ghi';

  @override
  String get memoryToolDebugAccessReadWrite => 'Đọc/Ghi';

  @override
  String get memoryToolDebugBreakpointsTitle => 'Điểm dừng';

  @override
  String get memoryToolDebugBreakpointsTab => 'Điểm dừng';

  @override
  String get memoryToolDebugWritersTitle => 'Trình ghi';

  @override
  String get memoryToolDebugDetailTitle => 'Chi tiết';

  @override
  String get memoryToolDebugEmptyBreakpoints => 'Chưa có điểm dừng';

  @override
  String get memoryToolDebugEnabled => 'Bật';

  @override
  String get memoryToolDebugDisabled => 'Tắt';

  @override
  String get memoryToolDebugPauseOnHit => 'Tạm dừng khi trúng';

  @override
  String get memoryToolDebugRecordOnly => 'Chỉ ghi lại';

  @override
  String get memoryToolDebugHitCountUnit => 'lần trúng';

  @override
  String get memoryToolDebugLastHitPrefix => 'Lần trúng cuối';

  @override
  String get memoryToolDebugEmptyWriters =>
      'Không có nhóm trình ghi cho điểm dừng đã chọn';

  @override
  String get memoryToolDebugThreadCountUnit => 'luồng';

  @override
  String get memoryToolDebugEmptyDetail =>
      'Chọn một nhóm trình ghi để xem chi tiết';

  @override
  String get memoryToolDebugCurrentValue => 'Giá trị hiện tại';

  @override
  String get memoryToolDebugNoHitYet => 'Chưa có lần trúng';

  @override
  String get memoryToolDebugBreakpointAddress => 'Địa chỉ điểm dừng';

  @override
  String get memoryToolDebugPointer => 'Con trỏ';

  @override
  String get memoryToolDebugAnonymousModule => '[ẩn danh]';

  @override
  String get memoryToolDebugModuleOffset => 'Độ lệch mô-đun';

  @override
  String get memoryToolDebugInstruction => 'Lệnh';

  @override
  String get memoryToolDebugCommonRewrite => 'Ghi đè thông dụng';

  @override
  String get memoryToolDebugRecentHits => 'Lần trúng gần đây';

  @override
  String get memoryToolDebugStatBreakpoints => 'Điểm dừng';

  @override
  String get memoryToolDebugStatActive => 'Hoạt động';

  @override
  String get memoryToolDebugStatWriters => 'Trình ghi';

  @override
  String get memoryToolDebugStatCurrentHits => 'Lần trúng';

  @override
  String get memoryToolDebugStatPending => 'Đang chờ';

  @override
  String get memoryToolDebugStatLength => 'Độ dài';

  @override
  String get memoryToolDebugSelectProcessFirst => 'Hãy chọn tiến trình trước';

  @override
  String get memoryToolDebugSelectProcessHint =>
      'Tạo điểm theo dõi từ kết quả nhấn giữ để xem bản ghi lần trúng tại đây.';

  @override
  String get memoryToolDebugActionCopyValue => 'Sao chép giá trị';

  @override
  String get memoryToolDebugActionCopyHex => 'Sao chép Hex';

  @override
  String get memoryToolDebugActionCopyReverseHex => 'Sao chép Hex đảo ngược';

  @override
  String get memoryToolDebugActionBrowseAddress => 'Duyệt địa chỉ';

  @override
  String get memoryToolDebugActionPointerScan => 'Quét con trỏ';

  @override
  String get memoryToolDebugActionAutoChase => 'Tự động truy vết';

  @override
  String get memoryToolDebugActionCopyAddress => 'Sao chép địa chỉ';

  @override
  String get memoryToolDebugActionBrowseHitPointer => 'Duyệt con trỏ trúng';

  @override
  String get memoryToolDebugActionCopyModuleOffset => 'Sao chép độ lệch mô-đun';

  @override
  String get memoryToolDebugActionCopyInstruction => 'Sao chép lệnh';

  @override
  String get memoryToolDebugActionCopyRewrite => 'Sao chép ghi đè';

  @override
  String get memoryToolResultActionAddWatch => 'Thêm vào danh sách theo dõi';

  @override
  String get memoryToolResultActionAddWatchHint =>
      'Thêm kết quả hiện tại vào vùng theo dõi để quan sát liên tục.';

  @override
  String get memoryToolResultActionFreeze => 'Thêm vào hàng đợi đóng băng';

  @override
  String get memoryToolResultActionFreezeHint =>
      'Dành sẵn lối vào cho các thao tác đóng băng và giữ giá trị ổn định trong tương lai.';

  @override
  String get memoryToolSavedEmpty => 'Chưa có mục đã lưu';

  @override
  String get memoryToolResultCalculatorTitle => 'Độ lệch / XOR';

  @override
  String memoryToolResultCalculatorSummary(
    Object selectedCount,
    Object pairCount,
  ) {
    return 'Đã chọn $selectedCount, $pairCount cặp';
  }

  @override
  String get memoryToolResultCalculatorNeedAtLeastTwo =>
      'Chọn ít nhất 2 kết quả số nguyên.';

  @override
  String get memoryToolResultCalculatorValues => 'Giá trị';

  @override
  String get memoryToolResultCalculatorCombinations => 'Tổ hợp';

  @override
  String get memoryToolResultCalculatorOffset => 'Độ lệch';

  @override
  String get memoryToolResultCalculatorXor => 'XOR';

  @override
  String get memoryToolAssemblyPreviewTitle => 'Xem trước assembly';

  @override
  String memoryToolAssemblyPreviewCount(int count) {
    return '$count địa chỉ';
  }

  @override
  String get memoryToolAssemblyPreviewEmpty => 'Không thể hiển thị assembly.';

  @override
  String get memoryToolResultSelectionDialogTitle =>
      'Cài đặt danh sách kết quả';

  @override
  String get memoryToolResultSelectionSearchDescription =>
      'Kiểm soát số kết quả tìm kiếm được hiển thị hiện tại, đồng thời giới hạn chọn nhiều, lưu và thao tác hàng loạt.';

  @override
  String get memoryToolResultSelectionBrowseDescription =>
      'Kiểm soát sức chứa chọn ở trang duyệt và thống kê trang mà không xóa kết quả bộ nhớ đã tải.';

  @override
  String get memoryToolResultSelectionFieldLabel => 'Giới hạn mục';

  @override
  String get memoryToolResultSelectionHelperText =>
      'Khoảng khuyến nghị: 50 - 200. Giá trị lớn hơn khiến hiển thị và thao tác hàng loạt nặng hơn.';

  @override
  String get memoryToolResultSelectionPresetLabel => 'Giá trị đặt sẵn';

  @override
  String get memoryToolResultSelectionUnit => 'mục';

  @override
  String get memoryToolResultSelectionRequired => 'Nhập số nguyên lớn hơn 0.';

  @override
  String get memoryToolResultSelectionInvalid => 'Nhập số nguyên lớn hơn 0.';

  @override
  String memoryToolResultSelectionCurrent(int count) {
    return 'Giá trị hiện tại: $count mục';
  }

  @override
  String get memoryToolTargetProcess => 'Tiến trình đích';

  @override
  String get memoryToolValidationValueRequired =>
      'Hãy nhập giá trị tìm kiếm trước.';

  @override
  String get memoryToolValidationBytesInvalid =>
      'Mẫu byte không hợp lệ. Dùng hex có độ dài chẵn, ví dụ 12 34 AB.';

  @override
  String get memoryToolValidationIntegerInvalid =>
      'Kiểu số nguyên chỉ nhận số nguyên.';

  @override
  String get memoryToolValidationIntegerOutOfRange =>
      'Giá trị nguyên nằm ngoài phạm vi hỗ trợ của kiểu này.';

  @override
  String get memoryToolValidationDecimalInvalid =>
      'Nhập số thập phân hợp lệ cho kiểu này.';

  @override
  String get memoryToolValidationGroupInvalid =>
      'Định dạng tìm kiếm nhóm không hợp lệ. Ví dụ: i32:100;i32:200::32';

  @override
  String get memoryToolValidationGroupMissingWindow =>
      'Tìm kiếm nhóm thiếu ::window. Ví dụ: i32:100;i32:200::32';

  @override
  String get memoryToolValidationGroupInvalidWindow =>
      'Cửa sổ tìm kiếm nhóm phải là số nguyên lớn hơn 0.';

  @override
  String get memoryToolValidationGroupWindowTooLarge =>
      'Cửa sổ tìm kiếm nhóm hỗ trợ tối đa 4096 byte.';

  @override
  String get memoryToolValidationGroupTooFewConditions =>
      'Tìm kiếm nhóm cần ít nhất hai điều kiện.';

  @override
  String get memoryToolValidationTypeUnsupported =>
      'Kiểu tìm kiếm này chưa được nối với lõi quét.';

  @override
  String get memoryToolProcessTerminatedTitle => 'Tiến trình đích đã đóng';

  @override
  String get memoryToolProcessTerminatedDescription =>
      'Tiến trình đích đã chọn đã thoát. Phiên tìm kiếm và lựa chọn hiện tại đã bị xóa. Hãy chọn lại tiến trình trước khi tiếp tục.';

  @override
  String get memoryToolProcessTerminatedAction => 'OK';

  @override
  String get create => 'Tạo';

  @override
  String get createScript => 'Tạo Script';

  @override
  String get scriptName => 'Tên Script';

  @override
  String get newScript => 'Script mới';

  @override
  String get createSuccess => 'Tạo thành công';

  @override
  String get createFailed => 'Tạo thất bại';

  @override
  String get importSuccess => 'Nhập thành công';

  @override
  String get importFailed => 'Nhập thất bại';

  @override
  String get shareSuccess => 'Chia sẻ thành công';

  @override
  String get shareFailed => 'Chia sẻ thất bại';

  @override
  String get deleteScriptHint => 'Xác nhận xóa script này?';

  @override
  String get deleteSuccess => 'Xóa thành công';

  @override
  String get deleteFailed => 'Xóa thất bại';
}

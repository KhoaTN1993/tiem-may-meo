# Hướng dẫn đưa Tiệm May Mèo lên Google Play

Những bước dưới đây bạn tự làm trên Mac, vì đụng tới chữ ký ứng dụng và tài khoản Google Play của bạn. Phần đã chuẩn bị sẵn trong dự án:

- Icon: `assets/icon/` (Android dùng `icon_192.png`, icon thích ứng `icon_foreground_432.png` + `icon_background_432.png`, đã điền vào preset "Android").
- Màn chờ lúc mở game: `assets/ui/splash.png`, nền hồng.
- Ảnh cho trang Play trong `store/`: icon 512x512, ảnh bìa 1024x500, 6 ảnh chụp màn hình 1080x1920. Thư mục này không bị đóng gói vào game.
- Vẽ lại các ảnh trên (khi đổi hình mèo): `godot --path . -s tools/store/render_art.gd`.

## 1. Cài đồ nghề xuất Android (làm một lần)

1. Trong Godot: **Editor › Manage Export Templates › Download and Install** (bản 4.7.2).
2. Cài **JDK 17** và **Android SDK** (cách dễ nhất là cài Android Studio). Sau đó vào **Editor › Editor Settings › Export › Android**, điền đường dẫn **Java SDK Path** và **Android SDK Path**.
3. **Project › Install Android Build Template…** rồi bấm Install. Godot tạo thư mục `android/` (đã có trong .gitignore).

## 1b. Cài 2 plugin cho quảng cáo và gói Trọn bộ (làm một lần)

Từ bản gộp Kệ chỉ (12/12/2026), game có quảng cáo có thưởng và gói "Bỏ quảng cáo" (từ 13/12/2026 đổi thành gói "Trọn bộ", mã `full_game`). Code đã sẵn (`scripts/autoload/ads.gd`, `scripts/platform/admob.gd`, `scripts/autoload/store.gd`) và tự tìm plugin lúc chạy, nên chưa cài thì game vẫn chạy với quảng cáo giả lập.

1. **AdMob** của Poing Studios: AssetLib, tìm "AdMob", kiểm tra nhà phát hành là Poing Studios, tải về. Bật ở **Project Settings › Plugins**. Nếu thư viện Android không tự tải: **Project › Tools › AdMob Manager › Android › Download & Install**.
2. **GodotGooglePlayBilling** (plugin chính thức của Godot): AssetLib, tìm "Godot Google Play Billing", tải về vào `addons/GodotGooglePlayBilling/`, bật ở **Project Settings › Plugins**.
3. Tạo tài khoản **AdMob**, thêm ứng dụng Android "Tiệm May Mèo", lấy **App ID** (dạng `ca-app-pub-…~…`) và điền ở **Project Settings › General › Admob › General › Android** (bật Enabled).
4. Tạo 2 đơn vị quảng cáo: **Rewarded** và **Interstitial**. Điền mã (dạng `ca-app-pub-…/…`) vào `REAL_REWARDED` và `REAL_INTERSTITIAL` trong `scripts/platform/ad_ids.gd`. Bản debug luôn dùng mã thử của Google.
5. Trong AdMob, vào **Privacy & messaging** tạo thông báo GDPR để form hỏi đồng ý có nội dung.
6. Đừng bấm quảng cáo thật của chính mình, AdMob có thể khoá tài khoản.

Quảng cáo xen giữa chỉ có ở Kệ chỉ (từ màn 6, cách nhau ít nhất 3 màn và 90 giây). Phần tiệm chỉ có quảng cáo có thưởng do người chơi tự chọn.

## 2. Tạo khóa ký bản phát hành (làm một lần, giữ thật kỹ)

Mở Terminal, chạy (đổi đường dẫn nếu muốn):

```
mkdir -p ~/keystores && keytool -genkeypair -v -keystore ~/keystores/tiem-may-meo.keystore -alias tiemmaymeo -keyalg RSA -keysize 2048 -validity 10000
```

- Máy hỏi mật khẩu và vài thông tin (tên, tổ chức, quốc gia VN). Ghi mật khẩu vào trình quản lý mật khẩu.
- Sao lưu file `.keystore` ra chỗ khác (ổ ngoài, Google Drive riêng). Mất file này thì không cập nhật game được nữa.
- Không đưa file này lên GitHub. `.gitignore` đã chặn `*.keystore`.

## 3. Cài preset Android để ra file AAB

**Project › Export… › Android**:

1. **Gradle Build › Use Gradle Build** và **Export Format: Export AAB** đã bật sẵn trong preset (cần cho 2 plugin ở bước 1b). Quyền **Internet** và **Access Network State** cũng đã bật sẵn cho quảng cáo.
2. **Keystore › Release**: chọn file `~/keystores/tiem-may-meo.keystore`, **Release User** = `tiemmaymeo`, **Release Password** = mật khẩu ở bước 2. Godot cất mật khẩu trong `.godot/export_credentials.cfg`, không ghi vào file preset.
3. **Version › Code**: mỗi lần nộp bản mới phải tăng (1, 2, 3…). **Version › Name**: ví dụ `1.0.0`.
4. Bấm **Export Project**, bỏ chọn **Export With Debug**, lưu thành `export/tiem-may-meo.aab`.

Trước khi nộp, nên cài thử APK lên điện thoại thật (Export Format: APK, bật Export With Debug) và chơi trọn một ngày.

## 4. Trên Google Play Console

1. **Tạo ứng dụng**: tên "Tiệm May Mèo", loại Trò chơi, Miễn phí.
2. **Sản phẩm trong ứng dụng**: Monetize › Products › In-app products, tạo **`full_game`** (tên hiển thị "Trọn bộ Tiệm May Mèo", mô tả "Chơi các trò nhỏ không giới hạn lượt mỗi ngày và bỏ quảng cáo xen giữa", giá 199.000 ₫ theo Khoa chốt 13/12/2026), gõ đúng mã. Không tạo `no_ads` nữa. Sản phẩm chỉ tạo được sau khi đã tải lên ít nhất một bản build có quyền BILLING (plugin tự thêm). Thêm email của bạn vào **License testing** để mua thử không mất tiền.
3. **Trang thông tin cửa hàng**: dùng ảnh trong `store/`. Gợi ý chữ:
   - Mô tả ngắn: `Làm thợ phụ tiệm may mèo: đo, cắt, may đồ cho khách mèo dễ thương.`
   - Mô tả đầy đủ:
     ```
     Chào mừng bạn đến Tiệm May Mèo Ngọc Linh!
     Bạn là thợ phụ mới của ông chủ mèo đeo kính. Mỗi ngày có khách mèo ghé tiệm: chàng nhân viên văn phòng cần bộ vest, cô nàng mê tiệc muốn đầm mới, Bà Ngoại chuẩn bị mừng thọ…
     • Nghe khách dặn, chọn đúng loại đồ, vải và màu.
     • Đo, cắt, may qua ba trò chơi nhỏ bằng một ngón tay.
     • Theo dõi câu chuyện 6 chương, tới Đêm hội Áo dài đêm ba mươi Tết.
     • Làm thân với khách quen để nghe chuyện riêng và nhận đơn đặc biệt.
     • Trang trí tiệm theo ý bạn, đón Tết với đèn lồng, hoa đào và lì xì.
     • Góc trò chơi: chơi thêm Kệ chỉ, xếp cuộn chỉ cùng màu, xu dùng chung với tiệm.
     Game chơi không cần mạng. Mỗi trò nhỏ có lượt chơi miễn phí mỗi ngày, xem quảng cáo để chơi thêm, hoặc mua gói Trọn bộ một lần để chơi không giới hạn và bỏ quảng cáo xen giữa.
     ```
4. **Chính sách quyền riêng tư**: trang phải nói thêm là bản Android có quảng cáo Google AdMob. Điền link trong `data/shop_info.json` (`privacy_url`). Trang này nằm ở dự án web `nhamay-ngoclinh`, nhánh `claude/tiem-may-meo-privacy`, **chưa đưa lên mạng**. Cần gộp và deploy trước để link mở được.
5. **Quảng cáo**: chọn "Có, ứng dụng chứa quảng cáo".
6. **An toàn dữ liệu**: tiến trình chỉ lưu trên máy, nhưng SDK AdMob thu thập mã thiết bị (Device or other IDs) và dữ liệu chẩn đoán để hiện quảng cáo. Khai đúng theo hướng dẫn của Google cho AdMob.
7. **Xếp hạng nội dung**: làm bảng câu hỏi; game không bạo lực, không cờ bạc, không chat.
8. **Đối tượng mục tiêu**: game có quảng cáo nên chọn từ 13 tuổi trở lên, không chọn nhóm trẻ em (nếu chọn trẻ em thì phải dùng quảng cáo theo chính sách Gia đình).
9. Tải file `.aab` lên kênh **Kiểm thử nội bộ** trước. Tài khoản nhà phát triển cá nhân mới thường phải chạy **kiểm thử kín** với một số người thử trong một số ngày trước khi được phát hành chính thức; con số cụ thể xem trong Play Console.

## 5. Việc còn chờ bạn quyết

- **Mã giảm giá** `MEOMAY10`, mức giảm và hạn trong `data/shop_info.json` đang là bản tạm, chờ tiệm chốt.
- **Chia sẻ ảnh (A4)**: hiện game lưu ảnh vào thư mục Ảnh › TiemMayMeo; trên Android 10 trở lên có máy không cho lưu thẳng, khi đó ảnh nằm trong bộ nhớ riêng của game. Muốn có nút gửi Zalo/Facebook thì cần thêm một plugin Android cho Godot và thử trên điện thoại thật. Nên quyết sau khi chạy thử APK.
- **Đăng bản web mới lên itch.io**: **Project › Export… › Web › Export Project** ra `export/web/index.html`, nén cả thư mục `export/web` thành `export/tiem-may-meo-web.zip`, rồi vào trang chỉnh sửa game trên itch.io, xóa file cũ và tải file zip mới (đánh dấu "This file will be played in the browser").

<p align="center">
  <img src="store/feature-1024x500.png" alt="Tiệm May Mèo Ngọc Linh – Đo, cắt, may cho khách mèo" width="720">
</p>

<h1 align="center">Tiệm May Mèo Ngọc Linh</h1>

<p align="center">
  Game quản lý tiệm may nhẹ nhàng: đo, cắt, may đồ cho khách mèo, chơi một tay, mỗi lượt 3–5 phút.<br>
  <i>A cozy portrait tailor-shop game: measure, cut and sew outfits for cat customers. Vietnamese only.</i>
</p>

<p align="center">
  <a href="https://khoatn1993.itch.io/tiem-may-meo"><img alt="Chơi trên itch.io" src="https://img.shields.io/badge/itch.io-Ch%C6%A1i_th%E1%BB%AD_tr%C3%AAn_web-FA5C5C?logo=itchdotio&logoColor=white"></a>
  <img alt="Godot" src="https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white">
  <img alt="Android" src="https://img.shields.io/badge/Android-AAB-3DDC84?logo=android&logoColor=white">
</p>

<p align="center">
  <img src="store/screenshot-1.png" width="150" alt="Màn chính">
  <img src="store/screenshot-2.png" width="150" alt="Khách mèo đặt đơn trong tiệm">
  <img src="store/screenshot-3.png" width="150" alt="Cảnh kể chuyện chương 5">
  <img src="store/screenshot-4.png" width="150" alt="Sổ khách quen">
  <img src="store/screenshot-5.png" width="150" alt="Đơn Tết">
  <img src="store/screenshot-6.png" width="150" alt="Trang trí tiệm">
</p>

---

## Cách chơi

1. Khách mèo bước vào tiệm và nói yêu cầu (ví dụ Bin: "Cháu cần bộ vest xanh navy đi làm!").
2. Chọn đúng **loại đồ, vải và màu**.
3. Chơi 3 mini-game: **Đo** (bấm đúng lúc thước dừng), **Cắt** (kéo theo đường phấn), **May** (giữ ngón theo đường chỉ).
4. Khách **thử đồ trước gương**, chấm 1–3 sao và trả xu.
5. Dùng xu **nâng cấp tiệm**, mua đồ trang trí, mở khoá khách mới.

## Có gì trong game

- **Cốt truyện 6 chương**, kết ở Đêm hội Áo dài; xem lại trong Sổ truyện.
- **Việc hôm nay:** 3 việc mới mỗi ngày, có chuỗi ngày liên tiếp.
- **Sổ khách quen:** 6 khách (Bin, Mi, Bố Tôm, Bông, Bà Ngoại, Mướp), mỗi khách lên tới 3 tim, mở chuyện riêng, đơn đặc biệt và quà.
- **30 đơn** theo đúng dịch vụ tiệm thật: vest, sửa đồ, đầm tiệc, áo dài, đồng phục.
- **Sự kiện Tết** 23/01–21/02/2027: đơn Tết, lì xì, nhạc Tết, đồ treo miễn phí.
- **Trang trí tiệm:** chậu cây, đèn nháy, giấy dán tường…
- **Mèo hiếm và Sổ sưu tập:** 9 mèo hiếm (Cô Ba Nón Lá, Tèo Đèn Nháy, Họa sĩ Xiêm, Mèo Thần Tài, Vua Mèo…) chỉ ghé khi tiệm bày đúng món đồ chúng thích, để lại xu và kỷ vật; mèo đã gặp ghi vào Sổ sưu tập (Sổ tay), mèo chưa gặp hiện bóng mờ kèm gợi ý.
- **Mèo phụ việc Mun** (từ ngày 3): lúc tắt game, Mun vẫn may và để dành xu tối đa 8 giờ; vào màn đầu để nhận, xem quảng cáo được gấp đôi. Nâng cấp tiệm và gặp thêm mèo hiếm thì Mun may nhanh hơn.
- **Thẻ tích dấu tuần** (trong Việc hôm nay): khách khen 3 sao, chơi xong lượt trò nhỏ, mèo hiếm ghé, xong cả 3 việc thì được đóng dấu chân mèo (tối đa 4 dấu/ngày); đủ 4, 8, 12 dấu nhận xu và phiếu làm lại; thứ Hai thẻ làm mới.
- **Album ảnh** (Sổ tay › Album ảnh): mỗi lần khách nhận đồ, ảnh khách mặc đúng bộ đó (màu, họa tiết, cúc đẹp) tự dán vào album; mỗi khách một trang, mỗi món khách hay đặt một ô; may lại được sao cao hơn thì thay ảnh; đủ trang được 100 xu; chạm ảnh để xem to và lưu về máy.
- **Lần đầu mở game:** 3 trang giới thiệu ngắn (tiệm là gì, cách chơi, trò nhỏ mở thế nào), xem lại ở Sổ tay › Giới thiệu nhanh. Ông chủ nói rõ việc ở tiệm trước khi khách đầu tiên vào.
- **Trò nhỏ mở dần:** nút Trò chơi có ngay từ đầu. May xong 3 khách mở Kệ chỉ, sau đó mỗi khách mở thêm một trò (thứ tự và số khách ở `game_unlock` trong `data/shop_info.json`). Trò chưa mở có ổ khóa và ghi còn bao nhiêu khách; mở trò mới thì phòng thử đồ báo và nút Trò chơi có chấm đỏ. Mua gói Trọn bộ thì mở hết.
- **Góc trò chơi:** chơi thêm **Kệ chỉ** (xếp cuộn chỉ cùng màu, gộp từ game Mèo Xếp Chỉ; mỗi màn thắng được một cuộn chỉ màu hiếm, đủ 4 cuộn thì mở màu bạc hà, tím, cam đất ở tiệm), xu dùng chung với tiệm; **Ủi đồ** (kéo bàn ủi cho phẳng nếp trước khi nguội, được "đồ phẳng phiu" để khách trả thêm) và **Xâu kim** (chạm đúng lúc, được cuộn chỉ mới làm bước May dễ hơn); **Nhớ số đo** (nhớ số khách đọc rồi chọn đúng, thêm điểm thân thiết với khách quen); **Thử thách May và Cắt** (cắt rồi may từng mảnh, càng lúc càng nhanh, mảnh đạt 90 điểm được kéo vàng hoặc kim vàng giúp đơn sau ở tiệm dễ đạt điểm cao); **Ghép mảnh vải** (kéo mảnh vải vụn ghép kín tấm chăn trước khi hết giờ, mỗi tấm được một mảnh vải hiếm, đủ mảnh thì mở họa tiết chấm bi, kẻ sọc, hoa nhí cho đơn ở tiệm, khách trả thêm); **Ghép cúc áo** (kiểu ghép 3: đổi chỗ cúc để có hàng 3 cúc cùng loại, gom đủ cúc cho khách trong số nước đổi cho phép, được cúc đẹp làm đơn sau ở tiệm được trả thêm, gom đủ thì nhận Lọ cúc đẹp bày trên quầy); **Tìm đồ thất lạc** (tìm các món trong danh sách trên bàn may bừa bộn trước khi hết giờ, bàn sau nhiều đồ hơn và đồ nhỏ hơn, mỗi bàn xong được một phiếu làm lại để bước may chưa đạt ở tiệm làm lại không cần xem quảng cáo); **Đính hạt cườm** (kéo sợi chỉ nối hai hạt cùng màu, các sợi không cắt nhau và phủ kín miếng vải, mỗi miếng xong thành vòng cườm tặng khách quen, gom đủ thì nhận Rèm hạt cườm treo cạnh cửa sổ); **Gói quà** (chạm ô trên nắp hộp để xoay khúc ruy băng, nối thành một dải liền về chiếc nơ, không còn đầu hở; gói đủ 10 hộp thì nhận Chồng hộp quà đặt cạnh cửa tiệm).
- **Ghé tiệm thật:** địa chỉ, giờ mở cửa, mở bản đồ, Zalo, gọi điện; xong chương được tặng mã giảm giá dùng ở tiệm.
- Khó dần theo ngày: thước nhanh hơn, vùng xanh hẹp hơn, đơn gấp, may ẩu là khách bỏ về; chuỗi đơn 3 sao có thưởng. Ai muốn chơi nhẹ nhàng thì bật Chế độ Thư thả trong Cài đặt.
- Không đăng nhập, chơi không cần mạng. Bản Android có quảng cáo tuỳ chọn để làm lại bước may, xin khách cho may lại, nhận gấp đôi xu cuối ngày, thêm lượt ở Kệ chỉ. Trò nhỏ ở Góc trò chơi có 3 lượt miễn phí mỗi ngày, xem quảng cáo được thêm lượt; gói Trọn bộ (mua một lần) cho chơi không giới hạn và bỏ quảng cáo xen giữa. Bản web không giới hạn lượt.

Game làm để quảng bá cho tiệm may Ngọc Linh ngoài đời, dùng chung dàn nhân vật mèo với các clip của tiệm.

## Chạy và xuất bản

Cần **Godot 4.7.x** (bản Standard, không cần .NET).

1. Mở Godot, **Import** file `project.godot`.
2. Bấm **F5** để chơi trên máy. Mỗi mini-game chạy riêng được bằng **F6** khi đang mở scene của nó.
3. Xuất bản:
   - **Android:** preset "Android" trong `export_presets.cfg`. Các bước ký, xuất AAB và nộp Google Play ở [HUONG-DAN-LEN-PLAY.md](HUONG-DAN-LEN-PLAY.md).
   - **Web (itch.io):** preset "Web" xuất ra `export/web/`, nén thành zip rồi tải lên itch.io.

Tạo lại nhạc và tiếng động: `python3 tools/audio/make_audio.py`.

## Cấu trúc thư mục

```
scenes/        # mỗi màn một .tscn rất mỏng, giao diện dựng bằng code
scripts/       # GDScript: autoload, màn hình, mini-game, ui/ dùng chung, quảng cáo (platform/)
ke_chi/        # mini-game Kệ chỉ: luật (core/), giao diện, autoload riêng
tests/         # run_tests.gd (lõi Kệ chỉ) và smoke.tscn (chạy thử cả game)
data/          # khách, đồ, nâng cấp, cốt truyện, việc hôm nay, sự kiện… (JSON)
assets/        # font Itim, âm thanh, icon, màn chờ
store/         # icon, ảnh bìa và ảnh chụp cho Google Play
tools/         # script tổng hợp nhạc và vẽ ảnh store
```

Autoload theo thứ tự: `Data` → `GameState` → `Story` → `Daily` → `Friends` → `Audio` → `Events` → `SceneRouter` → `SaveGame` → `Portal` → `Lang` → `Sfx` → `Music` → `Ads` → `Store` → `Visitors` → `Helper` → `Stamps`.
Tiến trình lưu ở `user://save.json`, Kệ chỉ lưu riêng ở `user://ke_chi.json`.

Kiểm tra không cần màn hình:

```
godot --headless --path . --import < /dev/null
godot --headless --path . -s res://tests/run_tests.gd < /dev/null
godot --headless --path . res://tests/smoke.tscn < /dev/null
```

## Thông số

| | |
|---|---|
| Engine | Godot 4.7, GDScript có khai báo kiểu |
| Màn hình | Dọc 1080×1920, chạm một ngón |
| Ngôn ngữ | Tiếng Việt (font Itim) |
| Nền tảng | Android, Web |

## Tài liệu

- [KE-HOACH.md](KE-HOACH.md): kế hoạch làm game, các mốc và kế hoạch nâng cấp (mục 11)
- [HUONG-DAN-LEN-PLAY.md](HUONG-DAN-LEN-PLAY.md): lên Google Play và itch.io
- [CLAUDE.md](CLAUDE.md): luật dự án và cách code được tổ chức
- [CREDITS.md](CREDITS.md): ghi công font, engine; hình và nhạc đều do dự án tự làm

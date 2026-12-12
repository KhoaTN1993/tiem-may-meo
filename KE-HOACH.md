# Kế hoạch làm game "Tiệm May Mèo Ngọc Linh" cho Android

Viết ngày 07/12/2026. Đây là kế hoạch để anh tự làm trong **VS Code + Claude Code**. Làm theo thứ tự từ trên xuống. Mỗi mốc có sẵn **prompt dán vào Claude Code**.

---

## 1. Game là gì (chốt concept)

**Tên tạm:** Tiệm May Mèo Ngọc Linh
**Thể loại:** game quản lý tiệm may nhẹ nhàng + mini-game may đồ + phòng thử đồ. Màn hình dọc, chơi một tay, mỗi lượt 3–5 phút.

**Vòng chơi chính (core loop):**
1. Khách mèo bước vào tiệm, bong bóng thoại hiện yêu cầu (ví dụ Bin: "Cháu cần bộ vest xanh navy đi làm!").
2. Người chơi (vai Ông chủ tiệm) chọn **loại đồ + vải + màu** đúng yêu cầu.
3. Chơi 3 mini-game ngắn: **Đo** (bấm đúng lúc thước dây dừng ở số đo) → **Cắt** (kéo ngón tay theo đường phấn) → **May** (giữ ngón theo đường chỉ, không lệch).
4. Khách **thử đồ trước gương vàng**, chấm sao 1–3 ⭐, trả xu.
5. Dùng xu **nâng cấp tiệm** (máy may nhanh hơn, thêm kệ vải, thêm mẫu đồ) và mở khóa khách mới.

**Nhân vật:** dùng đúng dàn mèo trong clip (Ông chủ, Bin, Mi, Bố Tôm, Mẹ Na, Bông, Bà Ngoại, Mướp). Người xem clip sẽ nhận ra, game và clip quảng bá lẫn nhau.

**Đồ may theo đúng dịch vụ thật của tiệm:** vest, sửa đồ/lên lai, đầm tiệc, áo dài (Tết, cưới, mừng thọ), đồng phục quán/công ty, đồng phục học sinh.

**Phần quảng bá tiệm thật (làm ở mốc 7):**
- Nút **"Ghé tiệm thật"**: địa chỉ, giờ mở cửa, mở Google Maps / Zalo / Facebook / gọi điện.
- **Mã giảm giá thật**: hoàn thành chương (ví dụ xong 10 khách 3 sao) thì nhận mã, khách mang ra tiệm đọc mã là được giảm. Mã giống nhau cho mọi người là đủ (ví dụ `MEOMAY10`), đổi mã theo mùa bằng cách ra bản cập nhật.
- Màn hình kết có logo "Nhà may NGỌC LINH" giống màn kết clip.

### Phạm vi bản đầu tiên (MVP), cố ý làm nhỏ
- 1 màn hình tiệm, 5 khách (Bin, Mi, Bố Tôm, Bông, Bà Ngoại), 6 loại đồ, 3 mini-game, 1 phòng thử đồ, 5 nâng cấp, lưu tiến trình, nút ghé tiệm + mã giảm giá.
- **Không** làm trong bản đầu: quảng cáo, mua trong app, đăng nhập, bảng xếp hạng, online. Không có thì giấy tờ trên Google Play đơn giản hơn rất nhiều.

---

## 2. Công cụ: chọn **Godot 4** (khuyên dùng)

| | Godot 4 (khuyên) | Flutter + Flame | Unity |
|---|---|---|---|
| Giá | Miễn phí hoàn toàn | Miễn phí | Miễn phí có điều kiện, nặng |
| Hợp game 2D kéo thả, chạm | Rất hợp, có sẵn hoạt ảnh, âm thanh, UI | Được, nhưng phải tự ghép nhiều thứ | Hợp nhưng quá nặng cho Mac mini 16GB |
| Code | GDScript, giống Python, dễ đọc | Dart | C# |
| Claude Code sửa được không | Được: code `.gd` và cảnh `.tscn` đều là file chữ | Được | Được, nhưng cảnh là file khó đọc |
| Xuất Android | Có sẵn, xuất APK để thử và AAB để lên Play | Có | Có |

**Lý do chọn Godot:** anh không phải lập trình viên chuyên, nên cần một công cụ miễn phí, nhẹ, có sẵn nút **Chạy (F5)** để xem ngay, và Claude Code đọc/sửa được toàn bộ file. Godot đáp ứng cả bốn. Anh đã quen Python khi chạy script dựng clip, GDScript gần giống vậy.

Bản dùng: **Godot 4.7.x** (bản ổn định mới nhất lúc viết là 4.7.2, ra 18/08/2026). Nếu có bản 4.7.x mới hơn thì lấy bản mới nhất.

**Cách làm việc hằng ngày:**
- **VS Code + Claude Code**: ra lệnh cho Claude viết/sửa code.
- **Godot Editor** mở song song: bấm **F5** để chạy thử trên máy, bấm nút Android để chạy thẳng trên điện thoại.
- Claude Code **không nhìn thấy** màn hình game. Khi có lỗi, anh copy dòng lỗi màu đỏ ở tab *Output/Debugger* của Godot dán cho Claude, hoặc chụp màn hình kéo vào khung chat Claude Code.

---

## 3. Cài đặt trên Mac (làm 1 lần, khoảng 1–2 tiếng)

1. **Godot 4.7.x (bản Standard, không cần .NET)**: tải ở godotengine.org/download/macos, kéo vào Applications.
2. **Android Studio** (chỉ để lấy Android SDK): developer.android.com/studio. Mở lên, vào *More Actions → SDK Manager*:
   - Tab *SDK Platforms*: tick **Android 16 (API 36)**.
   - Tab *SDK Tools*: tick **Android SDK Build-Tools**, **Android SDK Platform-Tools**, **Android SDK Command-line Tools (latest)**, **NDK (Side by side)**, **CMake**.
   - Ghi lại đường dẫn SDK (thường là `/Users/khoa/Library/Android/sdk`).
3. **Java JDK 17**: dễ nhất là Terminal: `brew install openjdk@17` (nếu chưa có Homebrew thì cài ở brew.sh). Hoặc tải "Temurin 17" ở adoptium.net.
4. Trong Godot: *Editor → Editor Settings → Export → Android*: điền **Java SDK Path** (JDK 17) và **Android SDK Path**.
5. **VS Code**: cài extension **godot-tools** (để tô màu và gợi ý code GDScript) và **Claude Code**.
6. **Git**: Terminal gõ `git --version`, nếu Mac hỏi cài Command Line Tools thì đồng ý. Git giúp quay lại bản cũ khi Claude sửa hỏng.
7. **Điện thoại Android**: *Cài đặt → Thông tin điện thoại* → bấm 7 lần vào *Số hiệu bản tạo (Build number)* → vào *Tùy chọn nhà phát triển* bật **Gỡ lỗi USB**. Cắm cáp vào Mac, điện thoại hỏi thì bấm *Cho phép*.

---

## 4. Cấu trúc thư mục dự án

Tạo thư mục, ví dụ `~/Projects/tiem-may-meo/`, mở bằng VS Code:

```
tiem-may-meo/
├── CLAUDE.md                 ← "luật nhà" cho Claude Code (nội dung ở mục 5)
├── KE-HOACH.md               ← chép file kế hoạch này vào đây
├── project.godot
├── scenes/
│   ├── main_menu.tscn
│   ├── shop.tscn             ← màn hình tiệm, khách vào/ra
│   ├── order_select.tscn     ← chọn loại đồ, vải, màu
│   ├── minigames/
│   │   ├── measure.tscn      ← đo
│   │   ├── cut.tscn          ← cắt
│   │   └── sew.tscn          ← may
│   ├── fitting_room.tscn     ← thử đồ trước gương
│   ├── upgrades.tscn         ← nâng cấp tiệm
│   └── visit_shop.tscn       ← "Ghé tiệm thật" + mã giảm giá
├── scripts/
│   ├── autoload/
│   │   ├── game_state.gd     ← xu, sao, tiến trình, lưu/đọc file
│   │   └── audio.gd          ← nhạc nền, tiếng động
│   └── ... (script đi kèm từng scene)
├── data/
│   ├── customers.json        ← khách: tên, ảnh, câu thoại, yêu cầu
│   ├── garments.json         ← loại đồ, vải, màu, giá
│   └── upgrades.json         ← nâng cấp và giá
├── assets/
│   ├── characters/           ← ảnh mèo PNG nền trong suốt
│   ├── garments/             ← ảnh đồ để mặc lên mèo
│   ├── ui/                   ← nút, khung, icon
│   ├── backgrounds/          ← nền tiệm hồng pastel
│   ├── fonts/                ← Itim-Regular.ttf (đã có trong thư mục clip-04)
│   └── audio/
└── export/                   ← file APK/AAB xuất ra (không đưa lên git)
```

Ghi chú: font **Itim** và **Patrick Hand** đã có sẵn trong `10-kich-ban-meo/clip-04-mot-ngay-ong-chu/ma-nguon/fonts/`. Itim hiển thị tiếng Việt có dấu tốt, dùng làm font chính của game.

---

## 5. File CLAUDE.md (tạo đầu tiên, dán nguyên văn)

Claude Code tự đọc file này mỗi lần làm việc, nhờ đó nó luôn nhớ luật của dự án.

```markdown
# Tiệm May Mèo Ngọc Linh – luật dự án

- Engine: Godot 4.7, ngôn ngữ GDScript (có khai báo kiểu). Không dùng C#.
- Game 2D, màn hình DỌC 1080x1920, stretch mode "canvas_items", aspect "expand". Chỉ xuất Android.
- Điều khiển bằng chạm (một ngón). Nút bấm tối thiểu 120x120 px.
- Toàn bộ chữ trong game là tiếng Việt có dấu, font assets/fonts/Itim-Regular.ttf, đặt trong Theme chung.
- Dữ liệu (khách, đồ, nâng cấp) để trong data/*.json, không viết cứng trong code.
- Trạng thái game nằm ở autoload GameState; lưu bằng FileAccess vào user://save.json.
- Khi chưa có ảnh thật: dùng ColorRect/hình tròn màu + Label tên làm ảnh tạm, đặt tên file ảnh dự kiến trong code để sau này chỉ cần thả PNG vào.
- Người làm dự án không phải lập trình viên chuyên: giải thích ngắn gọn bằng tiếng Việt sau mỗi thay đổi, ghi rõ cần bấm gì trong Godot để xem kết quả.
- Mỗi lần chỉ làm phần được yêu cầu. Không thêm quảng cáo, mua trong app, đăng nhập hay kết nối mạng.
- Nếu tạo scene .tscn bằng tay, phải đúng định dạng Godot 4 (format=3). Ưu tiên dựng UI bằng code trong _ready() nếu scene phức tạp.
- Sau mỗi mốc, nhắc người dùng commit git.
```

---

## 6. Các mốc làm game (làm lần lượt, xong mốc nào chạy thử mốc đó)

Ước lượng nếu làm buổi tối/cuối tuần: khoảng **6–10 tuần** đến lúc nộp Google Play, cộng thêm **ít nhất 14 ngày** chạy thử kín (mục 7).

Cách dùng prompt: mở Claude Code trong VS Code, dán prompt, đọc nó định làm gì rồi đồng ý. Chạy thử trong Godot (F5). Lỗi thì dán lỗi lại cho Claude. Ổn thì commit git (gõ cho Claude: *"commit giúp tôi với nội dung: xong mốc X"*).

### Mốc 0. Chạy được "Xin chào" trên điện thoại (1 buổi)
Làm tay: mở Godot → *New Project* → chọn thư mục `tiem-may-meo`, renderer **Mobile** → tạo. Đóng Godot. Mở thư mục bằng VS Code, tạo `CLAUDE.md` ở mục 5. Copy font Itim vào `assets/fonts/`.

**Prompt:**
```
Đọc CLAUDE.md. Đây là dự án Godot 4.7 mới tạo. Hãy:
1. Cấu hình project.godot: màn hình dọc 1080x1920, stretch canvas_items/expand, orientation portrait, tên app "Tiệm May Mèo".
2. Tạo cấu trúc thư mục như trong KE-HOACH.md mục 4.
3. Tạo Theme chung dùng font assets/fonts/Itim-Regular.ttf cỡ 48.
4. Tạo scenes/main_menu.tscn làm scene chính: nền hồng pastel, chữ "Tiệm May Mèo Ngọc Linh", nút "Bắt đầu" to ở giữa (bấm vào thì in ra "Bắt đầu!").
5. Tạo .gitignore chuẩn cho Godot (bỏ qua .godot/ và export/) rồi git init.
Sau đó chỉ tôi từng bước bấm gì trong Godot để chạy trên máy và chạy trên điện thoại Android qua cáp USB (One-click deploy).
```
Xong mốc khi: thấy màn hình menu trên điện thoại thật.

### Mốc 1. Khung game và lưu tiến trình (1–2 buổi)
```
Đọc CLAUDE.md. Làm khung game:
- Autoload GameState (scripts/autoload/game_state.gd): xu (coins), sao (stars), ngày (day), danh sách nâng cấp đã mua, danh sách khách đã phục vụ, cờ đã nhận mã giảm giá. Có hàm save() và load() vào user://save.json, tự lưu khi thoát app hoặc app bị đưa xuống nền (NOTIFICATION_APPLICATION_PAUSED).
- Autoload SceneRouter: chuyển scene có hiệu ứng mờ dần.
- Thanh trên cùng (HUD) dùng chung: số xu, số sao, nút cài đặt (bật/tắt nhạc, tiếng).
- Menu chính: nút "Vào tiệm", "Ghé tiệm thật", "Cài đặt".
- scenes/shop.tscn tạm: nền tiệm + HUD + chữ "Tiệm đang mở cửa".
Giải thích ngắn cách kiểm tra là lưu hoạt động (thoát vào lại vẫn giữ xu).
```

### Mốc 2. Vòng chơi chính: khách vào, chọn đồ, giao đồ (2–3 buổi)
```
Đọc CLAUDE.md. Làm vòng chơi chính, chưa có mini-game:
- data/customers.json: 5 khách Bin, Mi, Bố Tôm, Bông, Bà Ngoại. Mỗi khách có: id, tên, mô tả ngắn, ảnh dự kiến (assets/characters/<id>.png), 3 câu thoại yêu cầu khác nhau. Mỗi yêu cầu gồm loại đồ, vải, màu mong muốn.
- data/garments.json: 6 loại đồ (vest, quần tây sửa lai, đầm tiệc, áo dài, đồng phục, đồng phục học sinh), 4 loại vải (cotton, lụa, kaki, len), 6 màu; giá xu cơ bản mỗi loại.
- Trong shop.tscn: khách bước vào từ cửa (tween trượt vào), bong bóng thoại hiện yêu cầu bằng tiếng Việt. Ông chủ đứng sau quầy.
- Bấm "Nhận đơn" → order_select.tscn: 3 hàng lựa chọn (loại đồ / vải / màu) dạng thẻ to dễ bấm, nút "Bắt đầu may".
- Tạm thời bỏ qua mini-game: chấm điểm theo số lựa chọn đúng (3 đúng = 3 sao), quay lại tiệm, khách nói cảm ơn, cộng xu, khách tiếp theo vào.
- Khi chưa có ảnh: khách là hình tròn màu khác nhau có tên.
```

### Mốc 3. Ba mini-game Đo, Cắt, May (3–5 buổi, làm từng cái)
Làm **mỗi mini-game một prompt riêng**, chơi thử thấy vui rồi mới làm cái tiếp.

**3a. Đo:**
```
Đọc CLAUDE.md. Tạo mini-game scenes/minigames/measure.tscn "Đo người":
- Hiện con mèo khách đứng giữa, 3 lượt đo: vai, eo, chiều dài. Mỗi lượt một thước dây vàng chạy qua lại, có vùng xanh là số đo đúng. Người chơi chạm màn hình để dừng thước.
- Trúng vùng xanh: "Chuẩn!" + tiếng ting; lệch ít: "Tạm được"; lệch nhiều: "Ối!".
- Độ khó (tốc độ thước, độ rộng vùng xanh) đọc từ tham số để sau này nâng cấp được.
- Kết thúc trả về điểm 0–100 qua signal finished(score). Thêm nút "Chơi thử riêng" để tôi chạy scene này bằng F6.
```
**3b. Cắt:**
```
Đọc CLAUDE.md. Tạo scenes/minigames/cut.tscn "Cắt vải": trên tấm vải có đường phấn nét đứt (hình dáng thân áo đơn giản vẽ bằng Line2D/Curve2D). Người chơi giữ ngón tay và kéo theo đường. Đo độ lệch trung bình giữa ngón tay và đường để tính điểm 0–100, có thanh thời gian 10 giây. Hiện vệt cắt theo ngón tay. Trả về signal finished(score).
```
**3c. May:**
```
Đọc CLAUDE.md. Tạo scenes/minigames/sew.tscn "May": tấm vải trượt từ trên xuống, đường may uốn lượn. Người chơi giữ ngón tay và di trái/phải để kim may luôn nằm trên đường. Kim lệch thì mũi chỉ đỏ, đúng thì mũi chỉ xanh. Có tiếng máy may khi đang giữ tay. 12 giây. Điểm = tỉ lệ mũi đúng. Signal finished(score).
```
**3d. Ghép vào vòng chơi:**
```
Đọc CLAUDE.md. Ghép 3 mini-game vào vòng chơi: sau order_select → đo → cắt → may. Điểm cuối = 40% chọn đúng đồ + 20% mỗi mini-game. ≥85 = 3 sao, ≥60 = 2 sao, còn lại 1 sao. Có màn hình tổng kết ngắn giữa các mini-game (hiện điểm, nút Tiếp). Nút "Bỏ qua" mini-game cho người chơi lớn tuổi (được tối đa 2 sao).
```

### Mốc 4. Phòng thử đồ (2–3 buổi)
```
Đọc CLAUDE.md. Tạo scenes/fitting_room.tscn: khách đứng trước gương oval viền vàng, bộ đồ vừa may "mặc" lên người (ảnh đồ đặt chồng lên ảnh mèo, tô màu bằng modulate theo màu đã chọn). Khách xoay người (tween lật ngang), hiện sao rơi xuống theo số sao đạt được, câu khen theo số sao. Nếu 3 sao thì có hiệu ứng pháo giấy. Có nút "Chụp ảnh" lưu ảnh màn hình vào thư viện điện thoại (hoặc chia sẻ qua hộp chia sẻ Android) kèm khung chữ "Nhà may Ngọc Linh".
Thêm chế độ "Thử đồ tự do" từ menu chính: chọn mèo, chọn bộ đồ đã mở khóa, đổi màu, chụp ảnh.
```

### Mốc 5. Nâng cấp tiệm và tiến trình (2 buổi)
```
Đọc CLAUDE.md. Làm hệ thống tiến trình:
- data/upgrades.json: 5 nâng cấp (Máy may mới: may chậm hơn dễ hơn; Thước dây xịn: vùng xanh rộng hơn; Kệ vải lụa: mở khóa vải lụa; Gương vàng: +10% xu; Biển hiệu mới: khách đến nhanh hơn). Mỗi cái 3 cấp, giá tăng dần.
- scenes/upgrades.tscn: danh sách thẻ, nút mua, xám lại khi không đủ xu.
- Mỗi "ngày" có 5 khách; hết ngày hiện tổng kết (xu kiếm được, sao) rồi sang ngày mới. Khách mới mở dần theo ngày (Mi ngày 2, Bố Tôm ngày 3, Bông ngày 4, Bà Ngoại ngày 5).
- Cân bằng để chơi khoảng 7 ngày thì mua hết nâng cấp cấp 1.
```

### Mốc 6. Thay ảnh thật và âm thanh (3–5 buổi, phần lớn là làm ảnh)
Làm tay: dùng **Draw Things** như khi làm clip, nhưng thêm vào prompt: `full body, standing, front view, plain white background, game character, 2D sticker style` (hoặc giữ 3D Pixar cho giống clip). Xóa nền bằng *Xem trước (Preview) trên Mac → Công cụ → Xóa nền* hoặc remove.bg. Lưu PNG, cao khoảng 1200 px, đúng tên file Claude đã đặt (ví dụ `assets/characters/bin.png`). Ảnh đồ (vest, áo dài…) nên làm **màu trắng/xám nhạt** để game tô màu được.

```
Đọc CLAUDE.md. Tôi đã thả ảnh PNG vào assets/characters, assets/garments, assets/backgrounds. Hãy:
1. Liệt kê ảnh nào code cần mà còn thiếu.
2. Thay hết ảnh tạm bằng ảnh thật, chỉnh vị trí/tỉ lệ cho đẹp trên màn hình 1080x1920.
3. Thêm hiệu ứng "nhún nhảy" nhẹ (tween scale) khi mèo nói, chớp mắt không cần.
4. Autoload Audio: nhạc nền vui nhẹ lặp lại, tiếng bấm nút, ting, máy may, xu rơi, pháo giấy. Tôi để file trong assets/audio, tên file là ... (liệt kê). Nhạc và tiếng tắt/bật được trong Cài đặt.
```
Âm thanh: lấy nhạc/tiếng miễn phí có giấy phép dùng thương mại (ví dụ Pixabay Music/Sound Effects, Kenney.nl). Ghi lại nguồn vào một file `CREDITS.md`.

### Mốc 7. Quảng bá tiệm thật (1–2 buổi)
```
Đọc CLAUDE.md. Làm scenes/visit_shop.tscn "Ghé tiệm thật":
- Ảnh tiệm thật (assets/ui/tiem_that.jpg), tên "Nhà may Ngọc Linh", địa chỉ, giờ mở cửa, các dịch vụ (vest, áo dài, đầm, đồng phục, sửa đồ).
- Các nút mở ứng dụng ngoài bằng OS.shell_open: Chỉ đường (link Google Maps), Zalo (https://zalo.me/<SĐT>), Facebook (link fanpage), Gọi điện (tel:<SĐT>).
- Tất cả thông tin trên để trong data/shop_info.json để tôi tự sửa.
- Phần "Quà của tiệm": khi GameState đạt mốc (5 khách 3 sao), mở khóa mã giảm giá đọc từ shop_info.json, hiện thẻ quà có mã to, ngày hết hạn và dòng "Đưa mã này cho tiệm khi đặt may". Có nút chụp/chia sẻ thẻ quà.
- Hiện popup chúc mừng ngay lúc vừa mở khóa trong vòng chơi.
```
Anh tự điền `shop_info.json`: địa chỉ, SĐT, link Maps, link Facebook, mã giảm giá và hạn dùng.

### Mốc 8. Hoàn thiện cho Android (2 buổi)
```
Đọc CLAUDE.md. Chuẩn bị phát hành Android:
- Icon app (tôi để ảnh 1024x1024 ở assets/ui/icon.png) gồm cả adaptive icon foreground/background.
- Màn hình khởi động (splash) nền hồng + logo.
- Nút Back của Android: ở màn con thì quay lại, ở menu chính thì hỏi "Thoát game?".
- Chạy mượt trên máy yếu: kiểm tra không có xử lý nặng trong _process, ảnh nén hợp lý.
- Tạo màn hình "Giới thiệu" có phiên bản, CREDITS và link chính sách quyền riêng tư.
- Hướng dẫn tôi từng bước tạo export preset Android: Use Gradle Build, cài Android Build Template, package name com.ngoclinh.tiemmaymeo, version code/name, Target SDK 36, chỉ bật architecture arm64-v8a và armeabi-v7a, xuất file AAB.
- Hướng dẫn tạo keystore upload bằng keytool và điền vào Godot (Release keystore).
```

**Về khóa ký (keystore), rất quan trọng:**
```
keytool -genkey -v -keystore ~/ngoclinh-upload.keystore -alias upload -keyalg RSA -keysize 2048 -validity 10000
```
- Nhập mật khẩu, ghi lại ở nơi an toàn (sổ tay, trình quản lý mật khẩu).
- **Sao lưu file `.keystore`** ra USB và Google Drive. Không đưa lên git.
- Google Play dùng *Play App Signing*: Google giữ khóa phát hành, anh chỉ giữ "khóa tải lên". Mất khóa tải lên thì vẫn xin cấp lại được, nhưng mất thời gian.

---

## 7. Đưa lên Google Play (kiểm tra lại quy định ngày 07/12/2026)

### 7.1 Tạo tài khoản nhà phát triển
- Vào play.google.com/console, phí đăng ký **25 USD trả một lần**.
- Chọn **tài khoản Cá nhân** (đơn giản) hoặc **Tổ chức** (cần mã D-U-N-S của hộ kinh doanh/công ty, xin miễn phí nhưng mất vài tuần).
  - Tài khoản **Tổ chức không phải** chạy thử kín 12 người × 14 ngày. Nếu tiệm có giấy phép kinh doanh và anh không vội, đây là lựa chọn đáng cân nhắc.
- Google sẽ xác minh danh tính (CCCD/hộ chiếu, số điện thoại, địa chỉ). Có thể mất vài ngày, nên **đăng ký ngay từ bây giờ** song song với việc làm game.

### 7.2 Yêu cầu kỹ thuật
- Nộp file **AAB** (không phải APK).
- **Target SDK 36 (Android 16)** trở lên: bắt buộc với app mới từ 31/08/2026. Trong Godot đặt ở export preset (mục Gradle Build → Target SDK).
- Godot 4.7 đã hỗ trợ trang bộ nhớ 16KB mà Google yêu cầu cho máy mới.

### 7.3 Bắt buộc chạy thử kín (với tài khoản Cá nhân mới)
- Áp dụng cho tài khoản cá nhân tạo sau 13/11/2023.
- Cần **ít nhất 12 người thử** tham gia **closed test** và giữ tham gia **liên tục 14 ngày**. Ai rút ra rồi vào lại thì tính lại từ đầu.
- Hết 14 ngày, vào *Dashboard → Apply for production*, trả lời 3 nhóm câu hỏi (về đợt thử, về game, về mức sẵn sàng). Google thường duyệt trong khoảng 7 ngày.
- Google xem cả việc người thử **có chơi thật** hay không. Rủ người thử mở game vài lần, gửi góp ý, và anh nên ra 1–2 bản cập nhật trong 14 ngày đó.
- **Mẹo cho tiệm:** mời người nhà, thợ trong tiệm và **khách quen** làm người thử, tặng họ mã giảm giá riêng để cảm ơn. Vừa đủ 12 người vừa có góp ý thật. Nên mời 15–20 người để dư.
- Cách mời: tạo Google Group (hoặc danh sách email Gmail) trong *Testing → Closed testing*, gửi họ đường link tham gia. Người thử phải dùng tài khoản Gmail trên điện thoại Android.

### 7.4 Giấy tờ trong Play Console (mục "App content")
- **Chính sách quyền riêng tư**: cần một trang web. Làm miễn phí bằng Google Sites: ghi rõ game không thu thập dữ liệu cá nhân, chỉ lưu tiến trình trên máy, có link mở Maps/Zalo/Facebook.
- **Data safety**: khai "không thu thập, không chia sẻ dữ liệu" (đúng với MVP không mạng, không quảng cáo).
- **Đối tượng người chơi**: chọn **13 tuổi trở lên** (hoặc 18+). Nếu chọn có trẻ em dưới 13, game phải theo chương trình Families với nhiều quy định hơn. Hình ảnh dễ thương vẫn có thể bị Google hỏi lại, cứ trả lời trung thực là game hướng tới mọi người lớn, không nhắm trẻ em.
- **Phân loại nội dung (IARC)**: điền bảng câu hỏi, game này sẽ ra mức "mọi lứa tuổi".
- **Quảng cáo**: chọn "Không có quảng cáo".
- **Trang cửa hàng**: tên, mô tả ngắn (80 ký tự), mô tả dài, icon 512x512, ảnh bìa 1024x500, ít nhất 2 ảnh chụp màn hình dọc. Có thể dùng luôn 1 clip mèo của tiệm đăng YouTube làm video giới thiệu.

### 7.5 Thứ tự thực hiện
1. Đăng ký tài khoản (ngay bây giờ).
2. Xong mốc 8 → tạo app trong Play Console → điền App content.
3. Tải AAB lên **Internal testing** để chính anh thử trước (không cần chờ duyệt lâu).
4. Tải lên **Closed testing**, mời 15–20 người, chạy **≥14 ngày**, ra 1–2 bản cập nhật.
5. *Apply for production* → chờ duyệt (~7 ngày) → phát hành.
6. Đăng clip mèo mới thông báo "Game Tiệm May Mèo đã có trên Google Play".

---

## 8. Mẹo làm việc với Claude Code

- **Mỗi lần một việc nhỏ.** Prompt càng cụ thể càng tốt. Sai thì nói "chưa đúng, tôi muốn…" thay vì làm lại từ đầu.
- **Commit git sau mỗi lần chạy ổn.** Claude sửa hỏng thì gõ: *"quay về commit trước"*.
- **Báo lỗi đúng cách:** copy nguyên văn lỗi đỏ trong Godot (tab Debugger → Errors) + nói anh vừa bấm gì.
- **Chụp màn hình** game khi thấy bố cục xấu, kéo ảnh vào khung chat Claude Code và nói muốn sửa chỗ nào.
- Khi Claude tạo scene mới, anh vào Godot bấm **Project → Reload Current Project** nếu Godot chưa thấy file mới.
- Đừng mở cùng một file `.tscn` trong Godot và để Claude sửa cùng lúc: đóng tab scene đó trong Godot trước khi nhờ Claude sửa.
- Câu hỏi hay dùng: *"Giải thích cho tôi file này làm gì, ngắn gọn"*, *"Có cách nào đơn giản hơn không?"*, *"Kiểm tra toàn dự án xem có lỗi gì tiềm ẩn"*.

## 9. Sau bản đầu (tùy chọn, khi game đã lên Play)
- Thêm khách Mẹ Na, Sếp, Mướp với đơn đồng phục quán cà phê.
- Sự kiện theo mùa khớp lịch clip: tháng 12 đầm tiệc tất niên, tháng 1 áo dài Tết, tháng 8 đồng phục khai giảng. Mỗi mùa đổi mã giảm giá.
- Bản iOS sau này: Godot xuất được iOS, cần tài khoản Apple Developer 99 USD/năm.

---

## 10. Rà soát ngày 08/12/2026 và tính năng đề xuất

Rà soát code bản "Bản đầu chạy được". Game khởi động không lỗi, đủ vòng chơi. Dưới đây là những chỗ yếu tìm thấy và các tính năng đề xuất thêm, xếp theo mức cần thiết. Vẫn giữ luật: không quảng cáo, không mua trong app, không mạng.

### 10.1 Chỗ yếu tìm thấy khi rà soát

| # | Vấn đề | Vì sao quan trọng |
|---|---|---|
| 1 | **Bước chọn đồ quá dễ.** Câu thoại nói thẳng cả loại đồ, vải, màu ("vest vải len màu xanh navy"), người chơi chỉ cần đọc rồi bấm. Phần này chiếm 40% điểm. | Gần như luôn đúng, nên không có gì để suy nghĩ. |
| 2 | **Chọn sai không được báo sai ở đâu.** Phòng thử đồ chỉ hiện số sao và câu khen, không nói "khách muốn màu đỏ, ông chủ may màu vàng", cũng không hiện điểm từng mini-game. | Người chơi không biết phải sửa gì để được 3 sao. |
| 3 | **Ít nội dung.** 5 khách × 3 yêu cầu = 15 đơn. Đến ngày 2–3 đã gặp lại đơn cũ. Sau ngày 5 không còn gì mới. | Người chơi chán sớm. |
| 4 | **Xu hết chỗ tiêu.** Mua hết 15 cấp nâng cấp tốn 7.700 xu, khoảng 25–30 ngày chơi. Sau đó xu không dùng vào việc gì. | Mất động lực chơi tiếp. |
| 5 | **Không có hướng dẫn chơi lần đầu.** Người mới, nhất là người lớn tuổi, vào thẳng tiệm, không biết vòng chơi gồm những bước gì. | Dễ bỏ game ngay lượt đầu. |
| 6 | **Ảnh chụp trên Android chưa chắc xem được.** Code lưu thẳng vào thư mục Ảnh. Android đời mới có thể chặn, khi đó ảnh bị lưu vào bộ nhớ riêng của game và người chơi không mở được. Chưa có nút **chia sẻ** (gửi Zalo/Facebook), trong khi đây là phần quảng bá tiệm. | Mất tác dụng quảng bá. |
| 7 | **Chưa có link chính sách quyền riêng tư** (`privacy_url` trong data/shop_info.json đang trống). Google Play bắt buộc mọi app phải có. | Không nộp lên Play được. Có thể đặt trang này trên web tiệm (dự án `nhamay-ngoclinh`). |
| 8 | Mã giảm giá mở ở **5** khách 3 sao, còn concept ghi **10**. | Cần chốt một số. |
| 9 | Màn May: dòng hướng dẫn dưới cùng sát mép khi màn hình hẹp. | Lỗi nhỏ về giao diện. |

### 10.2 Đề xuất, chia làm 2 đợt

**Đợt A: làm trước khi lên Google Play** (sửa chỗ yếu, mỗi việc khoảng 1 buổi):

**A1. Hướng dẫn lượt đầu** (sửa #5)
```
Đọc CLAUDE.md. Thêm hướng dẫn cho lượt chơi đầu tiên (chỉ hiện khi GameState.total_served == 0, có cờ tutorial_done lưu trong save):
- Ông chủ nói từng câu ngắn trong bong bóng thoại ở mỗi bước: đọc yêu cầu khách → bấm Nhận đơn → chọn đồ/vải/màu → 3 mini-game (mỗi cái 1 câu cách chơi) → phòng thử đồ.
- Có mũi tên/vòng sáng nhấp nháy chỉ vào nút cần bấm. Chạm bất kỳ đâu để qua câu tiếp.
- Trong Cài đặt thêm nút "Xem lại hướng dẫn".
```

**A2. Kết quả rõ ràng ở phòng thử đồ** (sửa #2)
```
Đọc CLAUDE.md. Ở fitting_room, sau khi sao rơi xong, hiện bảng nhỏ "Phiếu may":
- 3 dòng Loại đồ / Vải / Màu: dấu ✓ xanh nếu đúng, nếu sai thì ghi "Khách muốn: X".
- 3 dòng Đo / Cắt / May kèm điểm (hoặc "bỏ qua").
- Bảng gọn, chữ ≥ 40px, không che mặt mèo.
```

**A3. Yêu cầu khách có độ khó tăng dần + thêm đơn** (sửa #1, #3, chủ yếu sửa file JSON)
```
Đọc CLAUDE.md. Trong data/customers.json, mỗi yêu cầu thêm trường "level" 1–3:
- level 1: nói rõ cả 3 thứ (như bây giờ).
- level 2: chỉ nói 2 thứ, thứ còn lại là gợi ý ("đi đám cưới" → vest/áo dài, "mặc cho mát" → cotton).
- level 3: gợi ý cả 3 ("Bà mừng thọ 80, muốn thật trang trọng, màu may mắn").
Mỗi yêu cầu có thể chấp nhận nhiều đáp án đúng (garment/fabric/color là mảng). Ngày 1–2 chỉ ra level 1, ngày 3–5 thêm level 2, từ ngày 6 có level 3.
Viết thêm cho mỗi khách đủ 6 yêu cầu (tổng 30), đúng giọng từng khách, gắn với dịch vụ thật của tiệm.
Cập nhật choice_score() để chấm theo mảng đáp án.
```

**A4. Chia sẻ ảnh thật sự** (sửa #6, cần thử trên điện thoại thật)
```
Đọc CLAUDE.md. Kiểm tra chức năng Chụp ảnh trên Android 13–15: ảnh có hiện trong Thư viện ảnh không. Nếu không, tìm cách đơn giản nhất (plugin Godot Android chính thức hoặc cộng đồng cho Godot 4.7, không cần mạng) để:
1. Lưu ảnh vào Thư viện qua MediaStore.
2. Mở hộp chia sẻ của Android (gửi Zalo, Facebook, Messenger).
Thêm nút "Chia sẻ" cạnh "Chụp ảnh" ở phòng thử đồ, thử đồ tự do và thẻ quà. Giải thích cho tôi cách cài plugin bằng từng bước bấm.
```

**A5. Trang chính sách quyền riêng tư** (sửa #7)
```
Viết trang chính sách quyền riêng tư ngắn bằng tiếng Việt cho game Tiệm May Mèo: game không thu thập dữ liệu, không mạng, không quảng cáo; chỉ lưu tiến trình và ảnh trên máy. Tạo trang này trong dự án web nhamay-ngoclinh (đường dẫn /tiem-may-meo/privacy), rồi điền link vào privacy_url trong data/shop_info.json của game.
```

**Đợt B: làm sau khi lên Play** (để giữ chân người chơi, chọn làm dần):

| Tính năng | Ý tưởng | Công sức |
|---|---|---|
| **B1. Nhiệm vụ trong ngày** | Mỗi ngày 2 nhiệm vụ nhỏ ("May 2 áo dài", "Được 3 sao ở Cắt vải"), xong thì thưởng xu. Dữ liệu đặt trong data/quests.json. | 1–2 buổi |
| **B2. Trang trí tiệm** | Chỗ tiêu xu sau khi đã mua hết nâng cấp (sửa #4): giấy dán tường, chậu cây, đèn lồng Tết, mèo con nằm trên quầy. Đồ đã mua hiện ngay ở màn tiệm. | 2–3 buổi |
| **B3. Sổ khách quen** | Mỗi khách có trang riêng: số lần ghé, bộ đẹp nhất đã may, "độ thân thiết" tăng theo số sao. Thân đủ thì mở thêm câu thoại hoặc yêu cầu đặc biệt. | 2 buổi |
| **B4. Khách mới** | Mẹ Na, Sếp, Mướp (đã có trong mục 9), mở dần từ ngày 6 trở đi. | 1 buổi + vẽ ảnh |
| **B5. Sự kiện theo mùa** | Tết: đơn áo dài, đèn lồng trong tiệm. Khai giảng: đồng phục học sinh. Tự bật theo ngày trên điện thoại, không cần mạng. Lưu ý: Tết 2027 là ngày 06/02/2027, có thể không kịp nếu game chưa qua 14 ngày chạy thử kín. | 1–2 buổi mỗi mùa |

**Không đề xuất** (trái luật dự án hoặc tốn công mà ít lợi): bảng xếp hạng online, đăng nhập, thông báo đẩy (cần plugin và xin quyền), quảng cáo thưởng.

### 10.3 Thứ tự khuyên làm

1. Chơi thử trọn vòng trên điện thoại thật (bản APK thử đã có ở `export/`).
2. A1 → A2 → A3 (game dễ hiểu hơn, đỡ nhàm).
3. Mốc 6 (ảnh, tiếng thật). A3 có thêm đơn mới thì vẽ ảnh luôn một lần.
4. A4, A5, phần còn lại của mốc 8, rồi lên Google Play.
5. Đợt B sau khi game đã lên Play, tuỳ phản hồi của người chơi.

---

## 11. Kế hoạch nâng cấp ngày 12/12/2026: cốt truyện, giữ chân người chơi, hình ảnh

Bản đầy đủ là tài liệu "Tiệm May Mèo: kế hoạch nâng cấp" (Claude Doc). Tóm tắt:

- **Cốt truyện "Chuyện ở phố Lụa":** người chơi là thợ phụ mới. Tiệm vắng vì tiệm đồ may sẵn Mèo Nhanh mới mở đầu phố; đêm 30 Tết có Đêm hội Áo dài, tiệm được cả phố bình chọn thì được treo Biển Vàng. Mỗi chương xong ghép lại một trang Sổ mẫu cũ. Chương 1 Bin, 2 Mi, 3 Bố Tôm (đồ may sẵn bung chỉ), 4 Bông, 5 Bà Ngoại mừng thọ (gặp Mướp, cậu trông tiệm Mèo Nhanh), 6 Đêm hội Áo dài (kết).
- **Giữ chân người chơi (không mạng, không quảng cáo):** mục tiêu chương; Việc hôm nay + chuỗi ngày liên tiếp; Sổ khách quen (tim thân thiết mở đơn và chuyện riêng); trang trí tiệm để tiêu xu; sự kiện theo mùa (Tết trước 06/02/2027).
- **Hình ảnh:** 2D phẳng kiểu sticker, viền nâu đậm, pastel hồng kem. Mỗi mèo 2 biểu cảm (`assets/characters/<id>_happy.png`, `<id>_sad.png`). Nền, icon: vẽ vector hoặc Kenney.nl (CC0). Nhạc: Kenney (CC0) hoặc Pixabay Music. Ghi nguồn vào CREDITS.md.

| Mốc | Nội dung |
|---|---|
| M1 (đã làm) | Khung kể chuyện, mở đầu, chương 1–4, thanh mục tiêu chương, Sổ truyện, mèo có biểu cảm |
| M2 (đã làm) | Việc hôm nay + chuỗi ngày liên tiếp |
| M3 (đã làm) | Sổ khách quen: điểm thân thiết theo sao, 3 tim mỗi khách, 15 chuyện riêng, đơn đặc biệt ở tim 2, quà ở tim 3 |
| M4 (đã làm) | Hình mới vẽ bằng code: mỗi mèo một nét riêng, vẽ lại tiệm và quầy may, nền menu có hoa văn; nhạc nền, nhạc Tết và tiếng động tự tổng hợp |
| M5 (đã làm) | Chương 5 Áo dài mừng thọ, chương 6 Đêm hội Áo dài (kết truyện, Biển Vàng), khách mới Mướp mở ở chương 5 với 3 chuyện riêng |
| M6 (đã làm) | Sự kiện Tết 23/01–21/02/2027: đơn Tết +20 xu, lì xì 50 xu mỗi ngày, nhạc Tết, đèn lồng và câu đối; màn Trang trí tiệm với 8 món mua bằng xu |
| M7 (đã chuẩn bị) | Icon, màn chờ, ảnh cho trang Play (store/), preset Android có icon; hướng dẫn ký và nộp ở HUONG-DAN-LEN-PLAY.md. Còn chờ: khóa ký, Gradle/AAB, A4 chia sẻ ảnh (cần thử máy thật) |

---

**Nguồn kiểm tra quy định:**
- Yêu cầu chạy thử cho tài khoản cá nhân mới: https://support.google.com/googleplay/android-developer/answer/14151465
- Yêu cầu target API: https://developer.android.com/google/play/requirements/target-sdk
- Xuất Godot sang Android: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
- Bản Godot mới nhất: https://godotengine.org/blog/release

# Tiệm May Mèo Ngọc Linh – luật dự án

- Engine: Godot 4.7, ngôn ngữ GDScript (có khai báo kiểu). Không dùng C#.
- Game 2D, màn hình DỌC 1080x1920, stretch mode "canvas_items", aspect "expand". Xuất Android (bản chính) và Web (bản chơi thử trên itch.io, preset "Web" một luồng; khác Android chỉ ở `OS.has_feature("web")`, ví dụ chụp ảnh thì tải file về).
- Điều khiển bằng chạm (một ngón). Nút bấm tối thiểu 120x120 px.
- Toàn bộ chữ trong game là tiếng Việt có dấu, font assets/fonts/Itim-Regular.ttf, đặt trong Theme chung.
- Dữ liệu (khách, đồ, nâng cấp) để trong data/*.json, không viết cứng trong code.
- Trạng thái game nằm ở autoload GameState; lưu bằng FileAccess vào user://save.json (Kệ chỉ lưu riêng ở user://ke_chi.json).
- Khi chưa có ảnh thật: dùng ColorRect/hình tròn màu + Label tên làm ảnh tạm, đặt tên file ảnh dự kiến trong code để sau này chỉ cần thả PNG vào.
- Người làm dự án không phải lập trình viên chuyên: giải thích ngắn gọn bằng tiếng Việt sau mỗi thay đổi, ghi rõ cần bấm gì trong Godot để xem kết quả.
- Mỗi lần chỉ làm phần được yêu cầu. Không thêm đăng nhập. Quảng cáo và mua trong app chỉ theo kế hoạch 12/12/2026 (Khoa chọn): quảng cáo có thưởng do người chơi tự chọn, quảng cáo xen giữa chỉ ở Kệ chỉ, một gói `no_ads`; không bán gói xu.
- Quảng cáo chỉ gọi qua `Ads.rewarded(chỗ)` và `Ads.after_level(màn)`. Không chen quảng cáo khi đang chơi, không đặt quảng cáo ở trang Ghé tiệm thật hay mã giảm giá.
- Renderer gl_compatibility (chạy được web và Android đời thấp).
- Kệ chỉ: đổi `ke_chi/core/level_gen.gd` (seed, GEN_BUDGET, params) sẽ đổi toàn bộ màn. Chỉ thêm, đừng đổi.
- Trước khi mở PR: chạy `--import`, `-s res://tests/run_tests.gd` và `res://tests/smoke.tscn` (luôn kèm `< /dev/null`), không được có lỗi.
- Nếu tạo scene .tscn bằng tay, phải đúng định dạng Godot 4 (format=3). Ưu tiên dựng UI bằng code trong _ready() nếu scene phức tạp.
- Sau mỗi mốc, nhắc người dùng commit git.

## Cách code đang được tổ chức

- Mỗi màn hình là một `scenes/*.tscn` rất mỏng (chỉ một node gốc `Control` gắn script); giao diện dựng bằng code trong `scripts/*.gd`.
- Autoload (thứ tự quan trọng): `Data` (đọc data/*.json) → `GameState` (tiến trình, lưu file) → `Story` (cốt truyện theo chương) → `Daily` (việc hôm nay) → `Friends` (khách quen) → `Audio` (tiếng động) → `Events` (sự kiện theo ngày, hiện có Tết) → `SceneRouter` (chuyển màn, nút Back) → các autoload của Kệ chỉ và quảng cáo: `SaveGame`, `Portal`, `Lang`, `Sfx`, `Music` (ở `ke_chi/autoload/`), `Ads`, `Store` (ở `scripts/autoload/`).
- Góc trò chơi (`scenes/game_corner.tscn`, danh sách trò ở `GAMES` trong `scripts/game_corner.gd`): chọn Tiệm may hay mini-game. Mỗi mini-game một thư mục riêng; mọi trò dùng chung xu (`GameState.coins`, mini-game gọi `GameState.change_coins`), việc hôm nay và sự kiện.
- Trò nhỏ Ủi đồ, Xâu kim, Nhớ số đo, Thử thách May và Cắt (dùng lại cut.gd và sew.gd qua `GameState.challenge_params`), Ghép mảnh vải (luật ở `scripts/corner/quilt.gd`, không phụ thuộc giao diện, kiểm tra trong tests/run_tests.gd; họa tiết mở ra ở `patterns` trong data/garments.json, vẽ trong `CatFigure._draw_pattern`): `scripts/corner/` (khung chung `CornerGame`: thanh xu, nút ?, hướng dẫn lần đầu bằng `Tutorial.once`, chơi tiếp một lần bằng `Ads.rewarded`), số liệu ở `data/corner.json`, kỷ lục và phần thưởng ở `GameState.corner_state`.
- Màn đầu mở dần theo `menu_unlock` trong `data/shop_info.json`. Lời chỉ dẫn một lần dùng `Tutorial.once` (lưu ở `GameState.guide_seen`), lời ở `data/tutorial.json`.
- Kệ chỉ (`ke_chi/`, gộp từ repo meo-xep-chi ngày 12/12/2026): luật ở `ke_chi/core` (không phụ thuộc giao diện), màn ở `ke_chi/menu.tscn` và `ke_chi/game.tscn`. `SaveGame` lưu màn, tủ đồ, áo dài Tết và cờ `no_ads` ở `user://ke_chi.json`; `SaveGame.coins` đọc/ghi thẳng ví của tiệm. Hộp thoại riêng là `KcDialog` (tránh trùng `Dialog` của tiệm). Chữ của Kệ chỉ ở `Lang.TEXT` (đủ vi và en, game gộp luôn dùng tiếng Việt). Vào Kệ chỉ thì `Audio.suspend_music(true)` và Kệ chỉ phát nhạc riêng qua `Music`; ra thì `Music.stop()` + `Audio.suspend_music(false)`. Thắng màn gọi `Daily.note_ke_chi_win()` (việc loại `ke_chi` trong data/daily.json).
- Quảng cáo: `Ads` chọn AdMob (Android có plugin), CrazyGames (web trên CrazyGames) hoặc giả lập. Mã AdMob ở `scripts/platform/ad_ids.gd` (đang là mã thử). `Store` bán `no_ads` qua plugin GodotGooglePlayBilling. Các bước cài plugin và tài khoản: HUONG-DAN-LEN-PLAY.md.
- Kiểm tra: `tests/run_tests.gd` (lõi Kệ chỉ) và `tests/smoke.tscn` (mở mọi màn, chơi Kệ chỉ, xu chung, chơi lại từ đầu). Smoke dùng file lưu riêng `smoke_*.json` qua `GameState.save_path` và `SaveGame.path`.
- Độ khó (đợt 1, 12/12/2026): số liệu ở data/difficulty.json. Từ `from_day` (trừ chế độ Thư thả `GameState.relaxed`): bước may dưới `fail_score` thì `minigame_runner` mời làm lại (`free_retries_per_day` lượt miễn phí, hết thì `Ads.rewarded("retry_step")`); cả đơn dưới `leave_score` thì khách bỏ về (`result.left`, 0 sao 0 xu, không phát `order_finished`, không tính `total_served` nhưng vẫn tính lượt trong ngày), phòng thử đồ mời `Ads.rewarded("redo_order")` để `GameState.redo_order()` một lần. Đơn gấp (`order.rush`, chỉ đơn thường) ít thời gian hơn, thưởng thêm khi ≥2 sao; chuỗi 3 sao (`GameState.combo`) thưởng xu. Cuối ngày `Ads.rewarded("double_day")` nhận gấp đôi xu một lần. Thước nhanh dần, vùng xanh hẹp dần, máy may nhanh dần theo ngày (`GameState.minigame_params()`). Mỗi kiểu đồ có đường phấn riêng (`cut_shapes` trong data/garments.json) và 3 chỗ đo riêng (`measure`); mỗi loại vải có `sew` (độ lệch kim cho phép, tốc độ). `UI.buzz(đúng)` rung nhẹ nếu bật Rung trong Cài đặt.
- Cốt truyện: lời thoại và mục tiêu từng chương ở data/story.json. `Story` tính tiến độ qua tín hiệu `GameState.order_finished` / `upgrade_bought`, trạng thái lưu trong `GameState.story_state`. Màn tiệm chiếu đoạn kết chương trước, đoạn mở đầu ngay trước khi khách chính của chương bước vào (`StoryScene.play(màn, Story.pop_pending("intro"), khi_xong)`). Sổ truyện (scenes/story_book.tscn) để xem lại. Có 6 chương; xong chương 6 thì tiệm treo Biển Vàng (decor `bien_vang`). Thêm chương mới vào cuối data/story.json là đủ: `Story.ensure_started()` tự xếp đoạn mở đầu cho người đã xong hết chương cũ (nhờ `intro_for` trong story_state). Khách có `unlock_chapter` chỉ ghé khi người chơi đã tới chương đó (Mướp: chương 5).
- Việc hôm nay: mẫu việc ở data/daily.json, `Daily` ra 3 việc theo ngày trên máy (cùng ngày ra cùng bộ việc), lưu trong `GameState.daily_state`; hộp thoại `DailyPanel.open(màn)`.
- Khách quen: data/friends.json. Mỗi đơn khách được điểm thân thiết bằng số sao; đủ điểm ở `hearts` thì lên tim (tối đa 3) và kể chuyện riêng (màn tiệm chiếu qua `Friends.pop_pending()`). Tim 2 mở đơn đặc biệt (`special`, thưởng thêm `bonus` xu khi được từ 2 sao), tim 3 khách tặng `gift_coins`. Trạng thái lưu trong `GameState.friends_state`. Sổ khách quen: scenes/regulars.tscn.
- Trang trí tiệm: món đồ và giá ở data/decor.json, mua ở màn Trang trí (scenes/decor.tscn, mở từ màn Nâng cấp). Đã mua/đang bày lưu trong `GameState.decor_state`; màn tiệm gửi danh sách đang bày vào `ShopArt.draw_room/draw_counter`. Thêm món mới thì vẽ thêm trong `ShopArt.draw_decor`.
- Sự kiện Tết: data/events.json (ngày bắt đầu/kết thúc, đơn Tết theo khách, thưởng, lì xì, nhạc, đồ treo miễn phí). `Events.active()` so ngày trên máy; để thử trước Tết thì tạm sửa `start` về hôm nay, hoặc trong code kiểm tra đặt `Events.today_override = "2027-02-06"`.
- `scripts/ui/`: đồ dùng chung. `UI` (nút, chữ, khung, màu, chụp ảnh), `Dialog` (hộp thoại), `Hud` (thanh xu/sao), `Tutorial` (hướng dẫn lượt đầu: `Tutorial.run(màn, "tên bước", {target: nút}, khi_xong)`, lời thoại ở data/tutorial.json), `CatFigure` (vẽ mèo bằng code theo trường `look` của từng khách trong data/customers.json: vằn, tam thể, kính, nơ, hoa, búi tóc, mũ lưỡi trai…; có biểu cảm `set_mood("happy" | "sad" | "surprised")`, tự dùng `assets/characters/<id>.png` hoặc `<id>_<mood>.png` nếu có), `StoryScene` (khung kể chuyện), `DailyPanel` (việc hôm nay), `Icon` (sao, xu, bánh răng, tim), `ShopArt` (vẽ phòng tiệm và quầy may bằng code; `draw_room(..., decor)` nhận danh sách đồ trang trí).
- Mini-game kế thừa `Minigame` (`scripts/minigames/minigame.gd`): phát `finished(score)` 0–100; chạy riêng bằng F6 thì tự hiện điểm và nút chơi lại.
- Chuyển màn luôn qua `SceneRouter.go("res://scenes/xxx.tscn")`. Màn nào cần xử lý nút Back của Android thì có hàm `go_back()`; hộp thoại đang mở thì Back bấm nút cuối cùng của hộp thoại (nút "không/để sau"). Trên máy tính, phím Esc = nút Back.
- Âm thanh: `Audio.play("click" | "ting" | "oops" | "star" | "coin" | "bell" | "confetti")`, `Audio.loop_start("sew")`. Chưa có file thì game tự tạo tiếng bíp đơn giản; thả `assets/audio/<tên>.ogg` vào là dùng file thật. Nhạc nền: `assets/audio/music.ogg`, nhạc Tết `music_tet.ogg` (bật bằng `Audio.use_music("music_tet")`). Các file .ogg hiện có do `tools/audio/make_audio.py` tự tổng hợp (chạy lại script để làm lại).
- Ảnh dự kiến: `assets/characters/<id khách>.png` (id trong data/customers.json, ông chủ là `ong_chu`), `assets/garments/<id đồ>.png` (ảnh trắng/xám, game tô màu), `assets/ui/tiem_that.jpg`.

## Tiến độ (cập nhật 12/12/2026)

- Kế hoạch nâng cấp ở KE-HOACH.md mục 11. Đã làm M1–M6: 6 chương truyện (kết ở Đêm hội Áo dài), việc hôm nay, Sổ khách quen (6 khách, có Mướp), hình mèo và tiệm vẽ lại, nhạc tự tổng hợp, sự kiện Tết 23/01–21/02/2027, trang trí tiệm.
- M7: đã có icon, màn chờ, ảnh trang Play (store/). Các bước ký, xuất AAB và nộp Play: HUONG-DAN-LEN-PLAY.md.

### Ghi chú cũ (08/12/2026)

- Đã viết code cho mốc 0–5, mốc 7 và một phần mốc 8 (nút Back, màn Giới thiệu). Ảnh và tiếng đều là bản tạm.
- Đã chạy bằng Godot 4.7.2 (08/12/2026): khởi động không lỗi, cả 12 màn mở được và hiện đúng khổ dọc. Chưa chơi thử trọn một lượt (nhận đơn → đo → cắt → may → thử đồ).
- Việc nhỏ còn treo: dòng hướng dẫn cuối màn mini-game May sát mép khi màn hình hẹp.
- Rà soát và tính năng đề xuất (đợt A trước khi lên Play, đợt B sau): xem KE-HOACH.md mục 10. **Đã xong A1 (hướng dẫn lượt đầu), A2 (phiếu may), A3 (30 đơn, gợi ý cấp 1–3 mở theo ngày ở `request_levels` trong data/customers.json), A5 (trang chính sách ở dự án web nhamay-ngoclinh, nhánh claude/tiem-may-meo-privacy, link ở `privacy_url` trong data/shop_info.json; chưa deploy)**; còn A4.
- Còn lại: mốc 6 (ảnh thật, nhạc), phần còn lại của mốc 8 (icon, splash, keystore thật, chuyển sang Gradle/AAB). Mã giảm giá `MEOMAY10`, mức giảm và hạn trong data/shop_info.json là tạm, chờ tiệm chốt.
- Đã có export_presets.cfg (preset "Android", xuất APK thử ra export/, ký bằng ~/.android/debug.keystore, đã điền `*.md` cho CREDITS.md).
- Bản web: preset "Web" xuất ra export/web/, nén thành export/tiem-may-meo-web.zip để tải lên itch.io (khung game đặt 540x960, khổ dọc). Bản web chạy được trên Chrome (08/12/2026), đã đăng công khai ngày 09/12/2026: https://khoatn1993.itch.io/tiem-may-meo (ảnh bìa vẽ từ mèo trong game, khai báo có dùng AI). Sửa game thì xuất lại, nén zip và tải lên thay bản cũ.
- Commit đầu tiên "Bản đầu chạy được" trên nhánh main.
- 12/12/2026: kế hoạch nâng cấp (cốt truyện, giữ chân người chơi, hình ảnh) ở KE-HOACH.md mục 11. Đã làm M1 (khung kể chuyện, chương 1–4, Sổ truyện, mèo có biểu cảm) và M2 (Việc hôm nay + chuỗi ngày liên tiếp), đã gộp vào main. M3 (Sổ khách quen: tim thân thiết, 15 chuyện riêng, đơn đặc biệt, quà) trên nhánh claude/so-khach-quen.

- Màn Cách chơi đọc data/help.json. Thêm luật hay trò mới thì thêm dòng ở đó, và lời nhắc một lần ở data/tutorial.json (Tutorial.once).

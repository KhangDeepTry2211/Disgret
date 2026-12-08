# DisGret

App Android giúp sinh viên **bắt đầu học** và **quay lại tập trung** sau khi bị xao nhãng.
MVP môn Tư Duy Tính Toán. Chạy hoàn toàn offline: dữ liệu lưu trên máy bằng Hive, không cần
đăng nhập, không có server.

Quy ước code nằm trong [AGENTS.md](AGENTS.md); màu sắc, mô hình dữ liệu và giao tiếp với phần Kotlin nằm trong [docs/architecture/](docs/architecture/).

## App làm gì

| Tính năng | Người dùng thấy gì |
|---|---|
| **Thói quen** (Habit tracker) | Đặt mục tiêu kèm câu bản sắc "Tôi là người…". Tạo thói quen lặp lại (hằng ngày, hằng tuần theo số ngày hoặc thứ, hằng tháng) hoặc việc một lần, chọn icon/emoji, màu, buổi trong ngày, ngày kết thúc, "Sau khi…" và phiên bản 2 phút. Chạm thẻ để đánh dấu xong, giữ lâu để làm bản 2 phút hoặc nghỉ phép. Mỗi thói quen có điểm sức mạnh 0–100%; vòng streak nhỏ ở **Hôm nay** đếm số ngày liên tiếp. |
| **Hôm nay** (màn đầu tiên) | Chỉ trả lời "bây giờ học gì, trong bao lâu": mục tiêu, thói quen tiếp theo, số phút, streak nhỏ và **một** nút **Giữ để Bắt đầu** (giao diện mới tháng 11/2026, spec 026–027: dải trời đêm có Gret, ba thẻ số liệu, thẻ xanh "Tiến độ hôm nay"). Đổi thói quen hoặc số phút cho phiên tới bằng "Đổi thói quen hoặc thời lượng". |
| **Động lực** (anti-reel) | Bấm **Bắt đầu** thì xem tối đa 3 reel động lực hợp với hồ sơ của mình (làm quiz lúc mở app lần đầu), toàn màn hình, chỉ một nút **Vào học thôi**. Vuốt xuống để xem clip tiếp; hết 3 clip thì hiện màn **Đủ liều rồi** (**Bắt đầu 5 phút** / **Để sau**). Không thích, không bình luận, không tự chuyển, không vòng lặp. Sau xao nhãng chỉ xem đúng 1 reel rồi **Vào học thôi** ([ADR-0003](docs/decisions/0003-anti-reel-bounded-dose.md), [ADR-0015](docs/decisions/0015-reels-swipe-within-bounded-dose.md)). |
| **Focus** (phiên học) | Đồng hồ đếm ngược toàn màn hình. Rời app giữa chừng thì bị tính một lần xao nhãng; ở các tab, dải "phiên đang chạy" phía trên thanh tab đưa về phiên bằng 1 chạm. Hết giờ hiện màn Tổng kết, lưu lại thì cộng phút vào thói quen. |
| **Reset break** | Đang học mà mở TikTok, YouTube, Chrome… thì DisGret hiện màn can thiệp: chờ vài giây rồi chọn **Quay lại học**, **Xem 1 reel động lực** hoặc **Nghỉ có chủ đích** (có hẹn giờ). |

Thanh dưới có 3 tab (thêm **Bạn bè** khi đã đăng nhập): **Hôm nay**, **Thói quen**, **Tiến độ**
([ADR-0002](docs/decisions/0002-three-tab-navigation-single-study-entry.md)). Tab **Tiến độ** gom
báo cáo thói quen (đoạn "Thói quen") và **thống kê phiên học** (đoạn "Phiên học") để kiểm chứng giả
thuyết trong báo cáo: phút tập trung 7 ngày, số lần Reset break chặn và tỉ lệ từng lựa chọn, tỉ lệ
reel dẫn tới bắt đầu học, thời gian trung bình để quay lại sau xao nhãng. Thành tích 9 cấp, lịch
nhiệt và Hành trình 66 ngày đã được cất đi
([ADR-0004](docs/decisions/0004-park-out-of-mvp-features.md),
[parked-features.md](docs/architecture/parked-features.md)).

**Bạn bè** (spec 034, [ADR-0019](docs/decisions/0019-friend-photo-sharing.md); cần build có
Firebase): khi đã đăng nhập có thêm tab thứ 4. Người dùng đồng ý và xác nhận từ 13 tuổi, kết bạn
bằng tên người dùng hoặc mã mời (hai bên chấp nhận, tối đa 30 bạn), gửi ảnh học tập kèm nhãn do
app tạo từ phiên Focus hoặc cột mốc thật (tối đa 10 ảnh/ngày), xem tối đa 20 ảnh của 24 giờ gần
nhất, thả một cảm xúc chỉ người đăng thấy, báo cáo, chặn, và nhờ bạn xác nhận cột mốc (30 ngọc
trai, vẫn trần 40/tuần). Không có số đếm công khai. Ảnh nén còn tối đa 200 KB, đã xoá EXIF và vị
trí, lưu trong Firestore (không dùng Cloud Storage). **Chưa được kiểm tra với tài khoản thật.**
Trước khi cho người ngoài nhóm dùng, nhóm phải đọc luật bảo vệ dữ liệu cá nhân hiện hành (Luật
91/2025/QH15, Nghị định 356/2025/NĐ-CP); đây không phải tư vấn pháp lý.

**Giới hạn đã biết:** ảnh hết hạn chỉ bị xoá khỏi máy chủ khi người đăng mở lại app (không dùng
TTL hay máy chủ hẹn giờ). Nếu người đăng không mở app, ảnh vẫn nằm trên Firestore; bạn bè không
đọc được nhưng người đăng và nhóm quản trị dự án thì được. Ngoài ra, nếu đồng hồ máy người đăng
chạy nhanh hơn 24 giờ thì app sẽ xoá sớm ảnh của chính họ khỏi máy chủ (bản trên máy vẫn còn).

**Hướng phát triển (chưa làm):** camera ngay trong app như bảng thiết kế `Camera`; widget màn hình
chính kiểu Locket.

## 4 tính năng nối với nhau

```text
        ┌───────────────────────┐   "Bắt đầu"    ┌───────────────────────┐
        │ HÔM NAY (4. thói quen)│ ─────────────► │ 1. ĐỘNG LỰC (reel)    │
        │ mục tiêu, streak      │                │ tối đa 3 clip         │
        └───────────────────────┘                └───────────┬───────────┘
                    ▲                                        │ "Vào học thôi" / "Bắt đầu 5 phút"
                    │ Lưu phiên: cộng phút,                  ▼
                    │ streak tăng                ┌───────────────────────┐
             ┌──────┴──────┐      hết giờ        │ 3. FOCUS              │
             │  Tổng kết   │ ◄────────────────── │ đếm giờ, đếm xao nhãng│
             └─────────────┘                     └───────────┬───────────┘
                                                             │ mở TikTok / YouTube
                                                             ▼
                                                 ┌───────────────────────┐
                    ┌─── Quay lại học ────────── │ 2. RESET BREAK        │
                    │                            │ màn can thiệp         │
                    │   ┌─ Xem 1 reel động lực ─ └───────────┬───────────┘
                    ▼   ▼                                    │ Nghỉ có chủ đích
              về FOCUS / ĐỘNG LỰC (ngữ cảnh "sau xao nhãng") ▼
                                                    nghỉ có hẹn giờ, hết giờ về FOCUS

        Mọi bước đều ghi sự kiện → tab TIẾN ĐỘ, đoạn "Phiên học" (8.2)
```

### Habit tracker có cơ sở khoa học

Phần tính nằm ở `lib/data/habit_science.dart` (hàm thuần, có unit test trong
`test/habit_science_test.dart`).

| Cơ chế | Luật | Cơ sở |
|---|---|---|
| Điểm sức mạnh 0–100% | Mỗi ngày: `điểm = điểm hôm trước × (1 − α) + α × done`, với `α = 1 − 0.05^(1/66) ≈ 0.0444`. `done` = 1 nếu tick, 0.5 nếu làm bản 2 phút, `phút Focus / phút tối thiểu` (tối đa 1) nếu học bằng Focus. Ngày nghỉ phép giữ nguyên điểm; hôm nay chưa làm thì chưa bị trừ. | Làm đều 66 ngày thì đạt 95%: 66 ngày là thời gian trung bình để một hành vi thành tự động (Lally và cộng sự, 2010). |
| Ngày nghỉ phép | Mỗi tuần (T2–CN) tối đa 1 ngày, không làm đứt chuỗi nhưng cũng không cộng vào chuỗi. | Lỡ một ngày không ảnh hưởng đáng kể tới việc hình thành thói quen (Lally, 2010); cho nghỉ có kế hoạch để tránh tâm lý "hỏng rồi, bỏ luôn". |
| Không bỏ 2 lần liên tiếp | Hôm qua bỏ thì thẻ hôm nay nhắc "Đừng bỏ 2 lần liên tiếp – làm bản 2 phút nhé". | Quy tắc "never miss twice" và quy tắc 2 phút (James Clear, *Atomic Habits*). |
| Hành trình 66 ngày | Tổng số ngày hoàn thành (không cần liên tiếp), huy hiệu 7 "Khởi động", 21 "Bền bỉ", 40 "Vững vàng", 66 "Thành thói quen". | Mốc 66 ngày của Lally (2010). |
| Ý định thực hiện | Mỗi thói quen ghi "Sau khi…" và "Tại…". | Implementation intentions (Gollwitzer & Sheeran, 2006). |
| Bản sắc | Mục tiêu có câu "Tôi là người…". | Thói quen dựa trên bản sắc (James Clear, *Atomic Habits*). |

Khi mở bước động lực sau xao nhãng (từ màn can thiệp hoặc từ sheet nhắc trong app), reel
**"Get back to work!"** là reel duy nhất được chiếu vì được ghim (`pinFirst` trong
`assets/reels/reels.json`).

## Cách chạy

Cần Flutter 3.47 trở lên (Dart 3.13) và Android Studio có máy ảo Android (Pixel, API 34+, bản
có Google Play).

```bash
flutter pub get
flutter run                      # chạy trên máy ảo đang mở
flutter test                     # chạy toàn bộ test
flutter build apk --release      # tạo build/app/outputs/flutter-apk/app-release.apk
```

- Bản web cho máy tính (spec 038, giao diện riêng trong `lib/web/`): `flutter run -d chrome`. Reset
  break, phát hiện app bị chặn và thông báo hẹn giờ chỉ có trên Android. Xem mục **Bản web**.
- APK release đang ký bằng khoá debug: đủ để cài lên máy ảo hay máy thật để demo, chưa đưa lên
  cửa hàng được.
- Phông Nunito (spec 026) nằm sẵn trong app Android nên không cần mạng; bản web không tải phông này.
- Tài khoản online (spec 016) là tuỳ chọn. Chạy `flutter run` bình thường thì app không có mục
  Tài khoản và không gọi mạng. Muốn bật: chép `firebase.env.example.json` thành
  `firebase.env.json` (không commit), điền 4 giá trị của Firebase project, rồi chạy
  `flutter run --dart-define-from-file=firebase.env.json`. Chi tiết:
  `specs/016-online-accounts/quickstart.md`.
- Bạn bè (spec 034) cần thêm `firebase deploy --only firestore:rules,firestore:indexes`. Test
  rules trên máy: `cd test/firestore_rules && npm install && npm test` (cần Java 21 trở lên, ví dụ
  thư mục `jbr` của Android Studio đặt vào `JAVA_HOME`).
- Đổi logo (logo C): sửa `specs/030-unified-world/brand.py`, chạy
  `python specs/030-unified-world/brand.py .` (cần Pillow) rồi `dart run flutter_launcher_icons` và
  `dart run flutter_native_splash:create`; bỏ các thay đổi file cấu hình trong `ios/`. Hình trong
  app do `lib/widgets/ui/disgret_mark.dart` vẽ. Xem docs/architecture/design-system.md.

## Cấp quyền trên máy ảo

Reset break cần 2 quyền bắt buộc và 1 quyền nên có:

| Quyền | Để làm gì |
|---|---|
| Xem app đang dùng (Usage access) | Biết người dùng vừa mở TikTok, YouTube… |
| Hiện trên app khác (Display over other apps) | Hiện màn can thiệp đè lên app đó |
| Thông báo (không bắt buộc) | Thông báo đang học và "Hết giờ nghỉ rồi!" |

**Cách 1, trong app:** Hôm nay → biểu tượng bánh răng (Cài đặt) → **Quyền cho Reset break** →
bấm từng dòng, bật DisGret trong trang Cài đặt của máy rồi bấm Back. Khi bấm bắt đầu học mà
thiếu quyền, app cũng hỏi.

**Cách 2, bằng lệnh** (nhanh, làm được ngay sau khi cài, trước cả khi mở app):

```bash
adb shell appops set com.nhom.focus.focus_app GET_USAGE_STATS allow
adb shell appops set com.nhom.focus.focus_app SYSTEM_ALERT_WINDOW allow
adb shell pm grant com.nhom.focus.focus_app android.permission.POST_NOTIFICATIONS
```

Danh sách app bị nhắc mặc định: TikTok, Facebook, Instagram, YouTube, Chrome. Đổi trong
Cài đặt → **Ứng dụng cần nhắc**. Muốn xem trước màn can thiệp mà không cần học: Cài đặt →
**Thử màn can thiệp**.

### Gõ tiếng Việt có dấu trên máy ảo

Máy ảo Android nhận bàn phím Mac như bàn phím vật lý: nó nhận từng phím bấm, nên bộ gõ Telex/VNI
của macOS (hay Unikey, EVKey) không ghép được dấu. Đây không phải lỗi của DisGret: trên điện thoại
thật, Gboard hay Laban Key gõ dấu bình thường. Trên máy ảo:

1. Đổi bộ gõ của Mac về **ABC** khi gõ vào máy ảo.
2. Trong máy ảo: **Settings → System → Keyboard → On-screen keyboard → Gboard → Languages → Add
   keyboard → Tiếng Việt (Telex)**.
3. **Settings → System → Keyboard → Physical keyboard → bật "Use on-screen keyboard"**, rồi gõ bằng
   cách bấm chuột trên bàn phím ảo. Hoặc chạy lệnh dưới để bàn phím ảo luôn hiện:

```bash
adb shell settings put secure show_ime_with_hard_keyboard 1
```

4. Cách nhanh nhất cho chữ dài: gõ trên Mac, copy, rồi trong máy ảo giữ ô nhập → **Paste**.

## Kịch bản demo (khoảng 5 phút)

### Chuẩn bị trước buổi thuyết trình

1. Gỡ DisGret cũ trên máy ảo, kéo thả `build/app/outputs/flutter-apk/app-release.apk` vào cửa sổ
   máy ảo để cài.
2. Cấp 3 quyền bằng 3 lệnh ở trên.
3. Mở YouTube một lần, bỏ qua các màn chào và đăng nhập, để lúc demo YouTube vào thẳng trang chủ.
4. Bật quay màn hình làm video dự phòng: nút **…** (Extended controls) của máy ảo →
   **Record and Playback** / **Screen record** → Start.

### Trên lớp

1. **Onboarding.** Mở DisGret → màn chờ: vòng logo DisGret tự vẽ, Gret nhô lên từ biển,
   "Đang chuẩn bị biển…" (khoảng 1,4 giây) → Gret hỏi tên gọi ngay trang đầu, nhập "Khôi" (để trống cũng
   được) → **Tiếp tục** → chọn độ dài reel → **Tiếp tục** → trả lời 4
   câu quiz động lực trong khung suy nghĩ của Gret → chọn app hay kéo mình đi → **Tiếp tục**.
   Ở bước mục tiêu: nhập mục tiêu (ví dụ "Qua môn Tư Duy Tính Toán"), lý do, thói quen "Ôn bài",
   số phút tối thiểu chọn **Tự nhập → 1** → **Vào DisGret**: đầu màn Hôm nay ghi "Chào buổi sáng,
   Khôi" (đổi tên trong **Cài đặt → Tên gọi**) và "Hôm nay học gì?". Dải biển có Gret ở trên (ban ngày ở giao diện sáng; trời đêm khi tối hoặc ở giao diện tối)
   (chạm Gret thì Gret nói), tấm bên dưới có **Tuần này**, ba thẻ **Chuỗi liên tục / Tập trung /
   Xao nhãng**, thẻ xanh **Tiến độ hôm nay** (mục tiêu, thói quen tiếp theo, số phút và nút **Giữ
   để Bắt đầu**), **Thói quen hôm nay** và **Lối tắt** (spec 027). Độ trong của biển nằm ở
   **Tiến độ → Phiên học**.
   Ngay sau đó **hướng dẫn lần đầu** (spec 022) chạy trên Hôm nay: mọi thứ mờ đi, chỉ phần đang
   giới thiệu sáng lên trong khung viền vàng, Gret giải thích trong một thẻ (8 bước: biển, độ trong
   và chuỗi ngày, lối tắt, việc hôm nay, nút Giữ để bắt đầu, tab Thói quen, tab Tiến độ, Cài đặt).
   **Tiếp nhé** hoặc chạm ra ngoài để sang bước sau, **Bỏ qua** để tắt. Xem lại trong **Cài đặt →
   Xem lại hướng dẫn**.
   > Vì sao 1 phút: trong phiên "5 phút" của kịch bản, thời gian ở YouTube và chờ ở màn chặn bị trừ
   > vào thời gian tập trung, nên phiên chỉ còn khoảng 1–2 phút tập trung thật. Mức tối thiểu
   > 1 phút đảm bảo cuối phiên thói quen hoàn thành và streak tăng.
2. **Cài đặt** (bánh răng ở Hôm nay): bật **Chế độ demo** (1 phút chỉ dài 20 giây), bấm
   **Tạo dữ liệu mẫu** → quay lại: **Hôm nay** có mục tiêu, câu bản sắc, thói quen tiếp theo kèm
   số phút, thẻ **Chuỗi liên tục 5 ngày** và đúng một nút **Giữ để Bắt đầu**.
   - (Không bắt buộc) Tab **Thói quen**: thẻ kính, mỗi thẻ có lịch nhiệt 14 tuần, chuỗi và tỉ lệ;
     lọc **Sáng / Chiều / Tối**; chuyển **Theo ngày**, **Tuần** (7 ô T2–CN) và **Tổng thể** (lưới
     chấm 14 tuần). Giữ lâu thẻ "Ôn bài
     Tư Duy Tính Toán" → **Xem chi tiết**: lịch tháng, biểu đồ sức mạnh 60 ngày, ghi chú.
     Tab **Tiến độ** → đoạn **Thói quen**: 4 ô số liệu, biểu đồ cột và đường (đổi kỳ được), lịch %
     hoàn thành.
     Đừng đánh dấu xong thói quen nào hôm nay, nếu không streak đã lên 6 trước khi demo phiên học.
3. **Hôm nay → giữ nút Bắt đầu** → bước động lực toàn màn hình (không thanh trên, không thanh
   tab): reel đầu phát một lần, dưới có tiêu đề và một nút **Vào học thôi**; chạm để tạm dừng.
   **Vuốt xuống** để xem clip tiếp (không vuốt ngược được); sau clip thứ 3 hiện màn **Đủ liều rồi,
   vào việc thôi** → **Bắt đầu 5 phút** → phiên học ở **Quán San Hô** (nơi học mặc định): Gret ngồi
   bàn giữa, chủ quán Rùa chào "Chào mừng đến Quán San Hô!", ba bạn biển Bơ · Toán, Mochi · Văn,
   Sao · Tiếng Anh cùng học; cửa sổ nhìn ra biển của Gret. Đồng hồ treo tường đếm ngược từ 05:00
   (thật ra 100 giây), thỉnh thoảng một xao nhãng trôi tới và bị Gret hất văng. Trong phút đầu,
   chạm **Chào cả quán!** → Gret nói, một bạn đáp lại. (Muốn vào học ngay với số phút của Hôm
   nay thì bấm **Vào học thôi** ở bất kỳ clip nào.)
   - (Không bắt buộc) Bấm mũi tên quay lại → về Hôm nay, phiên vẫn chạy; dải "phiên đang chạy"
     trên thanh tab có ở cả 3 tab, chạm để về phiên. Bấm **Bắt đầu** lúc này cũng chỉ mở lại
     phiên đang chạy, không tạo phiên mới.
4. **Lần chặn 1.** Bấm Home, mở YouTube → màn can thiệp đếm ngược **10 giây** →
   **Quay lại học** → về màn phiên học, số lần xao nhãng là 1, một bạn biển nói "Mừng bạn quay
   lại!" (hoặc câu tương tự).
5. **Lần chặn 2.** Mở YouTube → chờ **15 giây** → **Xem 1 reel động lực** → bước động lực chiếu
   đúng một reel **"Get back to work!"** (vuốt không đổi clip; đồng hồ phiên tạm dừng khi xem) →
   **Vào học thôi**.
6. **Lần chặn 3.** Mở YouTube → chờ **20 giây** → **Nghỉ có chủ đích** → **5 phút** → giờ nghỉ
   bắt đầu, YouTube không bị chặn nữa.
7. **Mở lại DisGret trước khi hết giờ nghỉ.** Màn phiên học hiện "Đang nghỉ – còn …". Chờ hết giờ
   nghỉ (100 giây, thông báo "Hết giờ nghỉ rồi!") hoặc bấm **Tiếp tục** để học tiếp ngay.
   > Đừng ở lại YouTube lúc hết giờ nghỉ: màn chặn sẽ hiện lại ngay (lần 4, chờ 25 giây) và ăn
   > hết thời gian còn lại của phiên.
> **Diji** (spec 032; thử bất cứ lúc nào trong một phiên): **Cài đặt** → **Diji** chọn ngưỡng
> **2 phút**, bật **Chế độ demo** (chờ 40 giây). Đang học thì mở một app **không** nằm trong danh
> sách cần nhắc và ở lại: thông báo "Bạn rời Focus 2 phút rồi" (**Quay lại học** / **Nghỉ có chủ
> đích**), khoảng 100 giây sau là gợi ý **Xem 1 clip**. Quay lại DisGret: Diji hỏi **Quay lại 5
> phút thôi** / **Xem 1 clip động lực** / **Mình cần nghỉ thật**. Tối đa 3 thông báo mỗi phiên,
> im lặng trong giờ yên lặng 22:00–07:00. Xong nhớ tắt Chế độ demo.

8. **Hết giờ.** Phiên chạy nốt khoảng nửa phút rồi tự mở **Tổng kết**: thời gian tập trung,
   3 lần xao nhãng, Reset break đã chặn 3 lần, 1 lần nghỉ có chủ đích → chọn số sao →
   **Lưu** → hiện **"+1 ngày streak 🔥"** → **Về Hôm nay**: thẻ chuỗi lên **6 ngày**.
9. **Gret của tôi và Cửa hàng** (spec 031). Ở **Hôm nay**, bấm nút móc áo trên dải trời (kèm số
   ngọc trai: 1 ngọc cho mỗi 5 phút tập trung) → màn **Gret của tôi**: Gret trong biển đang chọn
   (mũi tên xem các biển khác) và ba dòng **Nhân vật**, **Trang sức**, **Cảnh quan** → **Vào cửa
   hàng** (mở tab **Tủ đồ**) → chạm **Nơ hồng** → bảng mua ghi "Sau khi mua còn lại" → **Mua · 20
   ngọc trai** → Gret đeo nơ. Chạm **Áo phao** khi thiếu ngọc: bảng ghi "Còn thiếu N ngọc trai",
   nút mua tắt. Quay lại, dòng **Trang sức** mở **Tủ đồ của bạn** để mặc hoặc cởi (mỗi vị trí một
   món; đồ chỉ Gret mặc, hiện trong Góc của Gret, trên bản đồ, ở quán và trong phiên học; Hôm nay
   luôn vẽ Gret không trang phục). Tab **Biển**: rạn san hô, biển băng, đáy biển sâu mở theo chuỗi
   ngày; rừng tảo bẹ, núi lửa ngầm, thành phố chìm, vịnh hoàng hôn đổi bằng 150–300 ngọc, mua xong
   thành một hòn đảo riêng trên bản đồ biển. Cuối tab: **Trang trí nhà Gret** (đổi ngọc lấy đèn
   lồng sứa, lâu đài cát… rồi **Đặt** cạnh nhà vỏ ốc của Gret trong phiên học ở biển) và **Kiểu
   quán** (Ấm cúng, Phòng mô hình) đổi cách vẽ Quán San Hô. Tab **Linh vật**: cua ẩn sĩ **Bơ** (300
   ngọc) và sáu bạn mở bằng việc học, mỗi thẻ có tiến độ: Tép (5 lần bắt đầu đúng giờ nhắc), Phồng
   (5 lần "Quay lại học"), Mây (10 giờ tập trung), Mochi (30 giờ), Bông (thói quen 21 ngày), Bự (66
   ngày). Chạm Gret trên Hôm nay: Gret thả tim, lần thứ ba thì nháy mắt. Trong phiên học Gret ngồi
   bàn làm việc (bàn đá ở biển, bàn gỗ ở quán), lần lượt viết bài, gõ máy, đọc sách.
10. **Bản đồ biển.** Tab **Thói quen** → nút bản đồ trên thanh tiêu đề: bản đồ toàn màn hình
   lướt từ toàn cảnh vào đảo có Gret. Mỗi mục tiêu là một hòn đảo có bãi cát, rạn san hô (hoặc
   băng, đá núi lửa, cỏ tuỳ vùng biển) và cá bơi quanh; mỗi thói quen là một địa danh (hang cá,
   xác tàu, rương báu…) kèm "n/66", lớn dần ở mốc 7/21/40/66 ngày; chưa làm ngày nào là một cái
   phao "?". Bóng tối tan dần quanh địa danh theo số ngày đã làm. Kéo, chụm để
   phóng to, nút +/− và **Về chỗ Gret**; chạm vào đảo để xem từng điểm và mốc 7/21/40/66 ngày.
   Phiên học diễn ra ở biển của đảo đó (ở Quán San Hô thì cửa sổ nhìn ra biển đó).
11. **Đổi nơi học.** Ở **Hôm nay**, thẻ **Học tiếp** ghi "ở Quán San Hô" → **Đổi thói quen hoặc
   thời lượng** → **Học ở**: chọn **Biển của Gret** → **Dùng kế hoạch này**: phiên sau diễn ra trong
   biển như cũ. Các bạn biển là nhân vật của Gret, không phải người thật (ADR-0011).
12. **Nhắc giờ học.** Tab **Thói quen** → mở thói quen → **Sửa** → khối **Lịch** (spec 024, như
   sự kiện trên Google Calendar: lặp lại, **Bắt đầu lúc**, kéo dài, **Nhắc khi tới giờ**) → đặt
   giờ bắt đầu khoảng 2 phút sau → **Lưu**. Lần đầu có lời nhắc, Android hỏi quyền thông báo → **Cho phép**.
   Đúng giờ (có thể trễ vài phút) Gret báo "Gret đang đợi bạn 🐟 – Tới giờ … rồi"; chạm vào để mở
   DisGret. Đã làm xong thói quen hôm nay thì hôm nay không nhắc nữa (ADR-0006).
   Bật thêm **Chặn app gây xao nhãng khi tới giờ** (spec 023): đúng giờ mà đang mở YouTube thì Gret
   che lên "Tới giờ … rồi! Bạn có chắc muốn vào YouTube không?", thở 5 giây rồi cho chọn **Bắt đầu
   học ngay** / **Để 10 phút nữa** / **Vẫn vào YouTube**.
13. **Tiến độ.** Tab **Tiến độ** → đoạn **Phiên học**: biểu đồ phút tập trung 7 ngày, tỉ lệ lựa
   chọn trên màn can thiệp, tỉ lệ reel dẫn tới bắt đầu học, thời gian quay lại trung bình (dữ liệu
   mẫu cộng với lượt demo vừa xong).
> **Bạn bè** (spec 034; cần build có Firebase, hai tài khoản và đã deploy rules cùng chỉ mục):
> đăng nhập → tab **Bạn bè** → đọc và đồng ý → đặt tên chia sẻ, tên người dùng. Nút thêm bạn: đưa
> mã mời cho máy kia, máy kia gửi lời mời, máy này **Chấp nhận**. Học một phiên từ 5 phút → màn
> Tổng kết → **Khoe khoảnh khắc** → chụp hoặc chọn ảnh → **Gửi**. Máy kia: thấy ảnh, thả cảm xúc,
> thử **Báo cáo** và **Chặn**. Từng bước: `specs/034-friends-photo-sharing/quickstart.md`.

> **Học kỳ và cột mốc** (spec 033; xem riêng sau bước 13): **Tiến độ** → **Mục tiêu học kỳ** →
> **Đặt mục tiêu kỳ mới** → ghi một môn, kéo mục tiêu cao hơn kỳ trước quá 1.0 để thấy Diji gợi
> ý mức thấp hơn (vẫn giữ được mức của mình) → **Chốt 1 mục tiêu** → xem các mốc → **Bắt đầu học
> kỳ**. Quay lại → **Cột mốc** → **+** → **Tạo cột mốc**: nút xác nhận chỉ mở sau 3 ngày. Điểm
> giữa kỳ, cuối kỳ chỉ nhập được từ ngày thi; Diji nhắc trước 3 ngày lúc 18:00 (tắt trong **Cài
> đặt** → **Diji** → **Nhắc trước mốc**). Ngọc trai thưởng được tính lại từ dữ liệu (ADR-0018).
> Điểm, cột mốc và ảnh chỉ lưu trên máy; đăng xuất tài khoản sẽ xoá chúng (có hỏi trước).

14. **Tài khoản (khi build có Firebase).** **Cài đặt** → **Tài khoản** → **Tạo tài khoản**: đọc
   thông báo quyền riêng tư → **Tôi đã đọc và đồng ý** → email + mật khẩu. Dữ liệu đang có trên
   máy được lưu lên tài khoản. Trên máy ảo thứ hai: màn giới thiệu → **Đã có tài khoản? Đăng
   nhập** → cùng tài khoản: thói quen và chuỗi ngày hiện lại. **Đăng xuất** xoá dữ liệu của tài
   khoản khỏi máy; tên gọi, danh sách app cần nhắc và lịch sử Reset break không bao giờ rời máy.

## Bản web

Chạy thử, không cần tài khoản (dữ liệu nằm trong trình duyệt):

```bash
flutter run -d chrome
```

Thử cả bạn bè và nhóm trên máy mình, không đụng đến dự án Firebase thật (cần Java 21 trở lên và
Firebase CLI):

```bash
# cửa sổ 1
firebase emulators:start --only auth,firestore --project demo-disgret
# cửa sổ 2 (chỉ bản debug dùng được emulator)
flutter run -d chrome --dart-define=FIREBASE_EMULATOR=true
```

Build: `flutter build web --release --no-web-resources-cdn` (không tải gì từ CDN). Trang web chưa
được đưa lên mạng: việc này chờ trưởng nhóm duyệt (rules và chỉ mục Firestore đã deploy ngày
2026-12-08). Cấu hình tài khoản cho bản thật:
`specs/038-web-version/accounts-dev.md`. Số đo tốc độ tải: `specs/038-web-version/perf.md`.

### Kịch bản demo bản web (khoảng 5 phút)

**Lần mở đầu tiên:** trang hỏi vài câu thiết lập (tên gọi, mục tiêu đầu tiên, động lực) rồi đưa ra
kế hoạch đầu tiên. **Bỏ qua** được; sau đó Trang chủ có thẻ **Làm tiếp**, và **Cài đặt** → **Thiết lập
ban đầu** để làm tiếp hoặc làm lại. Khi demo nhóm có thể bấm **Bỏ qua**.

**Chuẩn bị:** chạy hai lệnh ở trên. Mở thêm một hồ sơ trình duyệt thứ hai và thứ ba (hoặc cửa sổ
ẩn danh) cùng địa chỉ: ba bạn **An**, **Minh**, **Vy**. Đăng ký sẵn ba tài khoản thử
(email `@example.com`), An và Minh kết bạn, An tạo nhóm, mời Minh và Vy bằng tên người dùng, cho Vy
làm quản trị viên thứ hai, **Treo thành tựu mới** (ví dụ tên "Qua môn sạch", vật phẩm Mũ cử nhân). Chuẩn bị một ảnh bảng điểm **giả**.
Dữ liệu emulator mất khi tắt emulator.

1. **Bắt đầu học (S1).** Trang chủ → **Thêm việc hôm nay** → gõ tên → **Thêm** → **Bắt đầu Focus**
   → chọn 15 phút → **Bắt đầu**.
2. **Xao nhãng giữa phiên (S2).** Chuyển sang tab khác hơn 20 giây: tiêu đề tab đổi. Quay lại:
   Dizzy hiện ra, nói bạn đã đi bao lâu → **Quay lại học** → **Kết thúc** → **Lưu phiên**. Web chỉ
   biết tab có đang hiện hay không, không biết bạn đi đâu.
3. **Duy trì (S3).** Sau khi lưu phiên → **Xem trong Sổ theo dõi**: thấy dấu tick và cảm giác vừa
   chọn (tick được hôm nay và hôm qua; mũi tên trái, phải đổi tháng; đường mục tiêu đổi được ở
   **Cài đặt** → **Số phút mỗi ngày**) → **Kế hoạch** thêm việc cho
   ngày mai → **Cửa hàng** (ngọc trai).
4. **Minh gửi minh chứng.** **Bạn bè** → **Nhóm** → mở nhóm → **Gửi minh chứng** → nhập môn, tín
   chỉ, điểm → chọn ảnh: phần đầu đã che sẵn, kéo để thêm hoặc chỉnh vùng che → **Xem lại ảnh trước
   khi gửi** → xác nhận từng vùng → **Gửi cho quản trị viên**.
5. **An duyệt.** Mở nhóm → **Xem và duyệt** → đối chiếu → bật xác nhận khớp → **Duyệt** (ảnh bị
   xoá ngay). Nói rõ: duyệt là đối chiếu bằng mắt, không phải xác thực.
6. **Kết quả.** Minh: **Trang cá nhân** → đeo vật phẩm. An: **Bạn bè** → **Làm mới** → thấy thẻ
   danh hiệu → bấm "…" cạnh tên Minh → **Xem trang cá nhân**: thấy nhóm và danh hiệu, không thấy
   điểm hay ảnh.

Mẹo: Tab/Shift+Tab và Enter dùng được ở mọi màn hình; đổi sáng/tối bằng nút mặt trăng góc phải.

## Mã sơ đồ phân rã → file code

Mỗi file ghi mã thành phần ở dòng đầu. `kotlin/` là
`android/app/src/main/kotlin/com/nhom/focus/focus_app/`, `res/` là `android/app/src/main/res/`.

| Mã | Thành phần | File chính |
|---|---|---|
| 1.1 | Hồ sơ động lực (quiz) | `lib/data/motivation_quiz.dart`, `lib/screens/quiz_screen.dart`, `lib/widgets/quiz_question_view.dart`, `lib/data/models/user_profile.dart`, `lib/providers/onboarding_actions.dart`, `lib/web/screens/web_onboarding_screen.dart`, `lib/web/data/web_onboarding.dart` |
| 1.2 | Kho nội dung reel | `assets/reels/reels.json`, `lib/data/models/reel.dart`, `lib/data/repositories/reel_repository.dart` |
| 1.3 | Đề xuất reel theo luật, ghim reel | `lib/services/reel_recommender.dart` |
| 1.4 | Bước động lực (route `/motivation`): liều reel có điểm dừng, vuốt xuống trong liều, màn "Đủ liều", ghi lượt xem và lượt bỏ qua | `lib/screens/motivation_screen.dart`, `lib/services/motivation_dose.dart`, `lib/widgets/reels_done_view.dart`, `lib/services/reel_watch_tracker.dart` |
| 2.1 | Danh sách app cần nhắc | `lib/screens/blocked_apps_screen.dart`, `lib/data/repositories/blocked_apps_repository.dart`, `kotlin/InstalledApps.kt` |
| 2.2 | Phát hiện mở app bị chặn | `kotlin/FocusGuardService.kt` |
| 2.3 | Màn can thiệp | `kotlin/InterventionActivity.kt`, `res/layout/activity_intervention.xml`, `res/values/strings.xml`, `res/values/colors.xml`, `kotlin/GretGuardView.kt`, `res/drawable/gret_away.xml` |
| 2.4 | Nghỉ có chủ đích | `kotlin/FocusGuardService.kt`, `lib/providers/focus_session_provider.dart` |
| 3.1 | Bắt đầu phiên (một lối vào), đồng hồ, dải phiên đang chạy | `lib/services/study_starter.dart`, `lib/screens/focus_screen.dart`, `lib/services/focus_session_timer.dart`, `lib/providers/focus_session_provider.dart`, `lib/widgets/running_session_banner.dart`, `lib/widgets/minutes_picker.dart` |
| 3.2 | Phát hiện lơ là | `lib/services/focus_session_timer.dart`, `lib/providers/focus_session_provider.dart`, `lib/app.dart` |
| 3.3 | Phản hồi sau xao nhãng | `lib/widgets/focus_feedback.dart`, `lib/app.dart`, `lib/screens/motivation_screen.dart` (dừng đồng hồ khi xem động lực) |
| 3.5 | Diji nhắc khi xao nhãng (spec 032): luật nhắc, thông báo, sheet khi quay lại, một clip, màn quay lại, cài đặt | `lib/services/diji_config.dart`, `lib/services/diji_rules.dart`, `lib/services/diji_notifier.dart`, `lib/services/local_notifications.dart`, `lib/providers/diji_providers.dart`, `lib/data/models/diji_settings.dart`, `lib/data/repositories/diji_settings_repository.dart`, `lib/widgets/diji/`, `lib/screens/diji_pick_screen.dart`, `lib/screens/diji_back_screen.dart`, `lib/screens/diji_settings_screen.dart`, `assets/mascots/diji/` |
| 3.4 | Tổng kết phiên | `lib/screens/summary_screen.dart`, `lib/data/models/session.dart`, `lib/services/time_format.dart` |
| 4.1 | Đặt mục tiêu, tạo/sửa/xoá thói quen, lịch lặp lại, chọn icon | `lib/screens/habits_screen.dart`, `lib/screens/habit_form_screen.dart`, `lib/data/habit_schedule.dart`, `lib/data/habit_icon_catalog.dart`, `lib/widgets/habit_icon_picker.dart`, `lib/widgets/habit_icon_view.dart`, `lib/screens/onboarding_screen.dart`, `lib/widgets/goal_habit_sheets.dart`, `lib/widgets/goal_form_fields.dart`, `lib/widgets/habit_form_fields.dart`, `lib/widgets/empty_goal_view.dart`, `lib/widgets/edit_delete_menu.dart`, `lib/widgets/app_dialogs.dart` |
| 4.2 | Ghi nhận, streak, điểm sức mạnh, màn chi tiết, Báo cáo (trong Tiến độ) | `lib/data/habit_progress.dart`, `lib/data/habit_science.dart`, `lib/data/repositories/habit_log_repository.dart`, `lib/widgets/habit_today_card.dart`, `lib/widgets/habit_week_card.dart`, `lib/widgets/habit_check_ring.dart`, `lib/widgets/habit_heat_map.dart`, `lib/widgets/month_calendar.dart`, `lib/screens/habit_detail_screen.dart`, `lib/screens/report_screen.dart` (`ReportView`), `lib/screens/my_habits_screen.dart`. Đã cất (ADR-0004): `lib/data/achievements.dart`, `lib/widgets/level_badge.dart`, `lib/screens/achievements_screen.dart`, `lib/widgets/habit_card.dart`, `lib/widgets/habit_journey.dart` |
| 4.3 | Mục tiêu học kỳ (spec 033): gợi ý mức, kế hoạch, giữa kỳ, cuối kỳ, thưởng ngọc trai | `lib/data/models/term.dart`, `lib/services/term_rules.dart`, `lib/data/goal_rewards.dart`, `lib/data/repositories/term_repository.dart`, `lib/providers/term_providers.dart`, `lib/screens/terms/`, `lib/widgets/goals/goal_widgets.dart`, `lib/services/plan_reminders.dart` |
| 4.4 | Cột mốc đời thật (spec 033): tạo, xác nhận sau 3 ngày, ảnh chỉ trên máy | `lib/data/models/milestone.dart`, `lib/data/repositories/milestone_repository.dart`, `lib/screens/milestones/` |
| 5.1 | Khung app, 3 tab, Hôm nay, kế hoạch phiên, Tiến độ, chuỗi giao diện | `lib/main.dart`, `lib/app.dart`, `lib/router/app_router.dart`, `lib/screens/main_shell.dart`, `lib/screens/today_screen.dart`, `lib/data/session_plan.dart`, `lib/widgets/session_plan_sheet.dart`, `lib/screens/progress_screen.dart`, `lib/screens/settings_screen.dart`, `lib/providers/app_providers.dart`, `lib/l10n/app_strings.dart`, `kotlin/MainActivity.kt` |
| 5.2 | Giao diện (design system) | `lib/theme/app_theme.dart`, `lib/widgets/ui/disgret_mark.dart`, `lib/widgets/gradient_pill_button.dart`, `lib/widgets/gradient_progress_bar.dart`, `lib/widgets/progress_ring.dart`, `lib/widgets/streak_ring.dart`, `assets/fonts/`, `assets/launcher/` |
| 5.3 | Gret và biển sống: độ trong của biển, Gret trên Hôm nay, màn chờ, onboarding dạng story, phiên học trong biển | `lib/widgets/launch_overlay.dart`, `lib/providers/launch_providers.dart`, `lib/data/sea_clarity.dart`, `lib/data/mascot_mood.dart`, `lib/providers/sea_providers.dart`, `lib/widgets/sea/`, `lib/widgets/mascot/`, `lib/widgets/motion/`, `assets/mascots/gret/`, `lib/screens/onboarding_screen.dart`, `lib/screens/focus_screen.dart`, `lib/widgets/mascot/gret_view.dart`, `lib/widgets/mascot/friend_view.dart`, `lib/widgets/environment/environment_scene.dart`, `lib/widgets/ui/sea_band.dart` |
| 5.4 | Góc của Gret: ngọc trai, tủ đồ, vùng biển, linh vật | `lib/data/pearls.dart`, `lib/data/gret_corner_catalog.dart`, `lib/data/mascot_species.dart`, `lib/data/repositories/gret_corner_repository.dart`, `lib/providers/gret_corner_providers.dart`, `lib/screens/gret_corner_screen.dart`, `lib/screens/gret_shop_screen.dart`, `lib/widgets/corner/`, `lib/widgets/ui/pearl.dart`, `assets/mascots/outfits/`, `assets/mascots/friends/` |
| 5.5 | Bản đồ biển: mỗi mục tiêu một đảo, mỗi thói quen một điểm khám phá, toàn màn hình | `lib/data/sea_map.dart`, `lib/providers/sea_map_providers.dart`, `lib/widgets/sea/sea_world.dart`, `lib/screens/sea_map_screen.dart`, `lib/screens/habits_screen.dart` |
| 5.6 | Quán San Hô: học cùng các bạn biển của Gret, chọn nơi học | `lib/data/sea_cafe.dart`, `lib/data/study_place.dart`, `lib/data/repositories/study_place_repository.dart`, `lib/providers/sea_cafe_providers.dart`, `lib/widgets/cafe/`, `lib/widgets/session_plan_sheet.dart`, `lib/screens/focus_screen.dart`, `assets/mascots/friends/` |
| 5.7 | Hướng dẫn lần đầu (spec 022): làm mờ xung quanh, sáng tính năng đang chỉ | `lib/data/guided_tour.dart`, `lib/providers/tour_providers.dart`, `lib/widgets/tour/guided_tour_overlay.dart`, `lib/widgets/tour/tour_keys.dart`, `lib/screens/main_shell.dart` |
| 6.2 | Mô hình dữ liệu, lưu trữ Hive | `lib/data/models/`, `lib/data/repositories/`, `lib/data/hive_boxes.dart`, `lib/data/date_utils.dart`, `lib/data/mock_data.dart` |
| 6.3 | Tài khoản và đồng bộ (không bắt buộc, spec 016, ADR-0013) | `lib/data/sync_merge.dart`, `lib/data/sync_journal.dart`, `lib/data/repositories/account_repository.dart`, `lib/services/sync_engine.dart`, `lib/services/auth_service.dart`, `lib/services/remote_store.dart`, `lib/services/firebase_auth_service.dart`, `lib/services/firestore_remote_store.dart`, `lib/services/accounts_config.dart`, `lib/providers/account_providers.dart`, `lib/screens/account_screen.dart`, `lib/screens/sign_in_screen.dart`, `lib/screens/sign_up_screen.dart`, `lib/screens/forgot_password_screen.dart`, `firestore.rules` |
| 6.4 | Bạn bè (spec 034, ADR-0019): chia sẻ ảnh học tập, bạn bè, báo cáo, xác nhận cột mốc | `lib/data/models/friends.dart`, `lib/data/friends_rules.dart`, `lib/data/repositories/friend_photo_repository.dart`, `lib/services/photo_prep.dart`, `lib/services/friends_store.dart`, `lib/services/firestore_friends_store.dart`, `lib/services/friends_service.dart`, `lib/providers/friends_providers.dart`, `lib/screens/friends/`, `lib/widgets/friends/`, `firestore.rules`, `firestore.indexes.json`, `test/firestore_rules/` |
| 6.4 | Nhóm học trên web (spec 038, ADR-0025): thành tựu do quản trị viên treo, minh chứng đã che, duyệt, danh hiệu và vật phẩm | `lib/data/models/groups.dart`, `lib/data/group_rules.dart`, `lib/data/moment_feed.dart`, `lib/services/groups_store.dart`, `lib/services/firestore_groups_store.dart`, `lib/services/groups_service.dart`, `lib/providers/groups_providers.dart`, `lib/web/groups/`, `firestore.rules`, `test/firestore_rules/` |
| 7.1 | Quyền | `lib/screens/reset_break_permissions_screen.dart`, `lib/widgets/reset_break_sheet.dart`, `kotlin/AppPermissions.kt` |
| 7.2 | Dịch vụ theo dõi app, cầu nối Kotlin | `kotlin/FocusGuardService.kt`, `kotlin/NativeChannel.kt`, `kotlin/NativeActions.kt`, `lib/services/native_bridge.dart` |
| 8.2 | Nhật ký sự kiện, thống kê phiên học (trong Tiến độ) | `lib/data/repositories/event_repository.dart`, `kotlin/EventQueue.kt`, `lib/services/focus_stats.dart`, `lib/screens/stats_screen.dart` (`StatsView`) |

Test nằm trong `test/`, mỗi file ứng với một phần ở trên (ví dụ `reel_recommender_test.dart` cho
1.3, `stats_test.dart` cho 8.2, `session_plan_test.dart` và `navigation_test.dart` cho 5.1).

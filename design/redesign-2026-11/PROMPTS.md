# Prompts for Claude Code (redesign 2026-11)

How to use: open a NEW Claude Code conversation per phase, paste HEADER + one PHASE block. Phase 1 first. Plan mode for phases 1, 2, 4, 5. After each phase run the app (`flutter run`, press `R` for hot restart), check light and dark, then commit.

## HEADER (paste before every phase)

```
Dùng các skill impeccable, emil-design-eng và taste cho toàn bộ công việc này. Trước khi làm, liệt kê skill đang cài; nếu "taste" chưa có thì nói rõ cho tôi biết và dùng hai skill còn lại, đừng giả vờ đã dùng.

Đọc CLAUDE.md, AGENTS.md và constitution. Sau đó đọc design/redesign-2026-11/HANDOFF.md và tokens.json, rồi mở ảnh trong design/redesign-2026-11/screens/ liên quan tới giai đoạn này (bản -Dark là chế độ tối). Cần số đo chính xác thì mở HTML tương ứng trong boards-html.zip. Đây là bản thiết kế xem trước, không phải code Flutter; không chép nguyên văn HTML. Mascot dùng SVG trong design/redesign-2026-11/mascots/ qua flutter_svg.

Chạy các bước Spec Kit theo CLAUDE.md (/speckit-specify, rồi /speckit-plan, /speckit-tasks, /speckit-implement); kiểm tra .specify/feature.json trỏ đúng thư mục specs/NNN-* trước khi plan/tasks/implement. Nếu thiết kế mâu thuẫn với code hiện có thì dừng lại hỏi tôi, đừng tự chọn. Code chạy được cả trên web (kIsWeb). Chạy dart format, flutter analyze, flutter test và báo kết quả thật. Trả lời tôi bằng tiếng Việt; file trong repo viết tiếng Anh, chữ trên giao diện tiếng Việt. Ghi mã task (ví dụ 001-T009) vào commit message.
```

## PHASE 1: design system (screens: Main, Dark, Habits, FocusRun, Settings, Splash, Skeleton)

```
Giai đoạn này chỉ làm NỀN TẢNG giao diện, chưa làm tính năng mới.
Spec: "Giao diện mới (design system)".
- Đổi màu/font/bo góc trong lib/theme/app_theme.dart theo tokens.json (màn hình không viết màu cứng).
- Đóng gói Nunito 600/700/800 vào assets/fonts/ chạy offline.
- Widget dùng chung: nút chính (gradient nhẹ), nút kính, nút icon 44px, thẻ kính, thanh điều hướng nổi 3 tab (Hôm nay, Thói quen, Tiến độ), sheet kéo từ dưới lên, skeleton, helper chuyển động theo luật Emil trong HANDOFF.md; tôn trọng MediaQuery.disableAnimations.
- Kính mờ (BackdropFilter) phải có phương án nền đặc cho web và máy ảo yếu.
- Giữ tên widget cũ (GradientPillButton, GradientProgressBar). Chưa đụng tới màn Kotlin Reset break.
- Widget test hoặc golden test cho sáng/tối của các widget dùng chung.
```

## PHASE 2: restyle existing screens (Main, FocusSetup, FocusRun, FocusDone, ResetBreak, Habits, CreateHabit, Report, Achievements, Settings, Login, Register, Splash, Skeleton)

```
Giai đoạn này đổi giao diện các màn ĐÃ CÓ theo ảnh thiết kế, dùng widget chung của giai đoạn 1; không đổi logic.
Spec: "Đổi giao diện các màn hiện có".
- Làm theo thứ tự: Splash + Skeleton, Hôm nay, Focus (3 màn), Thói quen + Tạo thói quen, Tiến độ, Thành tích, Cài đặt, Đăng nhập/Đăng ký.
- Hôm nay có dải biển và linh vật Gret ở đầu trang; mỗi mục tiêu có lịch nhiệt 14 tuần riêng (xem Habits.png).
- Màn chặn Reset break (Kotlin): đổi màu trong android/app/src/main/res/values/colors.xml theo tokens dark, làm SAU CÙNG và tách thành task riêng.
- Không làm tab "Bạn bè" và không làm cửa hàng ở giai đoạn này.
```

## PHASE 3: mascots, environments, Reels (Mascots, Environments, Reels, ReelsDone)

```
Spec: "Linh vật, cảnh quan và Reels đơn giản".
- Widget GretView(state) và FriendView(species) từ SVG (5 trạng thái Gret). Không vẽ lại Gret.
- Cảnh quan (Environments.png) làm bằng widget/CustomPainter, không dùng ảnh bitmap.
- Reels: toàn màn hình, không thanh trên, không chữ "clip tiếp theo", vuốt xuống để xem clip tiếp, một nút duy nhất "Vào học thôi". Giữ ADR-0003: số clip mỗi lần có giới hạn (xem ReelsDone.png). Reels không còn là tab, mở từ Focus lúc xao nhãng và từ Reset break.
```

## PHASE 4: pearls, shop, wardrobe, achievements (Economy, Shop*, BuySheet, Wardrobe, Achievements2)

```
Spec: "Ngọc trai, cửa hàng và tủ đồ".
- Đọc kỹ Economy.png: ngọc trai chỉ kiếm bằng hành vi, chỉ cộng không trừ, mua bằng ngọc trai đã kiếm (không tiền thật), sở hữu vĩnh viễn. Các con số là đề xuất: đặt trong một file cấu hình duy nhất để dễ chỉnh.
- Lưu bằng Hive, có migration cho dữ liệu hiện có; mỗi lần cộng ngọc trai ghi một dòng sổ (lý do, số lượng, thời điểm) để kiểm tra được.
- Chống cộng trùng: mỗi hành vi chỉ tính một lần đúng quy tắc (ví dụ một check-in mỗi ngày).
- Cửa hàng 3 tab (nhân vật, trang sức, cảnh quan), sheet mua, tủ đồ "Gret của tôi", thành tựu mới. Giá phụ kiện lấy từ mascots/meta.json.
```

## PHASE 5: Diji nudges (Diji, DijiNotif, DijiSheet, DijiPick, DijiBack, DijiSettings)

```
Spec: "Diji nhắc khi xao nhãng". Bản đầu chạy bằng LUẬT, không dùng mô hình AI.
- Dựa trên cơ chế phát hiện rời app (>= 3 giây) đã có ở Focus mode. Ngưỡng nhắc mặc định 5 phút (tuỳ chọn 2/5/10).
- Nhắc theo nấc: lần 1 thông báo nhẹ (Quay lại học / Nghỉ có chủ đích); lần 2 gợi ý đúng 1 clip theo lý do động lực của người dùng; tối đa 3 lần mỗi phiên rồi im lặng. Giờ yên lặng 22:00-07:00. Nút "Hôm nay đừng nhắc nữa".
- Diji chỉ biết tên app, không đọc nội dung, mọi thứ lưu trên máy. Hiện câu này trước khi xin quyền Usage Access.
- Android 13+ cần xin quyền thông báo; thông báo cục bộ, chưa cần server. Web và iOS ẩn tính năng này.
- Viết bộ kịch bản kiểm thử (unit test) cho luật: tuần thường, sát ngày thi, 1:30 sáng (khuyên ngủ, không đẩy học), đã học 4 tiếng.
- Không gọi dịch vụ AI nào ở giai đoạn này.
```

## PHASE 6: semester goals and real-life milestones (DijiGoals, DijiPlan, DijiMid, DijiEnd, Milestones, CreateMilestone, MilestoneDone)

```
Spec: "Mục tiêu học kỳ và cột mốc đời thật".
- Mục tiêu học kỳ: đặt đầu kỳ, kế hoạch chia mốc, kiểm tra giữa kỳ (Diji tính lại có khả thi không), kết quả cuối kỳ. Thưởng 3 mức: đạt mục tiêu / cách không quá 0.5 / học đủ >= 80% kế hoạch bất kể điểm. Điểm do người dùng tự nhập; đặt trần ngọc trai mỗi kỳ.
- Cột mốc đời thật có 3 mức xác nhận (tự xác nhận / kèm ảnh / bạn xác nhận). Mức "bạn xác nhận" cần server nên bản đầu chỉ làm hai mức đầu.
- Lưu Hive. Chưa làm bất cứ thứ gì cần tài khoản.
```

## NOT NOW: social network (Camera, SendPhoto, Feed, Profile)

Needs the Firebase sync (S1/S2) first, plus moderation, report/block and an age gate. Keep the designs only. Read the `Social` board and the data-protection note in HANDOFF.md before the group decides.

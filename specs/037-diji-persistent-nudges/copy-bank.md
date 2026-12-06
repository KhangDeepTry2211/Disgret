# Copy bank for spec 037 (draft for stop 2)

All sentences Dizzy can say in a notification, in Vietnamese. In the code they live in ONE file,
`lib/l10n/diji_copy.dart` (task 037-T010), with exactly these texts once the lead approves them.
Tones: **g** = Nhẹ nhàng, **d** = Thẳng thắn, **k** = Kiên trì.

## Rules the bank follows

- Every situation has at least 6 variants per tone; rotation never gives the same variant twice in a
  row (the last index is kept per situation on the phone).
- Title at most 40 characters, body at most 110, counted after the slots are filled with their
  longest values (a unit test checks this).
- Slots: `{chuỗi}` streak in days, `{việc}` tasks today, `{đã xong}` tasks ticked, `{còn}` tasks left,
  `{ngày}` days to the semester goal (14 or fewer). `{còn}` and `{ngày}` are additions to the brief.
  `{môn}` (subject) is **not used in any notification**: the approved rule is that task and subject
  names never appear in a notification, so `{môn}` stays out of this file (it may be used inside
  the app later, never here).
- Funny, never blame, threaten, mention grades or exams, compare with friends, or mock. A test
  blocks these words: `điểm`, `trượt`, `thất bại`, `lười`, `kém`, `dốt`, `ngu`, `phạt`, `mất chuỗi`, `sẽ mất`, `bạn bè`, `bạn cùng lớp`, `hơn bạn`, `Lý do`, `lý do`, `thi`, `kỳ thi`, `bỏ cuộc`, `tệ`, `vô dụng`, `đáng xấu hổ`, `Dizzy buồn`, `buồn lắm`, `Dizzy giận`.
- The word "Lý do" and the reason's name (Gia đình, Tiền bạc...) are never in a notification (the
  design board shows one; the approved rule wins). The clip text says "hợp với bạn" instead.
- A famous person's name is used only if the student typed it. No variant below uses one, so there
  is nothing to type; the slot `{người}` is not created now.
- Streak: step 2 uses the streak only to invite, never to threaten ("sẽ mất", "đứt" are blocked).
  With streak 0 it says "bắt đầu lại" (situation L2z).
- The ladder (L1 to L5) is only used by the tone Kiên trì, so it has only the `k` voice.
- Part B (BM, BMd, BN, BF, BE) is written for all three tones.
- The send time is chosen by the student (morning, afternoon or evening), so no start-of-day text
  (BM, BMd, BN) says "sáng"; a test blocks "Chào buổi sáng", "Sáng nay", "Dậy thôi", "Sáng rồi" and
  similar. Texts also read naturally when `{việc}` = 1 and `{đã xong}` = 1 (a test fills those).
- Dizzy's feelings are not the student's job: no "Dizzy buồn" or "Dizzy giận"; Dizzy may be happy
  when the student does something.

## Lock-screen text (visibility private)

When the phone is locked Android shows this generic text instead; the real text above appears after
unlock. It has no number, no task, no subject and no reason.

| Channel | Title | Body |
|---|---|---|
| `diji_persistent` (ladder) | Dizzy nhắn bạn một câu | Mở khoá để xem nhé |
| `diji_daily` (part B) | Dizzy có 1 động lực cho bạn | Mở khoá để xem nhé |

## Situations


### L1 — Ladder step 1 (+2 min)

Dizzy face: **normal**. Buttons: Quay lại học / Về học 5 phút; Nghỉ có chủ đích.


**Tone k**

| # | Title | Body |
|---|---|---|
| 1 | Dizzy thấy bạn đi lạc rồi nè | Quay lại chỉ cần 5 phút. Dizzy đợi ở đây. |
| 2 | Ơ, bạn đi đâu thế? | Dizzy ngó quanh mà chưa thấy bạn. Về học 5 phút nhé? |
| 3 | Dizzy gõ cửa nhẹ nhẹ nè | Chỉ 5 phút thôi, xong rồi muốn đi đâu cũng được. |
| 4 | Bạn còn nhớ Dizzy không? | Dizzy vẫn đang giữ chỗ cho bạn. Quay lại nhé? |
| 5 | Dizzy vẫy vây gọi bạn đây | Phiên Focus vẫn đang chờ. Về học 5 phút thôi nha. |
| 6 | Ding dong, Dizzy đây! | Mới đi một lát thôi mà. Về học 5 phút nhé, Dizzy chờ. |

### L2 — Ladder step 2 (+5 min), streak above 0

Dizzy face: **alert**. Buttons: Về học 5 phút; Nghỉ có chủ đích.


**Tone k**

| # | Title | Body |
|---|---|---|
| 1 | Đèn của Dizzy hơi mỏi rồi đó | Chuỗi {chuỗi} ngày vẫn đang chờ. Về học 5 phút thôi. |
| 2 | Chuỗi {chuỗi} ngày đang vẫy bạn | Về học 5 phút là chuỗi đi tiếp liền. Dizzy giữ chỗ rồi. |
| 3 | Dizzy nhắc nhỏ về chuỗi {chuỗi} ngày | Một chút xíu thôi là hôm nay vẫn có tên bạn. Về học nhé? |
| 4 | {chuỗi} ngày rồi, giỏi quá nè | Thêm 5 phút nữa cho đẹp hôm nay nhé. |
| 5 | Đèn Dizzy sáng, chuỗi cũng sáng | Chuỗi {chuỗi} ngày. Về học 5 phút để đèn sáng tiếp nha. |
| 6 | Chuỗi {chuỗi} ngày đang đợi bạn | Dizzy canh giúp rồi. Bạn về học 5 phút là xong. |

### L2z — Ladder step 2 (+5 min), streak is 0 ("bắt đầu lại")

Dizzy face: **alert**. Buttons: Về học 5 phút; Nghỉ có chủ đích.


**Tone k**

| # | Title | Body |
|---|---|---|
| 1 | Mình bắt đầu lại nhé? | Chuỗi nào cũng có ngày đầu tiên. Về học 5 phút là có ngày đầu rồi. |
| 2 | Dizzy đếm lại từ 1 cùng bạn | Bắt đầu lại có gì đâu. Về học 5 phút thôi. |
| 3 | Ngày đầu tiên của chuỗi mới nè | Dizzy làm chứng cho bạn. Về học 5 phút nhé? |
| 4 | Bắt đầu lại cũng là bắt đầu | Chỉ cần 5 phút hôm nay, Dizzy ghi ngày 1 cho bạn. |
| 5 | Dizzy không đếm chuyện cũ đâu | Mình bắt đầu lại từ giờ. Về học 5 phút nha. |
| 6 | Chuỗi mới, Dizzy đi cùng bạn | 5 phút đầu là khó nhất. Về học để Dizzy ghi ngày 1 nhé. |

### L3 — Ladder step 3 (+8 min), exactly one clip

Dizzy face: **alert**. Buttons: Xem 1 clip; Về học.


**Tone k**

| # | Title | Body |
|---|---|---|
| 1 | Dizzy không giận, chỉ chờ hơi lâu | Có 1 clip ngắn hợp với bạn. Xem xong Dizzy đưa về. |
| 2 | Dizzy có quà nhỏ cho bạn | 1 clip ngắn thôi, xem xong là về học nhé. |
| 3 | Xem 1 clip rồi về nha | Dizzy chọn sẵn đúng 1 clip cho bạn. Hết clip là hết, hứa luôn. |
| 4 | Dizzy chọn 1 clip này cho bạn | Xem xong Dizzy dẫn bạn về lại bài. Không có clip thứ hai đâu. |
| 5 | Nghỉ mắt 1 clip thôi nhé | Dizzy mời 1 clip ngắn. Xong là mình về học cùng nhau. |
| 6 | Một clip thôi, Dizzy hứa | Xem xong mình quay lại học. Dizzy không giận đâu. |

### L4 — Ladder step 4 (+12 min), the ask drops to 2 minutes

Dizzy face: **alert**. Buttons: Học 2 phút; Mình cần nghỉ.


**Tone k**

| # | Title | Body |
|---|---|---|
| 1 | Thoả thuận nhé: học 2 phút thôi | Chỉ 2 phút rồi nghỉ. Hết 2 phút bạn muốn gì Dizzy cũng chịu. |
| 2 | Dizzy xuống nước: 2 phút thôi | Hạ mức xuống thật nhỏ cho dễ bắt đầu. Học 2 phút nhé? |
| 3 | 2 phút thôi, Dizzy canh đồng hồ | Hết 2 phút, bạn dừng cũng được. Dizzy không hỏi thêm. |
| 4 | Mặc cả với Dizzy đi | Bạn học 2 phút, Dizzy im lặng đến hết phiên này. Chốt kèo không? |
| 5 | Nhỏ xíu thôi: 2 phút | Mở bài ra, đọc đúng 2 phút. Làm được là bạn có đà rồi. |
| 6 | Dizzy hạ mức xuống thấp rồi nè | Chỉ cần 2 phút để bắt đầu. Bước qua mức này là xong. |

### L5 — Ladder step 5 (+20 min), Dizzy sleeps, nothing more that day

Dizzy face: **asleep**. Buttons: Mở Focus.


**Tone k**

| # | Title | Body |
|---|---|---|
| 1 | Dizzy đi ngủ đây, mai gặp lại | Hôm nay Dizzy không nhắc nữa. Cần thì mở Focus bất cứ lúc nào. |
| 2 | Dizzy ngáp một cái rồi | Đèn tắt nhé, Dizzy nghỉ hôm nay. Muốn học thì mở Focus. |
| 3 | Chúc ngủ ngon từ Dizzy | Dizzy hết nhắc hôm nay rồi. Bạn cần thì Focus vẫn mở. |
| 4 | Đèn của Dizzy tắt rồi | Hôm nay Dizzy nghỉ. Mai Dizzy lại sáng cùng bạn. |
| 5 | Dizzy hạ màn đây | Hôm nay thế là đủ rồi. Khi nào sẵn sàng thì mở Focus nhé. |
| 6 | Zzz… Dizzy ngủ đây | Không nhắc thêm nữa. Cần Dizzy thì mở Focus, Dizzy dậy liền. |

### BM — Part B, morning, there are tasks ({việc})

Dizzy face: **happy**. Buttons: Coi việc hôm nay; Nhận động lực.


**Tone g**

| # | Title | Body |
|---|---|---|
| 1 | Dizzy có 1 động lực cho bạn hôm nay | Hôm nay bạn có {việc} việc. Mình mở ra xem thử nhé. |
| 2 | Dizzy rủ bạn bắt đầu nè | Hôm nay có {việc} việc đang đợi. Bắt đầu nhỏ thôi là được. |
| 3 | Một ngày mới nhẹ nhàng nhé | Bạn có {việc} việc hôm nay. Mình bắt đầu từ việc nhỏ nhất nhé. |
| 4 | Dizzy ghé qua chào bạn | Hôm nay có {việc} việc. Mở xem một chút cho đỡ lo nhé. |
| 5 | Dizzy đang nghĩ đến bạn | Có {việc} việc cho hôm nay. Bắt đầu từ từ cũng được. |
| 6 | Có Dizzy đi cùng hôm nay | Hôm nay bạn có {việc} việc. Mình làm từng việc một nhé. |

**Tone d**

| # | Title | Body |
|---|---|---|
| 1 | Hôm nay có {việc} việc | Chọn 1 việc, làm 5 phút. Dizzy chờ bạn tick. |
| 2 | Dizzy gọi bạn nè | {việc} việc đang chờ. Bắt đầu từ việc dễ nhất. |
| 3 | Bắt đầu thôi nào | Hôm nay có {việc} việc. Mở danh sách, làm việc đầu tiên. |
| 4 | Việc hôm nay đang chờ bạn | Mở danh sách ra và làm việc nhỏ nhất trước. |
| 5 | Dizzy gọi đây, đến giờ rồi | Hôm nay có {việc} việc. Làm 1 việc rồi tick, thế thôi. |
| 6 | Vào việc nhé | Có {việc} việc hôm nay. Bắt đầu từ việc nhẹ nhất, làm liền. |

**Tone k**

| # | Title | Body |
|---|---|---|
| 1 | Dizzy có 1 động lực cho bạn hôm nay | Hôm nay có {việc} việc, chưa tick việc nào. Mở xem thử, Dizzy hứa không cắn. |
| 2 | Dizzy ló đầu lên chào nè | Có {việc} việc đang chờ. Mở ra liếc một cái thôi cũng được. |
| 3 | Đèn Dizzy sáng rồi, bạn đâu? | Hôm nay có {việc} việc. Tick việc đầu tiên cho đèn Dizzy sáng nhé. |
| 4 | Báo cáo: có {việc} việc cần bạn | Dizzy đã kiểm tra, việc nào cũng làm được. Mở xem nhé. |
| 5 | Ting ting, đến giờ khởi động | {việc} việc đang xếp hàng. Bạn chỉ cần bắt đầu việc đầu. |
| 6 | Dizzy canh sẵn ở đây nè | Hôm nay có {việc} việc. Mở danh sách, Dizzy cổ vũ bạn. |

### BMd — Part B, morning, some tasks already ticked ({đã xong} of {việc})

Dizzy face: **happy**. Buttons: Coi việc hôm nay; Nhận động lực.


**Tone g**

| # | Title | Body |
|---|---|---|
| 1 | Bạn đã xong {đã xong} việc rồi | Còn lại không nhiều đâu. Mở xem việc tiếp theo nhé. |
| 2 | Dizzy thấy bạn đã bắt đầu | Xong {đã xong} trên {việc} việc rồi. Làm thêm 1 việc nữa nhé? |
| 3 | Khởi đầu tốt lắm | {đã xong} trên {việc} việc đã tick. Mình đi tiếp từ từ nhé. |
| 4 | Dizzy vui lắm nè | Bạn xong {đã xong} việc rồi. Còn một ít thôi, mở xem nhé. |
| 5 | Bạn đang làm tốt đó | Đã xong {đã xong} trên {việc} việc. Việc tiếp theo cũng nhẹ thôi. |
| 6 | Có bạn là Dizzy yên tâm | Xong {đã xong}/{việc} việc rồi. Mở xem việc kế tiếp nhé. |

**Tone d**

| # | Title | Body |
|---|---|---|
| 1 | Xong {đã xong}/{việc} rồi | Làm tiếp 1 việc nữa. Mở danh sách và tick. |
| 2 | Đang đà tốt, làm tiếp | Xong {đã xong} trên {việc} việc. Chọn việc tiếp theo. |
| 3 | Đã tick {đã xong} việc | Còn lại làm nốt cho gọn. Mở danh sách nhé. |
| 4 | Đi tiếp thôi | {đã xong}/{việc} việc xong. Làm việc kế tiếp, 5 phút thôi. |
| 5 | Dizzy ghi nhận {đã xong} việc | Giờ làm thêm 1 việc nữa. Mở danh sách ra. |
| 6 | Làm tiếp nhé | Hôm nay xong {đã xong} trên {việc} việc. Chọn 1 việc làm tiếp. |

**Tone k**

| # | Title | Body |
|---|---|---|
| 1 | Dizzy vỗ vây {đã xong} lần rồi! | Xong {đã xong} trên {việc} việc. Làm thêm 1 việc, Dizzy vỗ vây tiếp! |
| 2 | Đà đang tốt, đừng phanh nhé | Xong {đã xong}/{việc} việc. Dizzy muốn thấy thêm 1 việc được tick. |
| 3 | Dizzy khoe: bạn xong {đã xong} việc | Khoe xong rồi, giờ mình làm việc kế tiếp nhé? |
| 4 | Còn một ít nữa thôi nè | Xong {đã xong} trên {việc} việc. Mở xem, Dizzy cổ vũ. |
| 5 | Đèn Dizzy sáng thêm rồi | Bạn xong {đã xong} việc. Thêm 1 việc nữa cho đèn sáng hơn. |
| 6 | Bạn chạy trước Dizzy rồi đó | Xong {đã xong} trên {việc} việc. Dizzy chạy theo, mở danh sách nào. |

### BN — Part B, no tasks today

Dizzy face: **normal**. Buttons: Mở kế hoạch; Nhận động lực.


**Tone g**

| # | Title | Body |
|---|---|---|
| 1 | Hôm nay chưa có việc nào | Thêm 1 việc nhỏ cho hôm nay nhé, làm xong thì tick. |
| 2 | Dizzy gợi ý nhẹ một chút | Hôm nay còn trống. Thử thêm 1 việc nhỏ xíu nhé? |
| 3 | Một việc nhỏ là đủ rồi | Hôm nay chưa có việc nào. Mở kế hoạch thêm 1 việc nhé. |
| 4 | Chào bạn, hôm nay còn trống | Thêm 1 việc nhỏ để Dizzy cùng bạn bắt đầu nhé. |
| 5 | Dizzy ghé xem kế hoạch | Chưa có việc cho hôm nay. Thêm 1 việc nhẹ nhàng thôi. |
| 6 | Hôm nay mình bắt đầu từ đâu nhỉ? | Thêm 1 việc nhỏ, làm xong thì tick nhé. |

**Tone d**

| # | Title | Body |
|---|---|---|
| 1 | Chưa có việc nào hôm nay | Thêm 1 việc nhỏ, làm xong thì tick. |
| 2 | Kế hoạch hôm nay đang trống | Mở kế hoạch, thêm 1 việc. Làm 5 phút là đủ. |
| 3 | Thêm việc đi nào | Hôm nay chưa có gì. Chọn 1 việc nhỏ và ghi vào. |
| 4 | Hôm nay trống, thêm 1 việc | Chỉ cần 1 việc nhỏ. Mở kế hoạch thêm vào. |
| 5 | Chưa có việc, thêm 1 việc | Dizzy gợi ý luôn: việc nhỏ nhất bạn nghĩ ra. |
| 6 | Bắt đầu bằng 1 việc | Hôm nay chưa có việc. Thêm 1 việc, làm xong thì tick. |

**Tone k**

| # | Title | Body |
|---|---|---|
| 1 | Chưa có việc nào, Dizzy gợi ý luôn | Thêm 1 việc nhỏ, làm xong thì tick nhé. Dizzy chờ ở đây. |
| 2 | Kế hoạch trống trơn nè | Thêm 1 việc nhỏ là có chỗ bắt đầu liền. Mở kế hoạch nhé. |
| 3 | Dizzy tìm mãi chưa thấy việc nào | Bạn thêm giúp 1 việc nhỏ nhé. Dizzy tick cùng. |
| 4 | Trang trống, đèn Dizzy cũng tối | Thêm 1 việc nhỏ cho đèn sáng lên nào. |
| 5 | Ê, kế hoạch hôm nay hơi vắng | Thêm 1 việc xíu xiu thôi, làm xong Dizzy vỗ vây. |
| 6 | Dizzy xin 1 việc nhỏ nhé | Hôm nay chưa có việc. Ghi 1 việc vào, mình bắt đầu từ đó. |

### BF — Part B, follow-up 60 minutes later, nothing ticked ({còn} left)

Dizzy face: **alert**. Buttons: Mở kế hoạch; Nhận động lực.


**Tone g**

| # | Title | Body |
|---|---|---|
| 1 | Dizzy vẫn ở đây nè | Còn {còn} việc chưa tick. Chọn 1 việc nhỏ thôi cũng được. |
| 2 | Dizzy hỏi thăm một chút | Bạn ổn không? Còn {còn} việc, mình bắt đầu từ việc nhỏ nhất nhé. |
| 3 | Chưa muộn đâu bạn ơi | Còn {còn} việc chưa tick. Một việc nhỏ cũng là bắt đầu rồi. |
| 4 | Dizzy ở bên bạn nè | Còn {còn} việc đang chờ. Mở danh sách khi nào bạn sẵn sàng nhé. |
| 5 | Dizzy nhắc nhẹ một lần nữa | Còn {còn} việc chưa tick. Chọn việc dễ nhất nhé. |
| 6 | Mình thử lại một chút nhé | Còn {còn} việc. Chỉ cần 5 phút cho việc đầu tiên. |

**Tone d**

| # | Title | Body |
|---|---|---|
| 1 | Chưa tick việc nào | Còn {còn} việc. Chọn 1 việc, làm 5 phút. |
| 2 | Một tiếng rồi đó | Còn {còn} việc chưa tick. Mở danh sách, làm việc đầu. |
| 3 | Dizzy nhắc lần hai | Còn {còn} việc. Chọn việc nhỏ nhất và bắt đầu. |
| 4 | Đến lúc làm 1 việc rồi | Còn {còn} việc chưa tick. 5 phút thôi, Dizzy chờ. |
| 5 | Vào việc thôi | Còn {còn} việc đang chờ. Mở danh sách, chọn 1 việc. |
| 6 | Còn {còn} việc chưa tick | Chọn 1 việc nhỏ, bắt đầu ngay bây giờ nhé. |

**Tone k**

| # | Title | Body |
|---|---|---|
| 1 | Dizzy lại ló đầu ra nè | Còn {còn} việc chưa tick. Chọn 1 việc nhỏ thôi cũng được. |
| 2 | Dizzy ngồi chờ cả tiếng rồi | Còn {còn} việc chưa tick. Một việc nhỏ thôi cũng được. |
| 3 | Ting ting, Dizzy lại đây | Còn {còn} việc. Tick 1 việc, Dizzy im liền. |
| 4 | Đèn Dizzy nhấp nháy rồi nè | Còn {còn} việc chưa tick. Mở danh sách cho đèn dịu lại. |
| 5 | Dizzy bơi qua hỏi thăm | Bạn chọn 1 trong {còn} việc còn lại nhé. Việc nhỏ nhất cũng được. |
| 6 | Dizzy đếm được 1 tiếng rồi | Còn {còn} việc chưa tick. Bắt đầu 1 việc nhỏ nhé. |

### BE — Part B, evening, semester goal within 14 days ({ngày} days, {đã xong} of {việc} ticked)

Dizzy face: **happy**. Buttons: Mở kế hoạch; Nhận động lực.


**Tone g**

| # | Title | Body |
|---|---|---|
| 1 | Còn {ngày} ngày đến mục tiêu kỳ này | Hôm nay xong {đã xong} trên {việc} việc. Thêm 1 việc nhẹ là đủ rồi. |
| 2 | Dizzy nhớ mục tiêu của bạn | Còn {ngày} ngày nữa. Tối nay làm thêm 1 việc nhỏ nhé. |
| 3 | Buổi tối nhẹ nhàng nè | Hôm nay xong {đã xong}/{việc} việc. Còn {ngày} ngày, mình đi từng bước. |
| 4 | Mục tiêu kỳ này đang đến gần | Còn {ngày} ngày. Một việc nhỏ tối nay cũng giúp ích. |
| 5 | Dizzy ghé hỏi thăm buổi tối | Còn {ngày} ngày đến mục tiêu. Làm thêm 1 việc rồi nghỉ nhé. |
| 6 | Gần tới rồi, đi từ từ thôi | Còn {ngày} ngày. Hôm nay xong {đã xong} việc, thêm 1 việc nữa là đẹp. |

**Tone d**

| # | Title | Body |
|---|---|---|
| 1 | Còn {ngày} ngày đến mục tiêu | Hôm nay xong {đã xong}/{việc} việc. Làm thêm 1 việc. |
| 2 | Tối nay làm thêm 1 việc | Còn {ngày} ngày tới mục tiêu. Mở kế hoạch, chọn việc. |
| 3 | {ngày} ngày nữa là tới mốc | Xong {đã xong} trên {việc} việc hôm nay. Thêm 1 việc nhé. |
| 4 | Mục tiêu còn {ngày} ngày | Hôm nay còn {còn} việc. Mở kế hoạch, làm thêm 1 việc. |
| 5 | Gần mốc rồi, vào việc | Còn {ngày} ngày. Làm 1 việc nữa rồi nghỉ. |
| 6 | Chốt ngày hôm nay nào | Xong {đã xong}/{việc} việc. Còn {ngày} ngày đến mục tiêu, thêm 1 việc. |

**Tone k**

| # | Title | Body |
|---|---|---|
| 1 | Còn {ngày} ngày đến mục tiêu kỳ này | Hôm nay xong {đã xong} trên {việc} việc. Thêm 1 việc là đủ một ngày đẹp. |
| 2 | Dizzy đếm ngược: còn {ngày} ngày | Hôm nay xong {đã xong}/{việc} việc. Thêm 1 việc, Dizzy vỗ vây. |
| 3 | Mốc kỳ này đang vẫy tay chào | Còn {ngày} ngày. Tối nay thêm 1 việc nhỏ nhé? |
| 4 | Dizzy ngửi thấy mục tiêu gần rồi | Còn {ngày} ngày. Xong thêm 1 việc là Dizzy ngủ ngon. |
| 5 | Buổi tối, Dizzy thức đợi bạn | Còn {ngày} ngày tới mục tiêu. Làm thêm 1 việc rồi nghỉ nhé. |
| 6 | Còn {ngày} ngày, bơi tiếp nào | Hôm nay xong {đã xong} trên {việc} việc. Thêm 1 việc nữa nhé. |

## One-time messages inside the app (not rotated)

| Id | Where | Text |
|---|---|---|
| tone-back | Hôm nay, once, after two swipes in a row | Dizzy thấy bạn vuốt bỏ vài lần, nên từ mai Dizzy nhắc nhẹ nhàng lại nhé. Muốn đổi lại thì vào Cài đặt > Dizzy. |
| less-daily | Hôm nay, once, after three swipes in a row | Dizzy sẽ nhắc ít lại một tuần cho đỡ phiền. Hết tuần Dizzy quay lại như cũ. |
| ask-time | Hôm nay, once, when no send time exists | Bạn học hiệu quả nhất lúc nào? (Buổi sáng / Buổi chiều / Buổi tối / Để sau) |
| kien-tri-note | Cài đặt > Dizzy, under the tone | Kiên trì: Dizzy nhắc tối đa 5 lần mỗi phiên, 8 lần mỗi ngày. Quay lại học là Dizzy dừng ngay. Mặc định là Nhẹ nhàng. |
| daily-note | Cài đặt > Dizzy, under "Nhắc bắt đầu mỗi ngày" | Tối đa 2 lần mỗi ngày, im lặng từ 22:00 đến 07:00. Vắng 3 ngày thì Dizzy ngủ. Không có gì rời khỏi điện thoại. |
| preview-sent | After "Xem thử" | Dizzy sẽ gửi thử sau 5 giây. Nhớ để màn hình sáng hoặc kéo thanh thông báo xuống nhé. |

## Counts


- L1: k:6
- L2: k:6
- L2z: k:6
- L3: k:6
- L4: k:6
- L5: k:6
- BM: g:6, d:6, k:6
- BMd: g:6, d:6, k:6
- BN: g:6, d:6, k:6
- BF: g:6, d:6, k:6
- BE: g:6, d:6, k:6

Total 126 notification texts, all checked by the script for length (title <= 40, body <= 110), slots and forbidden words.

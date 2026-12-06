// 3.5 Dizzy's words (spec 037, copy-bank.md): every sentence a notification can say, in ONE file.
// Vietnamese; three tones; at least six variants per situation and tone. The texts are the ones the
// project lead approved in specs/037-diji-persistent-nudges/copy-bank.md.
import 'dart:math';

import '../data/models/diji_settings.dart';

/// What a notification is about. The ladder is only used by the tone Kiên trì.
enum DijiSituation {
  ladder1,
  ladder2,
  ladder2Zero,
  ladder3,
  ladder4,
  ladder5,
  morningTasks,
  morningDone,
  noTasks,
  followUp,
  evening;

  bool get isLadder => index <= DijiSituation.ladder5.index;
}

class DijiLine {
  const DijiLine(this.title, this.body);

  final String title;
  final String body;
}

/// The numbers a sentence may name. Never a task, subject, person or reason.
class DijiSlots {
  const DijiSlots({this.streak = 0, this.tasks = 0, this.done = 0, this.left = 0, this.days = 0});

  final int streak;
  final int tasks;
  final int done;
  final int left;
  final int days;
}

class DijiCopy {
  DijiCopy._();

  /// The slots a sentence may use, in the order they are filled.
  static const Map<String, String> slotNames = {
    '{chuỗi}': 'streak',
    '{việc}': 'tasks',
    '{đã xong}': 'done',
    '{còn}': 'left',
    '{ngày}': 'days',
  };

  /// What Android shows when the phone is locked (visibility private): no number, no name.
  static const DijiLine lockedPersistent = DijiLine('Dizzy nhắn bạn một câu', 'Mở khoá để xem nhé');
  static const DijiLine lockedDaily = DijiLine('Dizzy có 1 động lực cho bạn', 'Mở khoá để xem nhé');

  // Button texts of the approved design (copy-bank.md); there is no "Để sau" button.
  static const String buttonReturn = 'Quay lại học';
  static const String buttonStudy5 = 'Về học 5 phút';
  static const String buttonBack = 'Về học';
  static const String buttonStudy2 = 'Học 2 phút';
  static const String buttonRest = 'Nghỉ có chủ đích';
  static const String buttonNeedRest = 'Mình cần nghỉ';
  static const String buttonClip = 'Xem 1 clip';
  static const String buttonFocus = 'Mở Focus';
  static const String buttonToday = 'Coi việc hôm nay';
  static const String buttonPlan = 'Mở kế hoạch';
  static const String buttonMotivation = 'Nhận động lực';

  /// Longest allowed lengths, after the slots are filled.
  static const int maxTitle = 40;
  static const int maxBody = 110;

  static List<DijiLine> variants(DijiSituation situation, DijiTone tone) {
    if (situation.isLadder) return _bank[situation]![DijiTone.persistent]!;
    return _bank[situation]![tone]!;
  }

  /// The index of a variant that is not [last]; the first time any index.
  static int nextIndex(int count, {int? last, Random? random}) {
    final rng = random ?? Random();
    if (last == null || last < 0 || last >= count || count < 2) return rng.nextInt(count);
    return (last + 1 + rng.nextInt(count - 1)) % count;
  }

  static String fill(String text, DijiSlots slots) => text
      .replaceAll('{chuỗi}', '${slots.streak}')
      .replaceAll('{việc}', '${slots.tasks}')
      .replaceAll('{đã xong}', '${slots.done}')
      .replaceAll('{còn}', '${slots.left}')
      .replaceAll('{ngày}', '${slots.days}');

  static DijiLine line(DijiSituation situation, DijiTone tone, int index, DijiSlots slots) {
    final all = variants(situation, tone);
    final raw = all[index % all.length];
    return DijiLine(fill(raw.title, slots), fill(raw.body, slots));
  }

  static final Map<DijiSituation, Map<DijiTone, List<DijiLine>>> _bank = {
    DijiSituation.ladder1: {
      DijiTone.persistent: [
        DijiLine('Dizzy thấy bạn đi lạc rồi nè', 'Quay lại chỉ cần 5 phút. Dizzy đợi ở đây.'),
        DijiLine('Ơ, bạn đi đâu thế?', 'Dizzy ngó quanh mà chưa thấy bạn. Về học 5 phút nhé?'),
        DijiLine('Dizzy gõ cửa nhẹ nhẹ nè', 'Chỉ 5 phút thôi, xong rồi muốn đi đâu cũng được.'),
        DijiLine('Bạn còn nhớ Dizzy không?', 'Dizzy vẫn đang giữ chỗ cho bạn. Quay lại nhé?'),
        DijiLine('Dizzy vẫy vây gọi bạn đây', 'Phiên Focus vẫn đang chờ. Về học 5 phút thôi nha.'),
        DijiLine('Ding dong, Dizzy đây!', 'Mới đi một lát thôi mà. Về học 5 phút nhé, Dizzy chờ.'),
      ],
    },
    DijiSituation.ladder2: {
      DijiTone.persistent: [
        DijiLine(
          'Đèn của Dizzy hơi mỏi rồi đó',
          'Chuỗi {chuỗi} ngày vẫn đang chờ. Về học 5 phút thôi.',
        ),
        DijiLine(
          'Chuỗi {chuỗi} ngày đang vẫy bạn',
          'Về học 5 phút là chuỗi đi tiếp liền. Dizzy giữ chỗ rồi.',
        ),
        DijiLine(
          'Dizzy nhắc nhỏ về chuỗi {chuỗi} ngày',
          'Một chút xíu thôi là hôm nay vẫn có tên bạn. Về học nhé?',
        ),
        DijiLine('{chuỗi} ngày rồi, giỏi quá nè', 'Thêm 5 phút nữa cho đẹp hôm nay nhé.'),
        DijiLine(
          'Đèn Dizzy sáng, chuỗi cũng sáng',
          'Chuỗi {chuỗi} ngày. Về học 5 phút để đèn sáng tiếp nha.',
        ),
        DijiLine(
          'Chuỗi {chuỗi} ngày đang đợi bạn',
          'Dizzy canh giúp rồi. Bạn về học 5 phút là xong.',
        ),
      ],
    },
    DijiSituation.ladder2Zero: {
      DijiTone.persistent: [
        DijiLine(
          'Mình bắt đầu lại nhé?',
          'Chuỗi nào cũng có ngày đầu tiên. Về học 5 phút là có ngày đầu rồi.',
        ),
        DijiLine('Dizzy đếm lại từ 1 cùng bạn', 'Bắt đầu lại có gì đâu. Về học 5 phút thôi.'),
        DijiLine('Ngày đầu tiên của chuỗi mới nè', 'Dizzy làm chứng cho bạn. Về học 5 phút nhé?'),
        DijiLine(
          'Bắt đầu lại cũng là bắt đầu',
          'Chỉ cần 5 phút hôm nay, Dizzy ghi ngày 1 cho bạn.',
        ),
        DijiLine('Dizzy không đếm chuyện cũ đâu', 'Mình bắt đầu lại từ giờ. Về học 5 phút nha.'),
        DijiLine(
          'Chuỗi mới, Dizzy đi cùng bạn',
          '5 phút đầu là khó nhất. Về học để Dizzy ghi ngày 1 nhé.',
        ),
      ],
    },
    DijiSituation.ladder3: {
      DijiTone.persistent: [
        DijiLine(
          'Dizzy không giận, chỉ chờ hơi lâu',
          'Có 1 clip ngắn hợp với bạn. Xem xong Dizzy đưa về.',
        ),
        DijiLine('Dizzy có quà nhỏ cho bạn', '1 clip ngắn thôi, xem xong là về học nhé.'),
        DijiLine(
          'Xem 1 clip rồi về nha',
          'Dizzy chọn sẵn đúng 1 clip cho bạn. Hết clip là hết, hứa luôn.',
        ),
        DijiLine(
          'Dizzy chọn 1 clip này cho bạn',
          'Xem xong Dizzy dẫn bạn về lại bài. Không có clip thứ hai đâu.',
        ),
        DijiLine(
          'Nghỉ mắt 1 clip thôi nhé',
          'Dizzy mời 1 clip ngắn. Xong là mình về học cùng nhau.',
        ),
        DijiLine('Một clip thôi, Dizzy hứa', 'Xem xong mình quay lại học. Dizzy không giận đâu.'),
      ],
    },
    DijiSituation.ladder4: {
      DijiTone.persistent: [
        DijiLine(
          'Thoả thuận nhé: học 2 phút thôi',
          'Chỉ 2 phút rồi nghỉ. Hết 2 phút bạn muốn gì Dizzy cũng chịu.',
        ),
        DijiLine(
          'Dizzy xuống nước: 2 phút thôi',
          'Hạ mức xuống thật nhỏ cho dễ bắt đầu. Học 2 phút nhé?',
        ),
        DijiLine(
          '2 phút thôi, Dizzy canh đồng hồ',
          'Hết 2 phút, bạn dừng cũng được. Dizzy không hỏi thêm.',
        ),
        DijiLine(
          'Mặc cả với Dizzy đi',
          'Bạn học 2 phút, Dizzy im lặng đến hết phiên này. Chốt kèo không?',
        ),
        DijiLine('Nhỏ xíu thôi: 2 phút', 'Mở bài ra, đọc đúng 2 phút. Làm được là bạn có đà rồi.'),
        DijiLine(
          'Dizzy hạ mức xuống thấp rồi nè',
          'Chỉ cần 2 phút để bắt đầu. Bước qua mức này là xong.',
        ),
      ],
    },
    DijiSituation.ladder5: {
      DijiTone.persistent: [
        DijiLine(
          'Dizzy đi ngủ đây, mai gặp lại',
          'Hôm nay Dizzy không nhắc nữa. Cần thì mở Focus bất cứ lúc nào.',
        ),
        DijiLine(
          'Dizzy ngáp một cái rồi',
          'Đèn tắt nhé, Dizzy nghỉ hôm nay. Muốn học thì mở Focus.',
        ),
        DijiLine('Chúc ngủ ngon từ Dizzy', 'Dizzy hết nhắc hôm nay rồi. Bạn cần thì Focus vẫn mở.'),
        DijiLine('Đèn của Dizzy tắt rồi', 'Hôm nay Dizzy nghỉ. Mai Dizzy lại sáng cùng bạn.'),
        DijiLine('Dizzy hạ màn đây', 'Hôm nay thế là đủ rồi. Khi nào sẵn sàng thì mở Focus nhé.'),
        DijiLine(
          'Zzz… Dizzy ngủ đây',
          'Không nhắc thêm nữa. Cần Dizzy thì mở Focus, Dizzy dậy liền.',
        ),
      ],
    },
    DijiSituation.morningTasks: {
      DijiTone.gentle: [
        DijiLine(
          'Dizzy có 1 động lực cho bạn hôm nay',
          'Hôm nay bạn có {việc} việc. Mình mở ra xem thử nhé.',
        ),
        DijiLine(
          'Dizzy rủ bạn bắt đầu nè',
          'Hôm nay có {việc} việc đang đợi. Bắt đầu nhỏ thôi là được.',
        ),
        DijiLine(
          'Một ngày mới nhẹ nhàng nhé',
          'Bạn có {việc} việc hôm nay. Mình bắt đầu từ việc nhỏ nhất nhé.',
        ),
        DijiLine(
          'Dizzy ghé qua chào bạn',
          'Hôm nay có {việc} việc. Mở xem một chút cho đỡ lo nhé.',
        ),
        DijiLine('Dizzy đang nghĩ đến bạn', 'Có {việc} việc cho hôm nay. Bắt đầu từ từ cũng được.'),
        DijiLine(
          'Có Dizzy đi cùng hôm nay',
          'Hôm nay bạn có {việc} việc. Mình làm từng việc một nhé.',
        ),
      ],
      DijiTone.direct: [
        DijiLine('Hôm nay có {việc} việc', 'Chọn 1 việc, làm 5 phút. Dizzy chờ bạn tick.'),
        DijiLine('Dizzy gọi bạn nè', '{việc} việc đang chờ. Bắt đầu từ việc dễ nhất.'),
        DijiLine('Bắt đầu thôi nào', 'Hôm nay có {việc} việc. Mở danh sách, làm việc đầu tiên.'),
        DijiLine('Việc hôm nay đang chờ bạn', 'Mở danh sách ra và làm việc nhỏ nhất trước.'),
        DijiLine(
          'Dizzy gọi đây, đến giờ rồi',
          'Hôm nay có {việc} việc. Làm 1 việc rồi tick, thế thôi.',
        ),
        DijiLine('Vào việc nhé', 'Có {việc} việc hôm nay. Bắt đầu từ việc nhẹ nhất, làm liền.'),
      ],
      DijiTone.persistent: [
        DijiLine(
          'Dizzy có 1 động lực cho bạn hôm nay',
          'Hôm nay có {việc} việc, chưa tick việc nào. Mở xem thử, Dizzy hứa không cắn.',
        ),
        DijiLine(
          'Dizzy ló đầu lên chào nè',
          'Có {việc} việc đang chờ. Mở ra liếc một cái thôi cũng được.',
        ),
        DijiLine(
          'Đèn Dizzy sáng rồi, bạn đâu?',
          'Hôm nay có {việc} việc. Tick việc đầu tiên cho đèn Dizzy sáng nhé.',
        ),
        DijiLine(
          'Báo cáo: có {việc} việc cần bạn',
          'Dizzy đã kiểm tra, việc nào cũng làm được. Mở xem nhé.',
        ),
        DijiLine(
          'Ting ting, đến giờ khởi động',
          '{việc} việc đang xếp hàng. Bạn chỉ cần bắt đầu việc đầu.',
        ),
        DijiLine(
          'Dizzy canh sẵn ở đây nè',
          'Hôm nay có {việc} việc. Mở danh sách, Dizzy cổ vũ bạn.',
        ),
      ],
    },
    DijiSituation.morningDone: {
      DijiTone.gentle: [
        DijiLine(
          'Bạn đã xong {đã xong} việc rồi',
          'Còn lại không nhiều đâu. Mở xem việc tiếp theo nhé.',
        ),
        DijiLine(
          'Dizzy thấy bạn đã bắt đầu',
          'Xong {đã xong} trên {việc} việc rồi. Làm thêm 1 việc nữa nhé?',
        ),
        DijiLine('Khởi đầu tốt lắm', '{đã xong} trên {việc} việc đã tick. Mình đi tiếp từ từ nhé.'),
        DijiLine('Dizzy vui lắm nè', 'Bạn xong {đã xong} việc rồi. Còn một ít thôi, mở xem nhé.'),
        DijiLine(
          'Bạn đang làm tốt đó',
          'Đã xong {đã xong} trên {việc} việc. Việc tiếp theo cũng nhẹ thôi.',
        ),
        DijiLine(
          'Có bạn là Dizzy yên tâm',
          'Xong {đã xong}/{việc} việc rồi. Mở xem việc kế tiếp nhé.',
        ),
      ],
      DijiTone.direct: [
        DijiLine('Xong {đã xong}/{việc} rồi', 'Làm tiếp 1 việc nữa. Mở danh sách và tick.'),
        DijiLine('Đang đà tốt, làm tiếp', 'Xong {đã xong} trên {việc} việc. Chọn việc tiếp theo.'),
        DijiLine('Đã tick {đã xong} việc', 'Còn lại làm nốt cho gọn. Mở danh sách nhé.'),
        DijiLine('Đi tiếp thôi', '{đã xong}/{việc} việc xong. Làm việc kế tiếp, 5 phút thôi.'),
        DijiLine('Dizzy ghi nhận {đã xong} việc', 'Giờ làm thêm 1 việc nữa. Mở danh sách ra.'),
        DijiLine('Làm tiếp nhé', 'Hôm nay xong {đã xong} trên {việc} việc. Chọn 1 việc làm tiếp.'),
      ],
      DijiTone.persistent: [
        DijiLine(
          'Dizzy vỗ vây {đã xong} lần rồi!',
          'Xong {đã xong} trên {việc} việc. Làm thêm 1 việc, Dizzy vỗ vây tiếp!',
        ),
        DijiLine(
          'Đà đang tốt, đừng phanh nhé',
          'Xong {đã xong}/{việc} việc. Dizzy muốn thấy thêm 1 việc được tick.',
        ),
        DijiLine(
          'Dizzy khoe: bạn xong {đã xong} việc',
          'Khoe xong rồi, giờ mình làm việc kế tiếp nhé?',
        ),
        DijiLine('Còn một ít nữa thôi nè', 'Xong {đã xong} trên {việc} việc. Mở xem, Dizzy cổ vũ.'),
        DijiLine(
          'Đèn Dizzy sáng thêm rồi',
          'Bạn xong {đã xong} việc. Thêm 1 việc nữa cho đèn sáng hơn.',
        ),
        DijiLine(
          'Bạn chạy trước Dizzy rồi đó',
          'Xong {đã xong} trên {việc} việc. Dizzy chạy theo, mở danh sách nào.',
        ),
      ],
    },
    DijiSituation.noTasks: {
      DijiTone.gentle: [
        DijiLine('Hôm nay chưa có việc nào', 'Thêm 1 việc nhỏ cho hôm nay nhé, làm xong thì tick.'),
        DijiLine('Dizzy gợi ý nhẹ một chút', 'Hôm nay còn trống. Thử thêm 1 việc nhỏ xíu nhé?'),
        DijiLine(
          'Một việc nhỏ là đủ rồi',
          'Hôm nay chưa có việc nào. Mở kế hoạch thêm 1 việc nhé.',
        ),
        DijiLine('Chào bạn, hôm nay còn trống', 'Thêm 1 việc nhỏ để Dizzy cùng bạn bắt đầu nhé.'),
        DijiLine('Dizzy ghé xem kế hoạch', 'Chưa có việc cho hôm nay. Thêm 1 việc nhẹ nhàng thôi.'),
        DijiLine('Hôm nay mình bắt đầu từ đâu nhỉ?', 'Thêm 1 việc nhỏ, làm xong thì tick nhé.'),
      ],
      DijiTone.direct: [
        DijiLine('Chưa có việc nào hôm nay', 'Thêm 1 việc nhỏ, làm xong thì tick.'),
        DijiLine('Kế hoạch hôm nay đang trống', 'Mở kế hoạch, thêm 1 việc. Làm 5 phút là đủ.'),
        DijiLine('Thêm việc đi nào', 'Hôm nay chưa có gì. Chọn 1 việc nhỏ và ghi vào.'),
        DijiLine('Hôm nay trống, thêm 1 việc', 'Chỉ cần 1 việc nhỏ. Mở kế hoạch thêm vào.'),
        DijiLine('Chưa có việc, thêm 1 việc', 'Dizzy gợi ý luôn: việc nhỏ nhất bạn nghĩ ra.'),
        DijiLine('Bắt đầu bằng 1 việc', 'Hôm nay chưa có việc. Thêm 1 việc, làm xong thì tick.'),
      ],
      DijiTone.persistent: [
        DijiLine(
          'Chưa có việc nào, Dizzy gợi ý luôn',
          'Thêm 1 việc nhỏ, làm xong thì tick nhé. Dizzy chờ ở đây.',
        ),
        DijiLine(
          'Kế hoạch trống trơn nè',
          'Thêm 1 việc nhỏ là có chỗ bắt đầu liền. Mở kế hoạch nhé.',
        ),
        DijiLine(
          'Dizzy tìm mãi chưa thấy việc nào',
          'Bạn thêm giúp 1 việc nhỏ nhé. Dizzy tick cùng.',
        ),
        DijiLine('Trang trống, đèn Dizzy cũng tối', 'Thêm 1 việc nhỏ cho đèn sáng lên nào.'),
        DijiLine(
          'Ê, kế hoạch hôm nay hơi vắng',
          'Thêm 1 việc xíu xiu thôi, làm xong Dizzy vỗ vây.',
        ),
        DijiLine(
          'Dizzy xin 1 việc nhỏ nhé',
          'Hôm nay chưa có việc. Ghi 1 việc vào, mình bắt đầu từ đó.',
        ),
      ],
    },
    DijiSituation.followUp: {
      DijiTone.gentle: [
        DijiLine('Dizzy vẫn ở đây nè', 'Còn {còn} việc chưa tick. Chọn 1 việc nhỏ thôi cũng được.'),
        DijiLine(
          'Dizzy hỏi thăm một chút',
          'Bạn ổn không? Còn {còn} việc, mình bắt đầu từ việc nhỏ nhất nhé.',
        ),
        DijiLine(
          'Chưa muộn đâu bạn ơi',
          'Còn {còn} việc chưa tick. Một việc nhỏ cũng là bắt đầu rồi.',
        ),
        DijiLine(
          'Dizzy ở bên bạn nè',
          'Còn {còn} việc đang chờ. Mở danh sách khi nào bạn sẵn sàng nhé.',
        ),
        DijiLine('Dizzy nhắc nhẹ một lần nữa', 'Còn {còn} việc chưa tick. Chọn việc dễ nhất nhé.'),
        DijiLine('Mình thử lại một chút nhé', 'Còn {còn} việc. Chỉ cần 5 phút cho việc đầu tiên.'),
      ],
      DijiTone.direct: [
        DijiLine('Chưa tick việc nào', 'Còn {còn} việc. Chọn 1 việc, làm 5 phút.'),
        DijiLine('Một tiếng rồi đó', 'Còn {còn} việc chưa tick. Mở danh sách, làm việc đầu.'),
        DijiLine('Dizzy nhắc lần hai', 'Còn {còn} việc. Chọn việc nhỏ nhất và bắt đầu.'),
        DijiLine('Đến lúc làm 1 việc rồi', 'Còn {còn} việc chưa tick. 5 phút thôi, Dizzy chờ.'),
        DijiLine('Vào việc thôi', 'Còn {còn} việc đang chờ. Mở danh sách, chọn 1 việc.'),
        DijiLine('Còn {còn} việc chưa tick', 'Chọn 1 việc nhỏ, bắt đầu ngay bây giờ nhé.'),
      ],
      DijiTone.persistent: [
        DijiLine(
          'Dizzy lại ló đầu ra nè',
          'Còn {còn} việc chưa tick. Chọn 1 việc nhỏ thôi cũng được.',
        ),
        DijiLine(
          'Dizzy ngồi chờ cả tiếng rồi',
          'Còn {còn} việc chưa tick. Một việc nhỏ thôi cũng được.',
        ),
        DijiLine('Ting ting, Dizzy lại đây', 'Còn {còn} việc. Tick 1 việc, Dizzy im liền.'),
        DijiLine(
          'Đèn Dizzy nhấp nháy rồi nè',
          'Còn {còn} việc chưa tick. Mở danh sách cho đèn dịu lại.',
        ),
        DijiLine(
          'Dizzy bơi qua hỏi thăm',
          'Bạn chọn 1 trong {còn} việc còn lại nhé. Việc nhỏ nhất cũng được.',
        ),
        DijiLine('Dizzy đếm được 1 tiếng rồi', 'Còn {còn} việc chưa tick. Bắt đầu 1 việc nhỏ nhé.'),
      ],
    },
    DijiSituation.evening: {
      DijiTone.gentle: [
        DijiLine(
          'Còn {ngày} ngày đến mục tiêu kỳ này',
          'Hôm nay xong {đã xong} trên {việc} việc. Thêm 1 việc nhẹ là đủ rồi.',
        ),
        DijiLine(
          'Dizzy nhớ mục tiêu của bạn',
          'Còn {ngày} ngày nữa. Tối nay làm thêm 1 việc nhỏ nhé.',
        ),
        DijiLine(
          'Buổi tối nhẹ nhàng nè',
          'Hôm nay xong {đã xong}/{việc} việc. Còn {ngày} ngày, mình đi từng bước.',
        ),
        DijiLine(
          'Mục tiêu kỳ này đang đến gần',
          'Còn {ngày} ngày. Một việc nhỏ tối nay cũng giúp ích.',
        ),
        DijiLine(
          'Dizzy ghé hỏi thăm buổi tối',
          'Còn {ngày} ngày đến mục tiêu. Làm thêm 1 việc rồi nghỉ nhé.',
        ),
        DijiLine(
          'Gần tới rồi, đi từ từ thôi',
          'Còn {ngày} ngày. Hôm nay xong {đã xong} việc, thêm 1 việc nữa là đẹp.',
        ),
      ],
      DijiTone.direct: [
        DijiLine(
          'Còn {ngày} ngày đến mục tiêu',
          'Hôm nay xong {đã xong}/{việc} việc. Làm thêm 1 việc.',
        ),
        DijiLine(
          'Tối nay làm thêm 1 việc',
          'Còn {ngày} ngày tới mục tiêu. Mở kế hoạch, chọn việc.',
        ),
        DijiLine(
          '{ngày} ngày nữa là tới mốc',
          'Xong {đã xong} trên {việc} việc hôm nay. Thêm 1 việc nhé.',
        ),
        DijiLine(
          'Mục tiêu còn {ngày} ngày',
          'Hôm nay còn {còn} việc. Mở kế hoạch, làm thêm 1 việc.',
        ),
        DijiLine('Gần mốc rồi, vào việc', 'Còn {ngày} ngày. Làm 1 việc nữa rồi nghỉ.'),
        DijiLine(
          'Chốt ngày hôm nay nào',
          'Xong {đã xong}/{việc} việc. Còn {ngày} ngày đến mục tiêu, thêm 1 việc.',
        ),
      ],
      DijiTone.persistent: [
        DijiLine(
          'Còn {ngày} ngày đến mục tiêu kỳ này',
          'Hôm nay xong {đã xong} trên {việc} việc. Thêm 1 việc là đủ một ngày đẹp.',
        ),
        DijiLine(
          'Dizzy đếm ngược: còn {ngày} ngày',
          'Hôm nay xong {đã xong}/{việc} việc. Thêm 1 việc, Dizzy vỗ vây.',
        ),
        DijiLine('Mốc kỳ này đang vẫy tay chào', 'Còn {ngày} ngày. Tối nay thêm 1 việc nhỏ nhé?'),
        DijiLine(
          'Dizzy ngửi thấy mục tiêu gần rồi',
          'Còn {ngày} ngày. Xong thêm 1 việc là Dizzy ngủ ngon.',
        ),
        DijiLine(
          'Buổi tối, Dizzy thức đợi bạn',
          'Còn {ngày} ngày tới mục tiêu. Làm thêm 1 việc rồi nghỉ nhé.',
        ),
        DijiLine(
          'Còn {ngày} ngày, bơi tiếp nào',
          'Hôm nay xong {đã xong} trên {việc} việc. Thêm 1 việc nữa nhé.',
        ),
      ],
    },
  };
}

// 3.5 Dizzy on the web (spec 038): the seven expressions and four accessories of the boards
// WebExpr and WebShop. Names and labels are Vietnamese because screen readers read them.

/// How Dizzy looks. Never a score: the anger level only shows how long the student was away.
enum DizzyExpression {
  calm('Bình thường', 'bình thường'),
  surprised('Ngạc nhiên', 'ngạc nhiên'),
  annoyed('Nhíu mày', 'nhíu mày'),
  angry('Giận', 'giận'),
  sad('Năn nỉ', 'năn nỉ'),
  cheer('Mừng', 'mừng'),
  sleep('Ngủ', 'ngủ');

  const DizzyExpression(this.title, this.state);

  /// Name shown under the picture.
  final String title;

  /// Used in the screen-reader sentence "Dizzy, cá đèn lồng, đang …".
  final String state;
}

/// Items Dizzy can wear. The graduation cap is a group reward and is never sold (spec FR-014).
enum DizzyAccessory {
  headphones('tai nghe'),
  glasses('kính tròn'),
  bow('nơ cổ'),
  cap('mũ cử nhân');

  const DizzyAccessory(this.label);

  final String label;
}

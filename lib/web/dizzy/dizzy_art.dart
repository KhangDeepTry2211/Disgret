// 3.5 Dizzy art (spec 038): the drawing of design/redesign-2026-12 (dizzy-animation-reference),
// ported to SVG strings in a 130 x 130 box and split into layers so Flutter can move each layer with
// Transform and Opacity only. Colours here are the mascot's own drawing, not UI tokens.
import 'dizzy_expression.dart';

/// One SVG string per moving layer. Every layer shares the same viewBox, so they stack exactly.
class DizzyArt {
  DizzyArt._();

  static const String _navy = '#0A1A4A';
  static const String _body = '#6879EC';

  static String _svg(String inner) =>
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 130 130">$inner</svg>';

  static String _hi(num x, num y, [num r = 2.1]) => '<circle cx="$x" cy="$y" r="$r" fill="#fff"/>';

  static ({String color, double opacity, double glow}) _orb(DizzyExpression e) => switch (e) {
    DizzyExpression.sleep => (color: '#E8D9A8', opacity: .55, glow: .2),
    DizzyExpression.cheer => (color: '#FFE08A', opacity: 1, glow: .8),
    _ => (color: '#FFD166', opacity: 1, glow: .8),
  };

  /// The soft light round the lantern.
  static String glow(DizzyExpression e) => _svg(
    '<defs><radialGradient id="g"><stop offset="0" stop-color="#FFD166" '
    'stop-opacity="${_orb(e).glow}"/><stop offset="1" stop-color="#FFD166" stop-opacity="0"/>'
    '</radialGradient></defs><circle cx="86" cy="24" r="32" fill="url(#g)"/>',
  );

  /// Stem and lantern; swings around (64, 46).
  static String lamp(DizzyExpression e) {
    final orb = _orb(e);
    return _svg(
      '<path d="M64 46 C62 26 72 18 86 22" stroke="#3B4FC4" stroke-width="4.6" fill="none" '
      'stroke-linecap="round"/><circle cx="86" cy="23" r="9.5" fill="${orb.color}" '
      'opacity="${orb.opacity}"/><circle cx="83" cy="20" r="3" fill="#fff" opacity=".7"/>',
    );
  }

  /// Wags around (36, 78).
  static String tail() =>
      _svg('<path d="M20 86 C5 82 1 66 12 58 C15 70 25 76 36 78 Z" fill="#3B4FC4"/>');

  /// Body, belly and cheeks; the cheeks redden when Dizzy is annoyed or angry.
  static String body(DizzyExpression e) {
    final cheek = (e == DizzyExpression.annoyed || e == DizzyExpression.angry)
        ? '#FF5C6C'
        : '#FF8FA3';
    final opacity = e == DizzyExpression.angry ? .6 : (e == DizzyExpression.annoyed ? .5 : .4);
    return _svg(
      '<defs><linearGradient id="b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" '
      'stop-color="#7F90FA"/><stop offset="1" stop-color="#3B4FC4"/></linearGradient></defs>'
      '<ellipse cx="65" cy="80" rx="50" ry="38" fill="url(#b)"/>'
      '<ellipse cx="65" cy="97" rx="34" ry="17" fill="#DCE2FF"/>'
      '<ellipse cx="34" cy="86" rx="7" ry="4.5" fill="$cheek" opacity="$opacity"/>'
      '<ellipse cx="96" cy="86" rx="7" ry="4.5" fill="$cheek" opacity="$opacity"/>',
    );
  }

  /// Eyes; this layer blinks (scaleY around (65, 70)), except when cheering or asleep.
  static String eyes(DizzyExpression e) => _svg(switch (e) {
    DizzyExpression.calm =>
      '<circle cx="49" cy="70" r="6.4" fill="$_navy"/><circle cx="81" cy="70" r="6.4" '
          'fill="$_navy"/>${_hi(51, 67.6)}${_hi(83, 67.6)}',
    DizzyExpression.surprised =>
      '<circle cx="49" cy="69" r="8.6" fill="#fff"/><circle cx="81" cy="69" r="8.6" fill="#fff"/>'
          '<circle cx="49" cy="70" r="3.8" fill="$_navy"/><circle cx="81" cy="70" r="3.8" '
          'fill="$_navy"/>',
    DizzyExpression.annoyed =>
      '<circle cx="49" cy="71" r="8" fill="#fff"/><circle cx="81" cy="71" r="8" fill="#fff"/>'
          '<circle cx="50" cy="73" r="4" fill="$_navy"/><circle cx="80" cy="73" r="4" '
          'fill="$_navy"/><path d="M40 71 a9 9 0 0 1 18 0 z" fill="$_body"/>'
          '<path d="M72 71 a9 9 0 0 1 18 0 z" fill="$_body"/><path d="M39.5 71 h19 M71.5 71 h19" '
          'stroke="$_navy" stroke-width="2.6" stroke-linecap="round"/>',
    DizzyExpression.angry =>
      '<circle cx="49" cy="70" r="8.4" fill="#fff"/><circle cx="81" cy="70" r="8.4" fill="#fff"/>'
          '<circle cx="51" cy="72" r="4.4" fill="$_navy"/><circle cx="79" cy="72" r="4.4" '
          'fill="$_navy"/>',
    DizzyExpression.sad =>
      '<circle cx="49" cy="70" r="8" fill="$_navy"/><circle cx="81" cy="70" r="8" fill="$_navy"/>'
          '${_hi(52, 66.5, 3.2)}${_hi(84, 66.5, 3.2)}${_hi(46, 73.5, 1.5)}${_hi(78, 73.5, 1.5)}',
    DizzyExpression.cheer =>
      '<path d="M42 71 q7-9 14 0" stroke="$_navy" stroke-width="3.6" fill="none" '
          'stroke-linecap="round"/><path d="M74 71 q7-9 14 0" stroke="$_navy" stroke-width="3.6" '
          'fill="none" stroke-linecap="round"/>',
    DizzyExpression.sleep =>
      '<path d="M42 70 q7 7 14 0" stroke="$_navy" stroke-width="3.4" fill="none" '
          'stroke-linecap="round"/><path d="M74 70 q7 7 14 0" stroke="$_navy" stroke-width="3.4" '
          'fill="none" stroke-linecap="round"/>',
  });

  /// Eyes do not blink when the lids are already drawn.
  static bool blinks(DizzyExpression e) => e != DizzyExpression.cheer && e != DizzyExpression.sleep;

  static String _brow(String a, String b) =>
      '<path d="$a" stroke="$_navy" stroke-width="4.6" fill="none" stroke-linecap="round"/>'
      '<path d="$b" stroke="$_navy" stroke-width="4.6" fill="none" stroke-linecap="round"/>';

  /// Brows and mouth; still.
  static String face(DizzyExpression e) {
    final brows = switch (e) {
      DizzyExpression.surprised => _brow('M40 54 q9-7 18 0', 'M72 54 q9-7 18 0'),
      DizzyExpression.annoyed => _brow('M39 61 L58 63', 'M91 61 L72 63'),
      DizzyExpression.angry => _brow('M34 54 L58 65', 'M96 54 L72 65'),
      DizzyExpression.sad => _brow('M37 63 L57 56', 'M93 63 L73 56'),
      _ => '',
    };
    final mouth = switch (e) {
      DizzyExpression.calm =>
        '<path d="M57 84 q8 7 16 0" stroke="$_navy" stroke-width="3.2" fill="none" '
            'stroke-linecap="round"/>',
      DizzyExpression.surprised => '<ellipse cx="65" cy="88" rx="4.4" ry="5.4" fill="$_navy"/>',
      DizzyExpression.annoyed =>
        '<path d="M55 89 q5 -3.5 10 0 t10 0" stroke="$_navy" stroke-width="3.2" fill="none" '
            'stroke-linecap="round"/>',
      DizzyExpression.angry =>
        '<path d="M52 92 q13 -12 26 0 z" fill="$_navy"/><path d="M58 90.5 l3 3 3 -3 M66 90.5 '
            'l3 3 3 -3" stroke="#fff" stroke-width="1.8" fill="none" stroke-linejoin="round"/>',
      DizzyExpression.sad =>
        '<path d="M57 91 q8 -7 16 0" stroke="$_navy" stroke-width="3.2" fill="none" '
            'stroke-linecap="round"/>',
      DizzyExpression.cheer =>
        '<path d="M55 82 q10 15 20 0z" fill="$_navy"/><path d="M60 88 q5 4.5 10 0" '
            'fill="#FF8FA3"/>',
      DizzyExpression.sleep =>
        '<path d="M59 87 h12" stroke="$_navy" stroke-width="3.2" stroke-linecap="round"/>',
    };
    return _svg('$brows$mouth');
  }

  /// Three short lines beside the eyes (surprised); still.
  static String surpriseLines() => _svg(
    '<path d="M108 54 l8-4M110 64 l10 0M108 74 l8 4" stroke="#FFC233" stroke-width="3" '
    'stroke-linecap="round"/>',
  );

  /// Sweat drop of the annoyed face; falls.
  static String drop() => _svg('<path d="M104 46 q-6 9 0 13 q6 -4 0 -13z" fill="#8FD8FF"/>');

  /// The red anger mark; pulses.
  static String angerMark() => _svg(
    '<path d="M97 36 q7 0 7 7 M113 36 q-7 0 -7 7 M97 52 q7 0 7 -7 M113 52 q-7 0 -7 -7" '
    'stroke="#E5484D" stroke-width="3.6" fill="none" stroke-linecap="round"/>',
  );

  /// One puff of steam; [index] 0 to 2 picks its place and size.
  static String steam(int index) {
    const puffs = [(28, 46, 5), (40, 38, 4), (22, 36, 3.4)];
    final (x, y, r) = puffs[index];
    return _svg('<circle cx="$x" cy="$y" r="$r" fill="#fff"/>');
  }

  /// Tear of the pleading face; falls.
  static String tear() => _svg('<path d="M38 80 q-5 8 0 11 q5 -3 0 -11z" fill="#8FD8FF"/>');

  /// Sparkle of the cheerful face; [second] is the small one on the left.
  static String sparkle({required bool second}) => _svg(
    second
        ? '<path d="M14 40 l2 5 5 2 -5 2 -2 5 -2-5 -5-2 5-2z" fill="#FFE27A"/>'
        : '<path d="M112 52 l3 8 8 3 -8 3 -3 8 -3-8 -8-3 8-3z" fill="#FFE27A"/>',
  );

  /// The light edge of the cap on dark backgrounds, where its navy would sink in.
  static const String capRim = '#BFD0FF';

  static String _rim(bool on) => on ? ' stroke="$capRim" stroke-width="1.8"' : '';

  /// Extra layer for an accessory, drawn above everything else.
  static String accessory(DizzyAccessory a, {bool dark = false}) => _svg(switch (a) {
    DizzyAccessory.headphones =>
      '<path d="M24 74 C22 30 108 30 106 74" stroke="$_navy" stroke-width="5" fill="none" '
          'stroke-linecap="round"/><rect x="11" y="62" width="15" height="26" rx="7.5" '
          'fill="#4CC9F0"/><rect x="104" y="62" width="15" height="26" rx="7.5" fill="#4CC9F0"/>',
    DizzyAccessory.glasses =>
      '<circle cx="49" cy="70" r="12" fill="#FFFFFF" fill-opacity=".28" stroke="$_navy" '
          'stroke-width="3"/><circle cx="81" cy="70" r="12" fill="#FFFFFF" fill-opacity=".28" '
          'stroke="$_navy" stroke-width="3"/><path d="M61 70 h8" stroke="$_navy" '
          'stroke-width="3"/>',
    DizzyAccessory.bow =>
      '<path d="M65 113 L48 104 L48 122 Z M65 113 L82 104 L82 122 Z" fill="#E5484D"/>'
          '<circle cx="65" cy="113" r="5" fill="#B83238"/>',
    DizzyAccessory.cap =>
      '<path d="M50 52 v9 q15 7 30 0 v-9" fill="#2B3F9A"${_rim(dark)}/>'
          '<path d="M34 44 L65 31 L96 44 L65 57z" fill="#1B2A6B"${_rim(dark)}/>'
          '<path d="M92 46 v14" stroke="#FFC83D" stroke-width="2.4"/>'
          '<circle cx="92" cy="62" r="2.6" fill="#FFC83D"/>',
  });
}

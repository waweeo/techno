import 'package:acidease/logic/lito_mood.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final faces = [for (var l = 0; l < 5; l++) LitoFace.forLevel(l)];

  test('the mouth goes from a grin at Calm to a frown at Severe', () {
    for (var l = 1; l < 5; l++) {
      expect(faces[l].smile, lessThan(faces[l - 1].smile), reason: 'level $l');
    }
    expect(faces[0].smile, greaterThan(0.8));
    expect(faces[4].smile, lessThan(-0.6));
    expect(faces[0].openMouth, greaterThan(0.5)); // only Calm laughs with an open mouth
    expect(faces[1].openMouth, 0);
  });

  test('extras appear only where they belong', () {
    expect([for (final f in faces) f.sparkles > 0], [true, false, false, false, false]);
    expect([for (final f in faces) f.brows > 0], [false, false, true, true, true]);
    expect([for (final f in faces) f.sweat > 0], [false, false, false, true, true]);
    expect([for (final f in faces) f.tears > 0], [false, false, false, false, true]);
  });

  test('faces blend smoothly between levels', () {
    final mid = LitoFace.lerp(faces[1], faces[2], 0.5);
    expect(mid.smile, closeTo((faces[1].smile + faces[2].smile) / 2, 1e-9));
    expect(mid.brows, closeTo(faces[2].brows / 2, 1e-9));
    expect(LitoFace.lerp(faces[3], faces[4], 1).tears, faces[4].tears);
  });

  test('each level has its own motion', () {
    expect({for (var l = 0; l < 5; l++) LitoFace.motionFor(l)}.length, 5);
    expect(LitoFace.motionFor(0), LitoMotion.hop);
    expect(LitoFace.motionFor(4), LitoMotion.shake);
  });

  group('litoLine', () {
    test('every level has at least two lines and taps cycle through them', () {
      for (var l = 0; l < 5; l++) {
        final a = litoLine(l, 0, dinnerBy: '8:30 PM');
        final b = litoLine(l, 1, dinnerBy: '8:30 PM');
        expect(a, isNotEmpty);
        expect(b, isNot(a), reason: 'level $l');
        expect(litoLine(l, litoLineCount(l), dinnerBy: '8:30 PM'), a); // wraps around
      }
    });

    test('Severe points to a doctor; Mild uses the dinner time', () {
      final severe = [for (var i = 0; i < litoLineCount(4); i++) litoLine(4, i, dinnerBy: '8:30 PM')].join(' ');
      expect(severe.toLowerCase(), contains('doctor'));
      final mild = [for (var i = 0; i < litoLineCount(1); i++) litoLine(1, i, dinnerBy: '8:30 PM')].join(' ');
      expect(mild, contains('8:30 PM'));
    });

    test('Lito never names a medicine or a condition', () {
      const banned = ['antacid', 'omeprazole', 'gaviscon', 'ppi', 'gerd', 'ulcer', 'cancer', 'medicine', 'pill'];
      for (var l = 0; l < 5; l++) {
        for (var i = 0; i < litoLineCount(l); i++) {
          final s = litoLine(l, i, dinnerBy: '8:30 PM').toLowerCase();
          for (final w in banned) {
            expect(RegExp('\b$w\b').hasMatch(s), isFalse, reason: '"$s" names $w');
          }
        }
      }
    });
  });

  test('levelMeaning explains each level in plain words', () {
    expect(
      [for (var l = 0; l < 5; l++) levelMeaning(l).split(':').first],
      ['Calm', 'Mild', 'Medium', 'Strong', 'Severe'],
    );
    expect(levelMeaning(4).toLowerCase(), contains('doctor'));
  });
}

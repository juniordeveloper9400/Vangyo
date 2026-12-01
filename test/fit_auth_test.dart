import 'package:flutter_test/flutter_test.dart';
import 'package:vangyo/data/auth.dart';
import 'package:vangyo/data/fit.dart';
import 'package:vangyo/data/products.dart';
import 'package:vangyo/data/store.dart';

void main() {
  group('fit', () {
    test('a typical body gets a sensible size for every dress', () {
      final b = BodyEstimate.from(162, 56);
      expect(b.bmi, closeTo(21.3, 0.1));
      expect(b.bust, inInclusiveRange(80, 96));
      expect(b.waist, inInclusiveRange(60, 78));
      expect(b.hip, inInclusiveRange(86, 102));
      for (final p in kProducts) {
        final s = recommendSize(p, b);
        expect(p.sizes, contains(s), reason: p.id);
        // The size we recommend is never tight.
        expect(evaluateFit(p, s, b).comfortable, isTrue, reason: p.id);
      }
    });

    test('a bigger body gets a bigger size, and a tight warning when too small', () {
      final small = BodyEstimate.from(158, 48);
      final big = BodyEstimate.from(165, 82);
      final dress = kProducts.firstWhere((p) => p.id == 'onyx-bodycon');
      final sizes = dress.sizes;
      expect(
        sizes.indexOf(recommendSize(dress, big)),
        greaterThan(sizes.indexOf(recommendSize(dress, small))),
      );
      final r = evaluateFit(dress, sizes.first, big);
      expect(r.comfortable, isFalse);
      expect(r.headline, contains('tight'));
    });

    test('the hem falls where the dress length says', () {
      final tall = hemOf(kProducts.firstWhere((p) => p.type == DressType.mini), BodyEstimate.from(178, 60));
      final short = hemOf(kProducts.firstWhere((p) => p.type == DressType.mini), BodyEstimate.from(150, 50));
      // The same mini dress is higher on a taller wearer.
      expect(tall.heightCm / 178, greaterThan(short.heightCm / 150));
      expect(tall.description, isNotEmpty);
    });

    test('estimates are clamped, so silly numbers cannot break anything', () {
      final b = BodyEstimate.from(1000, 1);
      expect(b.height, 210);
      expect(b.weight, 30);
      expect(b.bust.isFinite && b.waist.isFinite && b.hip.isFinite, isTrue);
    });
  });

  group('auth', () {
    test('create an account, sign out, sign in again; the profile stays', () {
      final store = MemoryStore();
      final a = AuthModel(store);
      expect(a.signedIn, isFalse);
      expect(
        a.signUp(name: 'Asha K', email: ' Asha@Example.com ', password: 'secret1'),
        isNull,
      );
      expect(a.signedIn, isTrue);
      expect(a.user!.name, 'Asha K');
      expect(a.user!.email, 'asha@example.com');

      a.saveProfile(const Profile(heightCm: 160, weightKg: 55));
      a.signOut();
      expect(a.signedIn, isFalse);
      expect(a.signIn(email: 'asha@example.com', password: 'wrong'), isNotNull);
      expect(a.signedIn, isFalse);
      expect(a.signIn(email: 'ASHA@example.com', password: 'secret1'), isNull);
      expect(a.profile.heightCm, 160);
      expect(a.profile.hasBody, isTrue);
    });

    test('it survives a restart, and the password is not stored as typed', () {
      final store = MemoryStore();
      AuthModel(store).signUp(name: 'Mina', email: 'm@x.in', password: 'hunter22');
      final stored = store.read('vangyo.accounts')!;
      expect(stored.contains('hunter22'), isFalse);

      final again = AuthModel(store); // a new visit
      expect(again.signedIn, isTrue);
      expect(again.user!.name, 'Mina');
    });

    test('it says what is wrong', () {
      final a = AuthModel(MemoryStore());
      expect(a.signUp(name: '', email: 'a@b.co', password: 'abcdef'), isNotNull);
      expect(a.signUp(name: 'A', email: 'nope', password: 'abcdef'), isNotNull);
      expect(a.signUp(name: 'A', email: 'a@b.co', password: '123'), isNotNull);
      expect(a.signUp(name: 'A', email: 'a@b.co', password: 'abcdef'), isNull);
      a.signOut();
      expect(
        a.signUp(name: 'B', email: 'a@b.co', password: 'abcdef'),
        contains('already'),
      );
    });

    test('a new member is asked for her size once, and can skip', () {
      final a = AuthModel(MemoryStore());
      a.signUp(name: 'Asha', email: 'a@b.co', password: 'secret1');
      expect(a.profile.shouldAsk, isTrue);
      a.saveProfile(const Profile(skipped: true));
      expect(a.profile.shouldAsk, isFalse);
      expect(a.profile.hasBody, isFalse);
      // A height that cannot be right is not accepted as a body.
      expect(const Profile(heightCm: 20, weightKg: 55).hasBody, isFalse);
      expect(const Profile(heightCm: 160, weightKg: 55).shouldAsk, isFalse);
    });

    test('a damaged store does not crash the app', () {
      final store = MemoryStore()..write('vangyo.accounts', '{not json');
      expect(AuthModel(store).signedIn, isFalse);
    });
  });
}

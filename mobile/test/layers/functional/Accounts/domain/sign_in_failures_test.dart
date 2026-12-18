import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Accounts/domain/sign_in_failures.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

void main() {
  test('reads the invitation code from a pasted link or a bare code', () {
    expect(invitationCodeOf('https://kairos.novawa.fr/invitation/AbC-123_x'), 'AbC-123_x');
    expect(invitationCodeOf('  AbC-123_x  '), 'AbC-123_x');
    expect(invitationCodeOf('https://kairos.novawa.fr/stock'), isNull);
    expect(invitationCodeOf(''), isNull);
  });

  test('describes login failures like the web', () {
    expect(describeLoginFailure(const KairosApiFailure(statusCode: 401, message: 'Email ou mot de passe incorrect')), 'Email ou mot de passe incorrect.');
    expect(
      describeLoginFailure(const KairosApiFailure(statusCode: 429, message: 'Trop de tentatives de connexion. Réessayez dans une minute.')),
      'Trop de tentatives de connexion. Réessayez dans une minute.',
    );
    expect(describeLoginFailure(const KairosApiFailure(statusCode: 422, message: 'Corps de requête invalide')), 'Saisissez votre email et votre mot de passe.');
    expect(describeLoginFailure(const KairosApiFailure(statusCode: 500, message: 'boom')), 'Connexion impossible pour le moment, réessayez dans un instant.');
  });

  test('describes Novawa failures', () {
    expect(describeNovawaLinkFailure(const KairosApiFailure(statusCode: 409, message: 'Ce compte Kairos est déjà lié à un autre compte Novawa.')),
        'Ce compte Kairos est déjà lié à un autre compte Novawa.');
    expect(describeNovawaSignInFailure(const KairosApiFailure(statusCode: 409, message: 'x')), novawaAlreadyLinkedMessage);
    expect(describeNovawaSignInFailure(const KairosApiFailure(statusCode: 410, message: 'x')), novawaSignInFailedMessage);
    expect(describeInvitationFailure(const KairosApiFailure(statusCode: 410, message: 'x')), "Cette invitation n'est plus valable.");
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kairos/layers/functional/Accounts/domain/sign_in_failures.dart';
import 'package:kairos/layers/functional/Settings/domain/account_settings.dart';
import 'package:kairos/layers/technical/AppShell/server_address.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  test('builds the invitation link on the Kairos site', () {
    expect(invitationLinkOf('abc_DEF-123'), kairosPageUri('/invitation/abc_DEF-123').toString());
    expect(invitationLinkOf('abc_DEF-123'), endsWith('/invitation/abc_DEF-123'));
  });

  test('describes the Novawa return notices', () {
    expect(describeNovawaReturnNotice('echec'), novawaSignInFailedMessage);
    expect(describeNovawaReturnNotice('deja-lie'), novawaAlreadyLinkedMessage);
    expect(describeNovawaReturnNotice('autre'), isNull);
    expect(describeNovawaReturnNotice(null), isNull);
  });

  test('describes since when the Novawa account is linked', () {
    expect(
      describeNovawaLinkedSince('2026-12-10T12:00:00.000Z'),
      'Votre compte Kairos est lié à votre compte Novawa depuis le 10/12/2026.',
    );
  });
}

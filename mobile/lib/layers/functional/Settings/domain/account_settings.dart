import 'package:kairos/layers/functional/Accounts/domain/sign_in_failures.dart';
import 'package:kairos/layers/technical/AppShell/server_address.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';

const String novawaSignInFailureQueryValue = 'echec';
const String novawaAlreadyLinkedQueryValue = 'deja-lie';

String invitationLinkOf(String invitationCode) => kairosPageUri('/invitation/$invitationCode').toString();

String? describeNovawaReturnNotice(String? novawaQueryValue) => switch (novawaQueryValue) {
      novawaSignInFailureQueryValue => novawaSignInFailedMessage,
      novawaAlreadyLinkedQueryValue => novawaAlreadyLinkedMessage,
      _ => null,
    };

String describeNovawaLinkedSince(String linkedAt) =>
    'Votre compte Kairos est lié à votre compte Novawa depuis le ${formatInstantAsDate(linkedAt)}.';

import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

const String novawaSignInFailedMessage = 'La connexion avec Novawa a échoué. Réessayez, ou connectez-vous avec votre email.';
const String novawaAlreadyLinkedMessage =
    'Ce compte Novawa est déjà lié à un autre compte Kairos, ou votre compte Kairos à un autre compte Novawa.';

String describeLoginFailure(Object failure) {
  if (failure is! KairosApiFailure) {
    return 'Connexion impossible pour le moment, réessayez dans un instant.';
  }
  return switch (failure.statusCode) {
    429 => failure.message,
    401 => 'Email ou mot de passe incorrect.',
    422 => 'Saisissez votre email et votre mot de passe.',
    KairosApiFailure.unreachableStatusCode => failure.message,
    _ => 'Connexion impossible pour le moment, réessayez dans un instant.',
  };
}

String describeNovawaLinkFailure(Object failure) {
  if (failure is KairosApiFailure && (failure.statusCode == 410 || failure.statusCode == 409)) {
    return failure.message;
  }
  return describeLoginFailure(failure);
}

String describeNovawaSignInFailure(Object failure) {
  if (failure is KairosApiFailure && failure.statusCode == 409) {
    return novawaAlreadyLinkedMessage;
  }
  if (failure is KairosApiFailure && failure.isUnreachable) {
    return failure.message;
  }
  return novawaSignInFailedMessage;
}

String describeInvitationFailure(Object failure) {
  if (failure is KairosApiFailure && failure.isUnreachable) {
    return failure.message;
  }
  return switch (failure is KairosApiFailure ? failure.statusCode : null) {
    409 => 'Cet email est déjà utilisé.',
    410 => "Cette invitation n'est plus valable.",
    _ => 'Impossible de créer le compte : vérifiez les champs (mot de passe de 10 caractères minimum).',
  };
}

String? invitationCodeOf(String typedInvitation) {
  final trimmed = typedInvitation.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  final invitationUri = Uri.tryParse(trimmed);
  final pathSegments = invitationUri?.pathSegments ?? const <String>[];
  final invitationSegmentIndex = pathSegments.indexOf('invitation');
  if (invitationSegmentIndex >= 0 && invitationSegmentIndex + 1 < pathSegments.length) {
    return pathSegments[invitationSegmentIndex + 1];
  }
  return trimmed.contains('/') ? null : trimmed;
}

class KairosApiFailure implements Exception {
  const KairosApiFailure({required this.statusCode, required this.message, this.details = const {}});

  const KairosApiFailure.unreachable()
      : statusCode = unreachableStatusCode,
        message = 'Impossible de joindre Kairos. Vérifiez votre connexion.',
        details = const {};

  static const int unreachableStatusCode = 0;

  final int statusCode;
  final String message;
  final Map<String, dynamic> details;

  bool get isUnauthorized => statusCode == 401;
  bool get isUnreachable => statusCode == unreachableStatusCode;

  @override
  String toString() => message;
}

String describeFailure(Object failure, {String fallbackMessage = 'Une erreur est survenue.'}) =>
    failure is KairosApiFailure ? failure.message : fallbackMessage;

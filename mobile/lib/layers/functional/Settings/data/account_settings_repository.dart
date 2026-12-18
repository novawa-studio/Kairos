import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';

class AccountSettingsRepository {
  const AccountSettingsRepository(this._api);

  static const String _novawaIdentityEndpoint = '/api/auth/novawa/identity';

  final KairosApi _api;

  Future<String> createInvitationCode() async => (await _api.postJson('/api/invitations') as Map<String, dynamic>)['code'] as String;

  Future<String?> fetchNovawaLinkedAt() async => (await _api.getJson(_novawaIdentityEndpoint) as Map<String, dynamic>)['linkedAt'] as String?;

  Future<void> unlinkNovawa() => _api.delete(_novawaIdentityEndpoint);
}

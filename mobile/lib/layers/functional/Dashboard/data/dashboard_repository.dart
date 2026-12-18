import 'package:kairos/layers/functional/Dashboard/domain/dashboard_overview.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';

class DashboardRepository {
  const DashboardRepository(this._api);

  final KairosApi _api;

  Future<DashboardOverview> fetchOverview() async => DashboardOverview.fromJson(await _api.getJson('/api/dashboard') as Map<String, dynamic>);
}

import 'package:kairos/layers/functional/Debts/domain/debt.dart';
import 'package:kairos/layers/functional/Debts/domain/debt_draft.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';

class DebtsRepository {
  const DebtsRepository(this._api);

  final KairosApi _api;

  Future<List<DebtBalance>> listBalances() async => (await _api.getJson('/api/debts/balances') as List<dynamic>)
      .map((balanceJson) => DebtBalance.fromJson(balanceJson as Map<String, dynamic>))
      .toList();

  Future<List<Debt>> listDebts({required bool settled}) async =>
      (await _api.getJson('/api/debts', query: {'settled': settled ? 'true' : 'false'}) as List<dynamic>)
          .map((debtJson) => Debt.fromJson(debtJson as Map<String, dynamic>))
          .toList();

  Future<DebtsOverview> loadOverview() async {
    final balancesRequest = listBalances();
    final openDebtsRequest = listDebts(settled: false);
    final settledDebtsRequest = listDebts(settled: true);
    await Future.wait([balancesRequest, openDebtsRequest, settledDebtsRequest]);
    return DebtsOverview(balances: await balancesRequest, openDebts: await openDebtsRequest, settledDebts: await settledDebtsRequest);
  }

  Future<void> create(DebtDraft draft) => _api.postJson('/api/debts', draft.toJson());

  Future<void> settle(String debtId, {required String settledOn}) =>
      _api.postJson('/api/debts/${Uri.encodeComponent(debtId)}/settle', {'settledOn': settledOn});
}

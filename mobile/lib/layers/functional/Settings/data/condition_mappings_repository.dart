import 'package:kairos/layers/functional/Settings/domain/condition_rules.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';

class ConditionMappingsRepository {
  const ConditionMappingsRepository(this._api);

  static const String _mappingsEndpoint = '/api/condition-mappings';
  static const String _titleRulesEndpoint = '/api/condition-mappings/title-rules';

  final KairosApi _api;

  Future<ConditionMappingsCatalogue> load() async =>
      ConditionMappingsCatalogue.fromJson(await _api.getJson(_mappingsEndpoint) as Map<String, dynamic>);

  Future<void> saveMapping(ConditionMapping mapping) => _api.putJson(_mappingsEndpoint, mapping.toJson());

  Future<void> deleteMapping(ConditionMapping mapping) => _api.delete(_mappingsEndpoint, query: mapping.keyQuery);

  Future<void> createRule(TitleRuleDraft draft) => _api.postJson(_titleRulesEndpoint, draft.toJson());

  Future<void> updateRule(String ruleId, TitleRuleDraft draft) =>
      _api.patchJson('$_titleRulesEndpoint/${Uri.encodeComponent(ruleId)}', draft.toJson());

  Future<void> deleteRule(String ruleId) => _api.delete('$_titleRulesEndpoint/${Uri.encodeComponent(ruleId)}');
}

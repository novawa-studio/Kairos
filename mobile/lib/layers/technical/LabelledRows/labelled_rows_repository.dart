import 'package:equatable/equatable.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';

class LabelledRow extends Equatable {
  const LabelledRow({required this.id, required this.text});

  final String id;
  final String text;

  @override
  List<Object> get props => [id, text];
}

class LabelledRowsRepository {
  const LabelledRowsRepository({required this._api, required this.endpoint, required this.textField});

  final KairosApi _api;
  final String endpoint;
  final String textField;

  LabelledRow _rowOf(Object? json) {
    final rowJson = json! as Map<String, dynamic>;
    return LabelledRow(id: rowJson['id'] as String, text: rowJson[textField] as String);
  }

  Future<List<LabelledRow>> list() async => (await _api.getJson(endpoint) as List<dynamic>).map(_rowOf).toList();

  Future<LabelledRow> create(String text) async => _rowOf(await _api.postJson(endpoint, {textField: text}));

  Future<LabelledRow> rename(String id, String text) async => _rowOf(await _api.patchJson('$endpoint/$id', {textField: text}));

  Future<void> delete(String id) => _api.delete('$endpoint/$id');
}

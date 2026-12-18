import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_repository.dart';

class PersonsRepository extends LabelledRowsRepository {
  const PersonsRepository(KairosApi api) : super(api: api, endpoint: '/api/persons', textField: 'name');
}

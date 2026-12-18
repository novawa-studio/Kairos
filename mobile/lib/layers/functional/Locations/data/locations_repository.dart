import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_repository.dart';

class LocationsRepository extends LabelledRowsRepository {
  const LocationsRepository(KairosApi api) : super(api: api, endpoint: '/api/locations', textField: 'label');
}

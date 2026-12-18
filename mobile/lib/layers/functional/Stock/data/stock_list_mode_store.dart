import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';

class StockListModeStore {
  const StockListModeStore([this._secureStorage = const FlutterSecureStorage()]);

  static const String storageKey = 'kairos:stock-list-mode';

  final FlutterSecureStorage _secureStorage;

  Future<StockListMode> read() async {
    try {
      return StockListMode.fromCode(await _secureStorage.read(key: storageKey));
    } on PlatformException {
      return StockListMode.byProduct;
    } on MissingPluginException {
      return StockListMode.byProduct;
    }
  }

  Future<void> write(StockListMode listMode) async {
    try {
      await _secureStorage.write(key: storageKey, value: listMode.code);
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }
}

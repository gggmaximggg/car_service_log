import 'package:shared_preferences/shared_preferences.dart';

class ActiveVehicleStore {
  ActiveVehicleStore(this.uid);

  final String uid;
  final _preferences = SharedPreferencesAsync();

  String get _key => 'activeVehicle.$uid';

  Future<int?> load() => _preferences.getInt(_key);

  Future<void> save(int? vehicleId) => vehicleId == null
      ? _preferences.remove(_key)
      : _preferences.setInt(_key, vehicleId);
}

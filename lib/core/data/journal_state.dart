import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'active_vehicle_store.dart';
import 'demo_data.dart';
import 'journal_models.dart';

class JournalState extends ChangeNotifier {
  JournalState({ActiveVehicleStore? activeVehicleStore})
    : _store = activeVehicleStore {
    if (_store != null) unawaited(_restoreActiveVehicle());
  }

  final ActiveVehicleStore? _store;
  final _vehicles = {
    for (final vehicle in DemoData.vehicles) vehicle.id: vehicle,
  };
  final _records = {for (final record in DemoData.records) record.id: record};
  final _manualMileage = {
    for (final entry in DemoData.mileage.entries) entry.key: [...entry.value],
  };
  int _nextVehicleId = DemoData.vehicles.last.id + 1;
  int _nextRecordId = DemoData.records.last.id + 1;
  int? _activeVehicleId = DemoData.vehicles.first.id;
  bool _selectionChanged = false;
  bool _disposed = false;
  Future<void> _pendingSave = Future.value();

  List<Vehicle> get vehicles => List.unmodifiable(_vehicles.values);
  Vehicle? vehicleById(int id) => _vehicles[id];
  ServiceRecord? recordById(int id) => _records[id];
  Vehicle? get activeVehicle => _vehicles[_activeVehicleId];
  int get recordCount => _records.length;
  int get totalExpenses =>
      _records.values.fold(0, (sum, row) => sum + row.total);

  bool _isDemoVehicle(int? id) =>
      DemoData.vehicles.any((vehicle) => vehicle.id == id);

  Future<void> _restoreActiveVehicle() async {
    try {
      final id = await _store!.load();
      if (!_disposed &&
          !_selectionChanged &&
          _isDemoVehicle(id) &&
          _vehicles.containsKey(id)) {
        _activeVehicleId = id;
        notifyListeners();
      }
    } catch (error) {
      debugPrint('Could not restore the active vehicle: $error');
    }
  }

  void _setActiveVehicle(int? id) {
    _selectionChanged = true;
    _activeVehicleId = id;
    final store = _store;
    if (store != null) {
      final storedId = _isDemoVehicle(id) ? id : null;
      _pendingSave = _pendingSave.then((_) async {
        try {
          await store.save(storedId);
        } catch (error) {
          debugPrint('Could not save the active vehicle: $error');
        }
      });
    }
  }

  void selectVehicle(int id) {
    if (!_vehicles.containsKey(id)) return;
    _setActiveVehicle(id);
    notifyListeners();
  }

  void saveVehicle({
    int? id,
    required String make,
    required String model,
    required int year,
    required String plate,
    required String vin,
    required int initialOdometer,
  }) {
    if (id != null && !_vehicles.containsKey(id)) return;
    final key = id ?? _nextVehicleId++;
    _vehicles[key] = Vehicle(
      id: key,
      make: make,
      model: model,
      year: year,
      plate: plate,
      vin: vin,
    );
    if (id == null) {
      _manualMileage[key] = [
        MileageEntry(initialOdometer, DateTime.now(), 'Початковий пробіг'),
      ];
      if (_activeVehicleId == null) _setActiveVehicle(key);
    }
    notifyListeners();
  }

  void removeVehicle(int id) {
    if (_vehicles.remove(id) == null) return;
    _manualMileage.remove(id);
    _records.removeWhere((_, record) => record.vehicleId == id);
    if (_activeVehicleId == id) {
      _setActiveVehicle(_vehicles.isEmpty ? null : _vehicles.keys.first);
    }
    notifyListeners();
  }

  List<MileageEntry> mileageFor(int id) => [
    ...?_manualMileage[id],
    for (final record in _records.values)
      if (record.vehicleId == id)
        MileageEntry(record.odometer, record.date, record.title),
  ]..sort((a, b) => b.date.compareTo(a.date));

  int currentMileage(int id) =>
      mileageFor(id).fold(0, (value, entry) => max(value, entry.odometer));

  bool addMileage(int vehicleId, int odometer) {
    final entries = _manualMileage[vehicleId];
    if (entries == null || odometer <= currentMileage(vehicleId)) return false;
    entries.add(MileageEntry(odometer, DateTime.now(), 'Ручне введення'));
    notifyListeners();
    return true;
  }

  List<ServiceRecord> recordsFor({
    int? vehicleId,
    ServiceType? type,
    String query = '',
  }) {
    final term = query.trim().toLowerCase();
    return _records.values.where((record) {
      if (vehicleId != null && record.vehicleId != vehicleId) return false;
      if (type != null && record.type != type) return false;
      return record.title.toLowerCase().contains(term) ||
          record.workshop.toLowerCase().contains(term);
    }).toList()..sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate == 0 ? b.id.compareTo(a.id) : byDate;
    });
  }

  int expensesFor(int vehicleId) =>
      recordsFor(vehicleId: vehicleId).fold(0, (sum, row) => sum + row.total);

  void saveRecord({
    int? id,
    required int vehicleId,
    required String title,
    required ServiceType type,
    required DateTime date,
    required int odometer,
    required String workshop,
    required String notes,
    required int laborCost,
    required int otherCost,
    required List<ServicePart> parts,
  }) {
    if (!_vehicles.containsKey(vehicleId)) return;
    if (id != null && !_records.containsKey(id)) return;
    final key = id ?? _nextRecordId++;
    _records[key] = ServiceRecord(
      id: key,
      vehicleId: vehicleId,
      title: title,
      type: type,
      date: date,
      odometer: odometer,
      workshop: workshop,
      notes: notes,
      laborCost: laborCost,
      otherCost: otherCost,
      parts: List.unmodifiable(parts),
      attachment: _records[key]?.attachment,
    );
    notifyListeners();
  }

  void removeRecord(int id) {
    if (_records.remove(id) != null) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

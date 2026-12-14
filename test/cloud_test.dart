import 'dart:async';
import 'dart:typed_data';

import 'package:car_service_log/core/data/cloud_journal.dart';
import 'package:car_service_log/core/data/journal_models.dart';
import 'package:car_service_log/core/data/media_state.dart';
import 'package:car_service_log/core/data/journal_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

class FakeCloud implements JournalRepository {
  final vehicles = StreamController<List<CarRow>>.broadcast(sync: true);
  final records = StreamController<List<ServiceRecord>>.broadcast(sync: true);
  List<int>? deleted;
  @override
  Stream<List<CarRow>> cars() => vehicles.stream;
  @override
  Stream<List<ServiceRecord>> services() => records.stream;
  @override
  Future<void> saveCar(Vehicle car, List<MileageEntry> history) async {
    vehicles.add([decodeCar(car.id, encodeCar(car, history))]);
  }

  @override
  Future<void> saveService(ServiceRecord record) async {
    records.add([decodeService(record.id, encodeService(record))]);
  }

  @override
  Future<void> deleteCar(int id, List<int> services) async {
    deleted = services;
  }

  @override
  Future<void> deleteService(int id) async {
    records.add([]);
  }
}

class TestMedia implements MediaRepository {
  @override
  Future<String> upload(XFile file) async =>
      imageType(await file.readAsBytes());
}

void main() {
  test(
    'Firestore codec and streams preserve mileage, parts, receipts and cascade',
    () async {
      final repo = FakeCloud();
      final j = JournalState(remote: repo);
      expect(j.vehicles, isEmpty);
      expect(j.loading, isTrue);
      repo.vehicles.add([]);
      repo.records.add([]);
      expect(j.loading, isFalse);
      j.saveVehicle(
        make: 'VW',
        model: 'Golf',
        year: 2018,
        plate: 'A',
        vin: '',
        initialOdometer: 10,
        photo: 'photo',
      );
      final id = j.activeVehicle!.id;
      expect(j.activeVehicle!.photo, 'photo');
      expect(j.addMileage(id, 9), isFalse);
      expect(j.addMileage(id, 20), isTrue);
      j.saveRecord(
        vehicleId: id,
        title: 'ТО',
        type: ServiceType.maintenance,
        date: DateTime(2026),
        odometer: 30,
        workshop: 'СТО',
        notes: '',
        laborCost: 100,
        otherCost: 5,
        parts: [const ServicePart('P', 2, 50)],
        photos: ['check'],
      );
      expect(j.recordsFor().single.photos, ['check']);
      expect(j.totalExpenses, 205);
      expect(j.currentMileage(id), 30);
      final key = j.recordsFor().single.id;
      j.removeVehicle(id);
      expect(repo.deleted, [key]);
      expect(j.totalExpenses, 0);
      await Future<void>.delayed(Duration.zero);
      expect(j.pending, 0);
      j.dispose();
      expect(repo.records.hasListener, isFalse);
      expect(repo.vehicles.hasListener, isFalse);
    },
  );
  test('Permission error can be retried', () {
    final repo = FakeCloud();
    final j = JournalState(remote: repo);
    repo.vehicles.addError(Exception('denied'));
    expect(j.syncError, isNotNull);
    j.connect();
    repo.vehicles.add([]);
    repo.records.add([]);
    expect(j.syncError, isNull);
    expect(j.loading, isFalse);
    j.dispose();
  });
  test(
    'Picker recovers from cancellation, invalid data and successful upload',
    () async {
      final state = MediaState(TestMedia());
      expect(await state.pick(choose: () async => null), isNull);
      expect(state.error, isNull);
      Future<String?> send(List<int> b) =>
          state.pick(choose: () async => XFile.fromData(Uint8List.fromList(b)));
      expect(await send([1]), isNull);
      expect(state.error, isNotNull);
      expect(await send([255, 216, 255, 0]), 'jpeg');
      expect(state.error, isNull);
      expect(state.busy, isFalse);
      state.dispose();
    },
  );
}

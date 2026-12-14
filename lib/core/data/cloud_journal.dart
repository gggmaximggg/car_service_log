import 'package:cloud_firestore/cloud_firestore.dart';

import 'journal_models.dart';

typedef Json = Map<String, dynamic>;
typedef CarRow = (Vehicle, List<MileageEntry>);

Json encodeCar(Vehicle v, List<MileageEntry> history) => {
  'make': v.make,
  'model': v.model,
  'year': v.year,
  'plate': v.plate,
  'vin': v.vin,
  'photo': v.photo,
  'mileage': [
    for (final m in history)
      {
        'km': m.odometer,
        'date': m.date.millisecondsSinceEpoch,
        'source': m.source,
      },
  ],
};
CarRow decodeCar(int id, Json j) => (
  Vehicle(
    id: id,
    make: j['make'],
    model: j['model'],
    year: j['year'],
    plate: j['plate'],
    vin: j['vin'],
    photo: j['photo'],
  ),
  [
    for (final m in j['mileage'])
      MileageEntry(
        m['km'],
        DateTime.fromMillisecondsSinceEpoch(m['date']),
        m['source'],
      ),
  ],
);
Json encodeService(ServiceRecord r) => {
  'vehicleId': r.vehicleId,
  'title': r.title,
  'type': r.type.name,
  'date': r.date.millisecondsSinceEpoch,
  'odometer': r.odometer,
  'workshop': r.workshop,
  'notes': r.notes,
  'laborCost': r.laborCost,
  'otherCost': r.otherCost,
  'parts': [
    for (final p in r.parts)
      {'name': p.name, 'quantity': p.quantity, 'unitCost': p.unitCost},
  ],
  'attachments': r.photos,
};
ServiceRecord decodeService(int id, Json j) => ServiceRecord(
  id: id,
  vehicleId: j['vehicleId'],
  title: j['title'],
  type: ServiceType.values.byName(j['type']),
  date: DateTime.fromMillisecondsSinceEpoch(j['date']),
  odometer: j['odometer'],
  workshop: j['workshop'],
  notes: j['notes'],
  laborCost: j['laborCost'],
  otherCost: j['otherCost'],
  parts: [
    for (final p in j['parts'])
      ServicePart(p['name'], p['quantity'], p['unitCost']),
  ],
  photos: List<String>.from(j['attachments'] ?? []),
);

abstract interface class JournalRepository {
  Stream<List<CarRow>> cars();
  Stream<List<ServiceRecord>> services();
  Future<void> saveCar(Vehicle car, List<MileageEntry> history);
  Future<void> saveService(ServiceRecord record);
  Future<void> deleteService(int id);
  Future<void> deleteCar(int id, List<int> services);
}

class FirestoreJournal implements JournalRepository {
  FirestoreJournal(String uid, String environment)
    : root = FirebaseFirestore.instance.doc('users/$uid/journals/$environment');
  final DocumentReference<Json> root;
  CollectionReference<Json> get vehicles => root.collection('vehicles');
  CollectionReference<Json> get records => root.collection('services');
  @override
  Stream<List<CarRow>> cars() => vehicles.snapshots().map(
    (s) => [for (final d in s.docs) decodeCar(int.parse(d.id), d.data())],
  );
  @override
  Stream<List<ServiceRecord>> services() => records.snapshots().map(
    (s) => [for (final d in s.docs) decodeService(int.parse(d.id), d.data())],
  );
  @override
  Future<void> saveCar(Vehicle car, List<MileageEntry> history) =>
      vehicles.doc('${car.id}').set(encodeCar(car, history));
  @override
  Future<void> saveService(ServiceRecord record) =>
      records.doc('${record.id}').set(encodeService(record));
  @override
  Future<void> deleteService(int id) => records.doc('$id').delete();
  @override
  Future<void> deleteCar(int id, List<int> services) async {
    final batch = root.firestore.batch();
    for (final key in services) {
      batch.delete(records.doc('$key'));
    }
    batch.delete(vehicles.doc('$id'));
    await batch.commit();
  }
}

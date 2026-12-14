class Vehicle {
  const Vehicle({
    required this.id,
    required this.make,
    required this.model,
    required this.year,
    required this.plate,
    required this.vin,
    this.photo,
  });

  final String? photo;
  final int id, year;
  final String make, model, plate, vin;

  String get name => '$make $model';
  String get description => '$year  •  $plate';
}

class MileageEntry {
  const MileageEntry(this.odometer, this.date, this.source);

  final int odometer;
  final DateTime date;
  final String source;
}

enum ServiceType {
  maintenance('ТО'),
  repair('Ремонт'),
  diagnostics('Діагностика'),
  other('Інше');

  const ServiceType(this.label);
  final String label;
}

class ServicePart {
  const ServicePart(this.name, this.quantity, this.unitCost);

  final String name;
  final int quantity, unitCost;

  int get total => quantity * unitCost;
}

class ServiceRecord {
  const ServiceRecord({
    required this.id,
    required this.vehicleId,
    required this.title,
    required this.type,
    required this.date,
    required this.odometer,
    required this.workshop,
    required this.notes,
    required this.laborCost,
    required this.otherCost,
    required this.parts,
    this.attachment,
    this.photos = const [],
  });

  final int id, vehicleId, odometer, laborCost, otherCost;
  final String title, workshop, notes;
  final ServiceType type;
  final DateTime date;
  final List<ServicePart> parts;
  final String? attachment;
  final List<String> photos;

  int get partsCost => parts.fold(0, (sum, part) => sum + part.total);
  int get total => laborCost + partsCost + otherCost;
}

String odometerLabel(int value) => '${_groupDigits(value)} км';

String costLabel(int minorUnits) {
  final whole = _groupDigits(minorUnits ~/ 100);
  final fraction = minorUnits % 100;
  return fraction == 0
      ? '$whole грн'
      : '$whole,${fraction.toString().padLeft(2, '0')} грн';
}

String _groupDigits(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => '\u00a0',
);

String journalDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}.'
    '${date.month.toString().padLeft(2, '0')}.${date.year}';

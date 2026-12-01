import 'journal_models.dart';

abstract final class DemoData {
  static const vehicles = [
    Vehicle(
      id: 1,
      make: 'Volkswagen',
      model: 'Golf VII',
      year: 2016,
      plate: 'AB 1234 CD',
      vin: 'WVWZZZAUZGW123456',
    ),
    Vehicle(
      id: 2,
      make: 'Skoda',
      model: 'Octavia A7',
      year: 2018,
      plate: 'AC 5678 BK',
      vin: 'TMBJG7NE1J0123456',
    ),
  ];

  static final mileage = {
    1: [MileageEntry(125900, DateTime(2026, 8, 1), 'Ручне введення')],
    2: [MileageEntry(94120, DateTime(2026, 9, 10), 'Початковий пробіг')],
  };

  static final records = [
    ServiceRecord(
      id: 1,
      vehicleId: 1,
      title: 'Заміна масла',
      type: ServiceType.maintenance,
      date: DateTime(2026, 10, 5),
      odometer: 128450,
      workshop: 'СТО «Автосервіс»',
      notes: 'Замінено моторну оливу та масляний фільтр.',
      laborCost: 80000,
      otherCost: 10000,
      parts: const [
        ServicePart('Масляний фільтр Bosch', 1, 35000),
        ServicePart('Моторна олива 5W-30, 5 л', 1, 210000),
      ],
      attachment: 'assets/images/sto.jpg',
    ),
    ServiceRecord(
      id: 2,
      vehicleId: 1,
      title: 'Гальмівні колодки',
      type: ServiceType.repair,
      date: DateTime(2026, 8, 18),
      odometer: 126800,
      workshop: 'СТО «Автосервіс»',
      notes: 'Замінено передні гальмівні колодки.',
      laborCost: 100000,
      otherCost: 0,
      parts: const [ServicePart('Комплект колодок', 1, 320000)],
    ),
    ServiceRecord(
      id: 3,
      vehicleId: 2,
      title: 'Планове ТО',
      type: ServiceType.maintenance,
      date: DateTime(2026, 7, 2),
      odometer: 92100,
      workshop: 'СТО «Майстер»',
      notes: 'Заміна витратних матеріалів.',
      laborCost: 200000,
      otherCost: 0,
      parts: const [ServicePart('Комплект матеріалів для ТО', 1, 489000)],
    ),
    ServiceRecord(
      id: 4,
      vehicleId: 2,
      title: 'Діагностика підвіски',
      type: ServiceType.diagnostics,
      date: DateTime(2026, 5, 15),
      odometer: 89300,
      workshop: 'СТО «Майстер»',
      notes: 'Огляд підвіски.',
      laborCost: 90000,
      otherCost: 0,
      parts: const [],
    ),
  ];
}

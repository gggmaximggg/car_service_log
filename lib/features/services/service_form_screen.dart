import '../../core/widgets/photo_picker.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/journal_models.dart';
import '../../core/data/journal_state.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/screen_body.dart';
import '../journal/journal_ui.dart';

class ServiceFormScreen extends StatefulWidget {
  const ServiceFormScreen({super.key, this.vehicleId, this.record});

  final int? vehicleId;
  final ServiceRecord? record;

  @override
  State<ServiceFormScreen> createState() => _ServiceFormScreenState();
}

class _ServiceFormScreenState extends State<ServiceFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.record?.title);
  late final _workshop = TextEditingController(text: widget.record?.workshop);
  late final _notes = TextEditingController(text: widget.record?.notes);
  late final _labor = TextEditingController(
    text: costInput(widget.record?.laborCost ?? 0),
  );
  late final _other = TextEditingController(
    text: costInput(widget.record?.otherCost ?? 0),
  );
  late final TextEditingController _odometer;
  late final List<_PartFields> _parts;
  final _removedParts = <_PartFields>[];
  late int? _vehicleId;
  late ServiceType _type;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final journal = context.read<JournalState>();
    final record = widget.record;
    _vehicleId =
        record?.vehicleId ?? widget.vehicleId ?? journal.activeVehicle?.id;
    _type = record?.type ?? ServiceType.maintenance;
    _date = record?.date ?? DateUtils.dateOnly(DateTime.now());
    final id = _vehicleId;
    _odometer = TextEditingController(
      text:
          record?.odometer.toString() ??
          (id == null ? '' : journal.currentMileage(id).toString()),
    );
    _parts = [
      for (final part in record?.parts ?? const <ServicePart>[])
        _PartFields(part),
    ];
  }

  @override
  void dispose() {
    for (final field in [
      _title,
      _workshop,
      _notes,
      _labor,
      _other,
      _odometer,
    ]) {
      field.dispose();
    }
    for (final part in [..._parts, ..._removedParts]) {
      part.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: _date.isAfter(today) ? _date : today,
    );
    if (mounted && date != null) setState(() => _date = date);
  }

  late final photos = [...?widget.record?.photos];
  void _save() {
    if (!validateJournalForm(_form.currentState!)) return;
    context.read<JournalState>().saveRecord(
      id: widget.record?.id,
      photos: photos,
      vehicleId: _vehicleId!,
      title: _title.text.trim(),
      type: _type,
      date: _date,
      odometer: readOdometer(_odometer.text)!,
      workshop: _workshop.text.trim(),
      notes: _notes.text.trim(),
      laborCost: readCost(_labor.text)!,
      otherCost: readCost(_other.text)!,
      parts: [
        for (final part in _parts)
          ServicePart(
            part.name.text.trim(),
            int.parse(part.quantity.text.trim()),
            readCost(part.price.text)!,
          ),
      ],
    );
    Navigator.pop(context);
  }

  void _updateTotal(String _) => setState(() {});

  String? _validateCost(String? value) =>
      readCost(value) == null ? 'Вкажіть суму з точністю до копійок' : null;

  String? _validateQuantity(String? value) {
    final quantity = int.tryParse((value ?? '').trim());
    return quantity == null || quantity < 1 || quantity > 9999
        ? 'Вкажіть кількість від 1 до 9999'
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalState>();
    final vehicles = journal.vehicles;
    final total =
        (readCost(_labor.text) ?? 0) +
        (readCost(_other.text) ?? 0) +
        _parts.fold<int>(0, (sum, part) => sum + part.total);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.record == null ? 'Додавання запису' : 'Редагування запису',
        ),
      ),
      body: Form(
        key: _form,
        child: ScreenBody(
          keepChildrenMounted: true,
          children: [
            DropdownButtonFormField<int>(
              initialValue: journal.vehicleById(_vehicleId ?? -1)?.id,
              decoration: const InputDecoration(labelText: 'Автомобіль'),
              isExpanded: true,
              items: [
                for (final vehicle in vehicles)
                  DropdownMenuItem(
                    value: vehicle.id,
                    child: Text(vehicle.name),
                  ),
              ],
              validator: (id) => id == null || journal.vehicleById(id) == null
                  ? 'Виберіть автомобіль'
                  : null,
              onChanged: widget.record != null || widget.vehicleId != null
                  ? null
                  : (id) {
                      if (id == null) return;
                      _vehicleId = id;
                      _odometer.text = journal.currentMileage(id).toString();
                    },
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Назва запису',
              controller: _title,
              validator: requiredText,
            ),
            DropdownButtonFormField<ServiceType>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Тип запису'),
              items: [
                for (final type in ServiceType.values)
                  DropdownMenuItem(value: type, child: Text(type.label)),
              ],
              onChanged: (type) {
                if (type != null) _type = type;
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text('Дата  ${journalDate(_date)}'),
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Пробіг, км',
              controller: _odometer,
              keyboardType: TextInputType.number,
              validator: (value) => readOdometer(value) == null
                  ? 'Вкажіть коректний пробіг'
                  : null,
            ),
            AppTextField(label: 'СТО', controller: _workshop),
            AppTextField(label: 'Опис робіт', controller: _notes, maxLines: 3),
            AppTextField(
              label: 'Вартість робіт, грн',
              controller: _labor,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: _validateCost,
              onChanged: _updateTotal,
            ),
            AppTextField(
              label: 'Інші витрати, грн',
              controller: _other,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: _validateCost,
              onChanged: _updateTotal,
            ),
            const SectionTitle('Замінені деталі'),
            for (final part in _parts)
              Padding(
                key: ObjectKey(part),
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      IconButton(
                        tooltip: 'Прибрати деталь',
                        onPressed: () => setState(() {
                          _parts.remove(part);
                          _removedParts.add(part);
                        }),
                        icon: const Icon(Icons.close),
                      ),
                      AppTextField(
                        label: 'Назва деталі',
                        controller: part.name,
                        validator: requiredText,
                      ),
                      AppTextField(
                        label: 'Кількість',
                        controller: part.quantity,
                        keyboardType: TextInputType.number,
                        validator: _validateQuantity,
                        onChanged: _updateTotal,
                      ),
                      AppTextField(
                        label: 'Ціна за одиницю, грн',
                        controller: part.price,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: _validateCost,
                        onChanged: _updateTotal,
                      ),
                    ],
                  ),
                ),
              ),
            OutlinedButton.icon(
              onPressed: () => setState(() => _parts.add(_PartFields())),
              icon: const Icon(Icons.add),
              label: const Text('Додати деталь'),
            ),
            const SizedBox(height: 16),
            AppCard(child: Text('Загальна вартість  ${costLabel(total)}')),
            const SizedBox(height: 16),
            for (final url in photos)
              JournalPhoto(
                url,
                remove: () => setState(() => photos.remove(url)),
              ),
            PhotoPicker(
              'Додати фото або чек',
              (url) => setState(() => photos.add(url)),
            ),
            AppButton(
              label: widget.record == null ? 'Додати запис' : 'Зберегти зміни',
              onPressed: vehicles.isEmpty ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _PartFields {
  _PartFields([ServicePart? part])
    : name = TextEditingController(text: part?.name),
      quantity = TextEditingController(text: (part?.quantity ?? 1).toString()),
      price = TextEditingController(text: costInput(part?.unitCost ?? 0));

  final TextEditingController name, quantity, price;

  int get total {
    final count = int.tryParse(quantity.text.trim()) ?? 0;
    return count >= 1 && count <= 9999
        ? count * (readCost(price.text) ?? 0)
        : 0;
  }

  void dispose() {
    name.dispose();
    quantity.dispose();
    price.dispose();
  }
}

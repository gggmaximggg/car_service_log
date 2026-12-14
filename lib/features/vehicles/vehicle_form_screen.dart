import '../../core/widgets/photo_picker.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/journal_models.dart';
import '../../core/data/journal_state.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/screen_body.dart';
import '../journal/journal_ui.dart';

class VehicleFormScreen extends StatefulWidget {
  const VehicleFormScreen({super.key, this.vehicle});

  final Vehicle? vehicle;

  @override
  State<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends State<VehicleFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _make = TextEditingController(text: widget.vehicle?.make);
  late final _model = TextEditingController(text: widget.vehicle?.model);
  late final _year = TextEditingController(
    text: widget.vehicle?.year.toString(),
  );
  late final _plate = TextEditingController(text: widget.vehicle?.plate);
  late final _vin = TextEditingController(text: widget.vehicle?.vin);
  final _odometer = TextEditingController();

  @override
  void dispose() {
    for (final field in [_make, _model, _year, _plate, _vin, _odometer]) {
      field.dispose();
    }
    super.dispose();
  }

  late String? photo = widget.vehicle?.photo;
  void _save() {
    if (!validateJournalForm(_form.currentState!)) return;
    context.read<JournalState>().saveVehicle(
      id: widget.vehicle?.id,
      photo: photo,
      make: _make.text.trim(),
      model: _model.text.trim(),
      year: int.parse(_year.text.trim()),
      plate: _plate.text.trim().toUpperCase(),
      vin: _vin.text.trim().toUpperCase(),
      initialOdometer: readOdometer(_odometer.text) ?? 0,
    );
    Navigator.pop(context);
  }

  String? _validateYear(String? value) {
    final year = int.tryParse((value ?? '').trim());
    return year == null || year < 1886 || year > DateTime.now().year + 1
        ? 'Вкажіть коректний рік випуску'
        : null;
  }

  String? _validateVin(String? value) {
    final vin = (value ?? '').trim().toUpperCase();
    return vin.isEmpty || RegExp(r'^[A-HJ-NPR-Z0-9]{17}$').hasMatch(vin)
        ? null
        : 'VIN має містити 17 символів';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.vehicle == null ? 'Додавання авто' : 'Редагування авто',
      ),
    ),
    body: Form(
      key: _form,
      child: ScreenBody(
        keepChildrenMounted: true,
        children: [
          AppTextField(
            label: 'Марка',
            controller: _make,
            validator: requiredText,
          ),
          AppTextField(
            label: 'Модель',
            controller: _model,
            validator: requiredText,
          ),
          AppTextField(
            label: 'Рік випуску',
            controller: _year,
            keyboardType: TextInputType.number,
            validator: _validateYear,
          ),
          AppTextField(
            label: 'Державний номер',
            controller: _plate,
            validator: requiredText,
          ),
          AppTextField(label: 'VIN', controller: _vin, validator: _validateVin),
          if (widget.vehicle == null)
            AppTextField(
              label: 'Початковий пробіг, км',
              controller: _odometer,
              keyboardType: TextInputType.number,
              validator: (value) => readOdometer(value) == null
                  ? 'Вкажіть коректний пробіг'
                  : null,
            ),
          if (photo != null)
            JournalPhoto(photo!, remove: () => setState(() => photo = null)),
          PhotoPicker('Фото автомобіля', (url) => setState(() => photo = url)),
          AppButton(
            label: widget.vehicle == null ? 'Додати авто' : 'Зберегти зміни',
            onPressed: _save,
          ),
        ],
      ),
    ),
  );
}

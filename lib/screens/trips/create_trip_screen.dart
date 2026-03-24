import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../models/vehicle.dart';
import '../../services/trip_service.dart';
import '../../services/vehicle_service.dart';

class CreateTripScreen extends StatefulWidget {
  const CreateTripScreen({super.key});
  @override
  State<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _CreateTripScreenState extends State<CreateTripScreen> {
  final _formKey = GlobalKey<FormState>();
  final _depCityCtrl = TextEditingController();
  final _depAddrCtrl = TextEditingController();
  final _arrCityCtrl = TextEditingController();
  final _arrAddrCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _seatsCtrl = TextEditingController(text: '3');
  final _descCtrl = TextEditingController();

  String? _selectedDate;
  TimeOfDay? _selectedTime;
  UserVehicle? _selectedVehicle;
  List<UserVehicle> _vehicles = [];
  bool _loading = false;
  bool _loadingVehicles = true;

  bool _luggageAllowed = true;
  bool _petsAllowed = false;
  bool _smokingAllowed = false;
  bool _musicAllowed = true;
  bool _airConditioning = true;

  @override
  void initState() {
    super.initState();
    _loadVehicles();
  }

  @override
  void dispose() {
    _depCityCtrl.dispose();
    _depAddrCtrl.dispose();
    _arrCityCtrl.dispose();
    _arrAddrCtrl.dispose();
    _priceCtrl.dispose();
    _seatsCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadVehicles() async {
    try {
      final vehicles = await VehicleService.getMyVehicles();
      if (mounted) {
        setState(() {
          _vehicles = vehicles;
          _selectedVehicle = vehicles.isNotEmpty
              ? vehicles.firstWhere((v) => v.isDefault, orElse: () => vehicles.first)
              : null;
          _loadingVehicles = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingVehicles = false);
    }
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 180)),
    );
    if (date != null) {
      setState(() => _selectedDate = DateFormat('yyyy-MM-dd').format(date));
    }
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
    );
    if (time != null) setState(() => _selectedTime = time);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Choisissez une date')));
      return;
    }
    if (_selectedTime == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Choisissez une heure')));
      return;
    }
    if (_selectedVehicle == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Choisissez un véhicule')));
      return;
    }

    setState(() => _loading = true);
    try {
      final timeStr =
          '${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}:00';

      await TripService.createTrip({
        'vehicle_id': _selectedVehicle!.id,
        'departure_city': _depCityCtrl.text.trim(),
        'departure_address': _depAddrCtrl.text.trim(),
        'arrival_city': _arrCityCtrl.text.trim(),
        'arrival_address': _arrAddrCtrl.text.trim(),
        'departure_date': _selectedDate,
        'departure_time': timeStr,
        'total_seats': int.parse(_seatsCtrl.text),
        'price_per_seat': int.parse(_priceCtrl.text.replaceAll(' ', '')),
        'description': _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        'luggage_allowed': _luggageAllowed,
        'pets_allowed': _petsAllowed,
        'smoking_allowed': _smokingAllowed,
        'music_allowed': _musicAllowed,
        'air_conditioning': _airConditioning,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Trajet créé avec succès !')));
        context.go('/my-trips');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Erreur: $e')));
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Proposer un trajet')),
      body: _loadingVehicles
          ? const Center(child: CircularProgressIndicator())
          : _vehicles.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.directions_car_outlined, size: 64),
                      const SizedBox(height: 12),
                      const Text('Ajoutez un véhicule pour proposer un trajet'),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => context.go('/vehicles'),
                        child: const Text('Ajouter un véhicule'),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Sélection véhicule
                        Text('Véhicule', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<UserVehicle>(
                          initialValue: _selectedVehicle,
                          items: _vehicles
                              .map((v) => DropdownMenuItem(
                                    value: v,
                                    child: Text(
                                        '${v.brand} ${v.model ?? ''} - ${v.color}'),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedVehicle = v);
                          },
                          decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.directions_car)),
                        ),
                        const SizedBox(height: 16),

                        Text('Départ', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _depCityCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Ville de départ',
                              prefixIcon: Icon(Icons.trip_origin)),
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Requis' : null,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _depAddrCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Adresse de départ',
                              prefixIcon: Icon(Icons.location_on_outlined)),
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Requis' : null,
                        ),
                        const SizedBox(height: 16),

                        Text('Arrivée', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _arrCityCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Ville d\'arrivée',
                              prefixIcon: Icon(Icons.location_on)),
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Requis' : null,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _arrAddrCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Adresse d\'arrivée',
                              prefixIcon: Icon(Icons.location_on_outlined)),
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Requis' : null,
                        ),
                        const SizedBox(height: 16),

                        // Date & heure
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: _pickDate,
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                      labelText: 'Date',
                                      prefixIcon: Icon(Icons.calendar_today)),
                                  child: Text(_selectedDate ?? 'Choisir'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: InkWell(
                                onTap: _pickTime,
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                      labelText: 'Heure',
                                      prefixIcon: Icon(Icons.access_time)),
                                  child: Text(_selectedTime != null
                                      ? _selectedTime!.format(context)
                                      : 'Choisir'),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Places & prix
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _seatsCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                    labelText: 'Nb. de places',
                                    prefixIcon: Icon(Icons.event_seat)),
                                validator: (v) {
                                  final n = int.tryParse(v ?? '');
                                  return n == null || n < 1 || n > 8
                                      ? '1-8 places'
                                      : null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _priceCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                    labelText: 'Prix/place (FCFA)',
                                    prefixIcon: Icon(Icons.payments_outlined)),
                                validator: (v) {
                                  final n = int.tryParse(
                                      v?.replaceAll(' ', '') ?? '');
                                  return n == null || n < 0 ? 'Prix invalide' : null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Description
                        TextFormField(
                          controller: _descCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Description (optionnel)',
                            prefixIcon: Icon(Icons.notes),
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Options
                        Text('Options', style: theme.textTheme.titleSmall),
                        SwitchListTile(
                          title: const Text('Bagages autorisés'),
                          secondary: const Icon(Icons.luggage),
                          value: _luggageAllowed,
                          onChanged: (v) => setState(() => _luggageAllowed = v),
                        ),
                        SwitchListTile(
                          title: const Text('Animaux acceptés'),
                          secondary: const Icon(Icons.pets),
                          value: _petsAllowed,
                          onChanged: (v) => setState(() => _petsAllowed = v),
                        ),
                        SwitchListTile(
                          title: const Text('Musique autorisée'),
                          secondary: const Icon(Icons.music_note),
                          value: _musicAllowed,
                          onChanged: (v) => setState(() => _musicAllowed = v),
                        ),
                        SwitchListTile(
                          title: const Text('Climatisation'),
                          secondary: const Icon(Icons.ac_unit),
                          value: _airConditioning,
                          onChanged: (v) => setState(() => _airConditioning = v),
                        ),
                        SwitchListTile(
                          title: const Text('Fumeurs acceptés'),
                          secondary: const Icon(Icons.smoke_free),
                          value: _smokingAllowed,
                          onChanged: (v) => setState(() => _smokingAllowed = v),
                        ),
                        const SizedBox(height: 24),

                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _loading ? null : _submit,
                            child: _loading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : const Text('Publier le trajet'),
                          ),
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
    );
  }
}

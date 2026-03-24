import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../models/trip.dart';
import '../../services/trip_service.dart';
import '../../widgets/trip/trip_card.dart';

class SearchScreen extends StatefulWidget {
  final String? initialDeparture;
  final String? initialArrival;
  final String? initialDate;
  final int? initialSeats;

  const SearchScreen({
    super.key,
    this.initialDeparture,
    this.initialArrival,
    this.initialDate,
    this.initialSeats,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _departureCtrl = TextEditingController();
  final _arrivalCtrl = TextEditingController();
  String? _selectedDate;
  int _seats = 1;
  List<Trip> _results = [];
  bool _loading = false;
  bool _searched = false;

  @override
  void initState() {
    super.initState();
    _departureCtrl.text = widget.initialDeparture ?? '';
    _arrivalCtrl.text = widget.initialArrival ?? '';
    _selectedDate = widget.initialDate;
    _seats = widget.initialSeats ?? 1;
    if (_departureCtrl.text.isNotEmpty && _arrivalCtrl.text.isNotEmpty) {
      _search();
    }
  }

  @override
  void dispose() {
    _departureCtrl.dispose();
    _arrivalCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_departureCtrl.text.isEmpty || _arrivalCtrl.text.isEmpty) return;
    setState(() { _loading = true; _searched = true; });
    try {
      final results = await TripService.searchTrips(
        departureCity: _departureCtrl.text.trim(),
        arrivalCity: _arrivalCtrl.text.trim(),
        date: _selectedDate,
        seats: _seats,
      );
      if (mounted) setState(() { _results = results; _loading = false; });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 180)),
    );
    if (date != null) {
      setState(() {
        _selectedDate = DateFormat('yyyy-MM-dd').format(date);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Rechercher un trajet')),
      body: Column(
        children: [
          // Formulaire de recherche
          Container(
            padding: const EdgeInsets.all(16),
            color: theme.colorScheme.surfaceContainerHighest,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _departureCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Départ',
                          prefixIcon: Icon(Icons.trip_origin),
                          filled: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _arrivalCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Arrivée',
                          prefixIcon: Icon(Icons.location_on),
                          filled: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Date',
                            prefixIcon: Icon(Icons.calendar_today),
                            filled: true,
                          ),
                          child: Text(_selectedDate ?? 'Toutes dates',
                              style: theme.textTheme.bodyMedium),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: theme.colorScheme.outline),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove),
                            onPressed: _seats > 1
                                ? () => setState(() => _seats--)
                                : null,
                          ),
                          Text('$_seats',
                              style: theme.textTheme.titleMedium),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: _seats < 8
                                ? () => setState(() => _seats++)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _search,
                    icon: const Icon(Icons.search),
                    label: const Text('Rechercher'),
                  ),
                ),
              ],
            ),
          ),

          // Résultats
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : !_searched
                    ? const Center(child: Text('Entrez un départ et une arrivée'))
                    : _results.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.search_off, size: 64, color: Colors.grey),
                                SizedBox(height: 12),
                                Text('Aucun trajet trouvé'),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _results.length,
                            itemBuilder: (context, i) => TripCard(
                              trip: _results[i],
                              onTap: () => context.go('/trips/${_results[i].id}'),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

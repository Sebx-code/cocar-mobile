import 'package:flutter/material.dart';
import '../../models/vehicle.dart';
import '../../services/vehicle_service.dart';

class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key});
  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  List<UserVehicle> _vehicles = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final vehicles = await VehicleService.getMyVehicles();
      if (mounted) setState(() { _vehicles = vehicles; _loading = false; });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showAddEditDialog({UserVehicle? vehicle}) async {
    final brandCtrl = TextEditingController(text: vehicle?.brand ?? '');
    final modelCtrl = TextEditingController(text: vehicle?.model ?? '');
    final colorCtrl = TextEditingController(text: vehicle?.color ?? '');
    final regCtrl = TextEditingController(text: vehicle?.registrationNumber ?? '');
    final yearCtrl = TextEditingController(text: vehicle?.year?.toString() ?? '');
    final seatsCtrl = TextEditingController(text: vehicle?.seats.toString() ?? '4');
    bool isDefault = vehicle?.isDefault ?? false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(vehicle == null ? 'Ajouter un véhicule' : 'Modifier le véhicule',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(controller: brandCtrl,
                  decoration: const InputDecoration(labelText: 'Marque *', prefixIcon: Icon(Icons.directions_car))),
              const SizedBox(height: 10),
              TextField(controller: modelCtrl,
                  decoration: const InputDecoration(labelText: 'Modèle', prefixIcon: Icon(Icons.car_repair))),
              const SizedBox(height: 10),
              TextField(controller: colorCtrl,
                  decoration: const InputDecoration(labelText: 'Couleur *', prefixIcon: Icon(Icons.color_lens))),
              const SizedBox(height: 10),
              TextField(controller: regCtrl,
                  decoration: const InputDecoration(labelText: 'Immatriculation *', prefixIcon: Icon(Icons.badge))),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: yearCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Année', prefixIcon: Icon(Icons.calendar_today)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: seatsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Places', prefixIcon: Icon(Icons.event_seat)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    if (brandCtrl.text.isEmpty || colorCtrl.text.isEmpty || regCtrl.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Remplissez les champs obligatoires')));
                      return;
                    }
                    Navigator.pop(ctx);
                    try {
                      final data = {
                        'brand': brandCtrl.text.trim(),
                        'model': modelCtrl.text.trim().isEmpty ? null : modelCtrl.text.trim(),
                        'color': colorCtrl.text.trim(),
                        'registration_number': regCtrl.text.trim().toUpperCase(),
                        'year': int.tryParse(yearCtrl.text),
                        'seats': int.tryParse(seatsCtrl.text) ?? 4,
                        'is_default': isDefault,
                      };
                      if (vehicle == null) {
                        await VehicleService.createVehicle(data);
                      } else {
                        await VehicleService.updateVehicle(vehicle.id, data);
                      }
                      _load();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(vehicle == null ? 'Véhicule ajouté !' : 'Véhicule mis à jour !')));
                      }
                    } catch (e) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
                    }
                  },
                  child: Text(vehicle == null ? 'Ajouter' : 'Mettre à jour'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _delete(UserVehicle v) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le véhicule'),
        content: Text('Supprimer ${v.brand} ${v.model ?? ''} ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await VehicleService.deleteVehicle(v.id);
        _load();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mes véhicules')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _vehicles.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.directions_car_outlined, size: 64, color: theme.colorScheme.outline),
                          const SizedBox(height: 12),
                          const Text('Aucun véhicule enregistré'),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () => _showAddEditDialog(),
                            child: const Text('Ajouter un véhicule'),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _vehicles.length,
                      itemBuilder: (ctx, i) {
                        final v = _vehicles[i];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.directions_car, size: 28),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text('${v.brand} ${v.model ?? ''}',
                                                  style: theme.textTheme.titleMedium
                                                      ?.copyWith(fontWeight: FontWeight.bold)),
                                              if (v.isDefault) ...[
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: theme.colorScheme.primary.withValues(alpha: 0.15),
                                                    borderRadius: BorderRadius.circular(10),
                                                  ),
                                                  child: Text('Par défaut',
                                                      style: TextStyle(color: theme.colorScheme.primary, fontSize: 10)),
                                                ),
                                              ],
                                            ],
                                          ),
                                          Text('${v.color} • ${v.registrationNumber}',
                                              style: theme.textTheme.bodySmall),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.event_seat, size: 14),
                                    const SizedBox(width: 4),
                                    Text('${v.seats} places'),
                                    if (v.year != null) ...[
                                      const SizedBox(width: 16),
                                      const Icon(Icons.calendar_today, size: 14),
                                      const SizedBox(width: 4),
                                      Text('${v.year}'),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    if (!v.isDefault)
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () async {
                                            await VehicleService.setDefaultVehicle(v.id);
                                            _load();
                                          },
                                          child: const Text('Définir par défaut'),
                                        ),
                                      ),
                                    if (!v.isDefault) const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => _showAddEditDialog(vehicle: v),
                                        icon: const Icon(Icons.edit, size: 16),
                                        label: const Text('Modifier'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                                      onPressed: () => _delete(v),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}

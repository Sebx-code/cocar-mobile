import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../providers/auth_provider.dart';


class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  bool _editing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _nameCtrl.text = user?.name ?? '';
    _phoneCtrl.text = user?.phone ?? '';
    _bioCtrl.text = user?.bio ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadAvatar() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 512);
    if (img == null) return;
    final bytes = await img.readAsBytes();
    final ext = img.path.split('.').last;
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    await auth.uploadAvatar(bytes, ext);
    if (mounted && auth.error == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Avatar mis à jour !')));
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateProfile({
      'name': _nameCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'bio': _bioCtrl.text.trim(),
    });
    if (mounted) {
      setState(() { _saving = false; _editing = false; });
      if (ok) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil mis à jour !')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon Profil'),
        actions: [
          if (!_editing)
            IconButton(icon: const Icon(Icons.edit), onPressed: () => setState(() => _editing = true))
          else ...[
            TextButton(onPressed: () => setState(() => _editing = false), child: const Text('Annuler')),
            TextButton(onPressed: _saving ? null : _save, child: _saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Sauver')),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Avatar
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 55,
                    backgroundImage: user?.avatar != null ? NetworkImage(user!.avatar!) : null,
                    child: user?.avatar == null
                        ? Text(user?.name.substring(0, 1) ?? '?', style: const TextStyle(fontSize: 40))
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: _pickAndUploadAvatar,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Crédibilité
            if (user != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) => Icon(
                  i < user.credibilityStars ? Icons.star : Icons.star_border,
                  color: Colors.amber, size: 20,
                )),
              ),
              Text('${user.credibilityPoints} points de crédibilité',
                  style: theme.textTheme.bodySmall),
              const SizedBox(height: 20),
            ],

            // Stats
            Row(
              children: [
                _StatTile(label: 'Trajets conducteur', value: '${user?.totalTripsAsDriver ?? 0}'),
                _StatTile(label: 'Trajets passager', value: '${user?.totalTripsAsPassenger ?? 0}'),
                _StatTile(label: 'Note', value: user?.rating.toStringAsFixed(1) ?? '—'),
              ],
            ),
            const SizedBox(height: 24),

            // Formulaire
            TextFormField(
              controller: _nameCtrl,
              enabled: _editing,
              decoration: const InputDecoration(labelText: 'Nom complet', prefixIcon: Icon(Icons.person)),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneCtrl,
              enabled: _editing,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Téléphone', prefixIcon: Icon(Icons.phone)),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bioCtrl,
              enabled: _editing,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Bio', prefixIcon: Icon(Icons.notes), alignLabelWithHint: true),
            ),
            const SizedBox(height: 24),

            // Infos compte
            Card(
              child: Column(
                children: [
                  ListTile(leading: const Icon(Icons.email), title: Text(user?.email ?? ''), subtitle: const Text('Email')),
                  ListTile(
                    leading: Icon(user?.isVerified == true ? Icons.verified : Icons.verified_outlined,
                        color: user?.isVerified == true ? Colors.green : null),
                    title: Text(user?.isVerified == true ? 'Compte vérifié' : 'Non vérifié'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Navigation rapide
            Card(
              child: Column(
                children: [
                  ListTile(leading: const Icon(Icons.directions_car), title: const Text('Mes véhicules'), trailing: const Icon(Icons.chevron_right), onTap: () => context.go('/vehicles')),
                  ListTile(leading: const Icon(Icons.settings), title: const Text('Paramètres'), trailing: const Icon(Icons.chevron_right), onTap: () => context.go('/settings')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  const _StatTile({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            children: [
              Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}

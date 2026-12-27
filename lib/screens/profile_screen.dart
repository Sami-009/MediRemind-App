import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/profile.dart';
import '../providers/app_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _age;
  late final TextEditingController _contact;

  @override
  void initState() {
    super.initState();
    final p = context.read<AppProvider>().profile;
    _name = TextEditingController(text: p.name);
    _age = TextEditingController(text: p.age);
    _contact = TextEditingController(text: p.emergencyContact);
  }
  @override
  void dispose() { _name.dispose(); _age.dispose(); _contact.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await context.read<AppProvider>().saveProfile(UserProfile(name: _name.text.trim(), age: _age.text.trim(), emergencyContact: _contact.text.trim()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved.'), behavior: SnackBarBehavior.floating));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Form(key: _form, child: ListView(padding: const EdgeInsets.all(16), children: [
        TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Name'), textCapitalization: TextCapitalization.words),
        const SizedBox(height: 12),
        TextFormField(controller: _age, decoration: const InputDecoration(labelText: 'Age'), keyboardType: TextInputType.number,
          validator: (v) { if (v==null || v.trim().isEmpty) return null; final n=int.tryParse(v.trim()); if (n==null || n<=0 || n>120) return 'Enter a valid age'; return null; }),
        const SizedBox(height: 12),
        TextFormField(controller: _contact, decoration: const InputDecoration(labelText: 'Emergency contact (phone)'), keyboardType: TextInputType.phone),
        const SizedBox(height: 20),
        FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save_outlined), label: const Text('Save profile')),
      ])),
    );
  }
}

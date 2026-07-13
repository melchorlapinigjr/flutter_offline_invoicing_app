import 'package:flutter/material.dart';

import '../data/client_repository.dart';
import '../models/client.dart';

class ClientEditScreen extends StatefulWidget {
  const ClientEditScreen({super.key, this.client});

  final Client? client;

  @override
  State<ClientEditScreen> createState() => _ClientEditScreenState();
}

class _ClientEditScreenState extends State<ClientEditScreen> {
  final _repository = ClientRepository();
  final _formKey = GlobalKey<FormState>();

  late final _nameController = TextEditingController(text: widget.client?.name ?? '');
  late final _companyController = TextEditingController(text: widget.client?.companyName ?? '');
  late final _ceoController = TextEditingController(text: widget.client?.ceoName ?? '');
  late final _addressController = TextEditingController(text: widget.client?.address ?? '');
  late final _cityStateController = TextEditingController(text: widget.client?.cityState ?? '');
  late final _countryController = TextEditingController(text: widget.client?.country ?? '');

  bool get _isEditing => widget.client != null;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final client = Client(
      id: widget.client?.id,
      name: _nameController.text.trim(),
      companyName: _companyController.text.trim(),
      ceoName: _ceoController.text.trim(),
      address: _addressController.text.trim(),
      cityState: _cityStateController.text.trim(),
      country: _countryController.text.trim(),
    );
    if (_isEditing) {
      await _repository.update(client);
    } else {
      await _repository.create(client);
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _companyController.dispose();
    _ceoController.dispose();
    _addressController.dispose();
    _cityStateController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Client' : 'New Client')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Client Name', border: OutlineInputBorder()),
              validator: (value) => (value == null || value.trim().isEmpty) ? 'Client Name is required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _companyController,
              decoration: const InputDecoration(labelText: 'Company Name', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ceoController,
              decoration: const InputDecoration(labelText: 'CEO Name', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(labelText: 'Address', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cityStateController,
              decoration: const InputDecoration(labelText: 'City, State', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _countryController,
              decoration: const InputDecoration(labelText: 'Country', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}

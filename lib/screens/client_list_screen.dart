import 'package:flutter/material.dart';

import '../data/client_repository.dart';
import '../models/client.dart';
import 'client_edit_screen.dart';

class ClientListScreen extends StatefulWidget {
  const ClientListScreen({super.key});

  @override
  State<ClientListScreen> createState() => _ClientListScreenState();
}

class _ClientListScreenState extends State<ClientListScreen> {
  final _repository = ClientRepository();
  late Future<List<Client>> _clientsFuture;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _clientsFuture = _repository.getAll();
  }

  Future<void> _openEditor([Client? client]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ClientEditScreen(client: client)),
    );
    if (changed == true) setState(_refresh);
  }

  Future<void> _delete(Client client) async {
    await _repository.delete(client.id!);
    setState(_refresh);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Clients')),
      body: FutureBuilder<List<Client>>(
        future: _clientsFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final clients = snapshot.data!;
          if (clients.isEmpty) {
            return const Center(child: Text('No clients yet. Tap + to add one.'));
          }
          return ListView.builder(
            itemCount: clients.length,
            itemBuilder: (context, index) {
              final client = clients[index];
              return Dismissible(
                key: ValueKey(client.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Theme.of(context).colorScheme.error,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (_) => _delete(client),
                child: ListTile(
                  title: Text(client.name),
                  subtitle: client.companyName.isNotEmpty ? Text(client.companyName) : null,
                  onTap: () => _openEditor(client),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'client_list_fab',
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

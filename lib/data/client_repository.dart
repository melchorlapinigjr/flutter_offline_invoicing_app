import '../models/client.dart';
import 'database_helper.dart';

class ClientRepository {
  Future<List<Client>> getAll() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('clients', orderBy: 'name COLLATE NOCASE ASC');
    return rows.map(Client.fromMap).toList();
  }

  Future<Client?> getById(int id) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('clients', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Client.fromMap(rows.first);
  }

  Future<Client> create(Client client) async {
    final db = await DatabaseHelper.instance.database;
    final id = await db.insert('clients', client.toMap()..remove('id'));
    return Client(
      id: id,
      name: client.name,
      companyName: client.companyName,
      address: client.address,
      cityState: client.cityState,
      country: client.country,
    );
  }

  Future<void> update(Client client) async {
    final db = await DatabaseHelper.instance.database;
    await db.update('clients', client.toMap(), where: 'id = ?', whereArgs: [client.id]);
  }

  Future<void> delete(int id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('clients', where: 'id = ?', whereArgs: [id]);
  }
}

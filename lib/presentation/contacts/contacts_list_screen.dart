import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_crm/core/services/database_service_unified.dart';
import 'package:mini_crm/data/models/contact.dart';
import 'package:mini_crm/presentation/shared/providers/language_provider.dart';
import 'contact_form_screen.dart';

class ContactsListScreen extends StatefulWidget {
  const ContactsListScreen({Key? key}) : super(key: key);

  @override
  _ContactsListScreenState createState() => _ContactsListScreenState();
}

class _ContactsListScreenState extends State<ContactsListScreen> {
  List<Contact> _contacts = [];
  List<Contact> _filteredContacts = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    try {
      final contacts = await DatabaseService().getContacts();
      setState(() {
        _contacts = contacts;
        _filteredContacts = contacts;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading contacts: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _filterContacts(String query) {
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredContacts = _contacts;
      } else {
        _filteredContacts = _contacts.where((contact) {
          final nameMatch = contact.name.toLowerCase().contains(query.toLowerCase());
          final companyMatch = contact.company?.toLowerCase().contains(query.toLowerCase()) ?? false;
          final emailMatch = contact.email?.toLowerCase().contains(query.toLowerCase()) ?? false;
          return nameMatch || companyMatch || emailMatch;
        }).toList();
      }
    });
  }

  Future<void> _deleteContact(int id) async {
    try {
      await DatabaseService().deleteContact(id);
      await _loadContacts();
    } catch (e) {
      print('Error deleting contact: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.getText('Contactos', 'Contacts')),
        actions: [
          IconButton(
            icon: Icon(Icons.add),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ContactFormScreen()),
              ).then((_) => _loadContacts());
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              onChanged: _filterContacts,
              decoration: InputDecoration(
                labelText: languageProvider.getText('Buscar contactos...', 'Search contacts...'),
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : _filteredContacts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off, size: 64, color: Colors.grey),
                            SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty
                                  ? languageProvider.getText('No hay contactos\nPresiona + para agregar uno', 'No contacts\nPress + to add one')
                                  : languageProvider.getText('No se encontraron contactos\npara "$_searchQuery"', 'No contacts found\nfor "$_searchQuery"'),
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 16, color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filteredContacts.length,
                        itemBuilder: (context, index) {
                          final contact = _filteredContacts[index];
                          return ListTile(
                            leading: CircleAvatar(
                              child: Text(contact.name[0]),
                            ),
                            title: Text(contact.name),
                            subtitle: Text(contact.email ?? languageProvider.getText('Sin email', 'No email')),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(contact.company ?? ''),
                                IconButton(
                                  icon: Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => _deleteContact(contact.id!),
                                ),
                              ],
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ContactFormScreen(contact: contact),
                                ),
                              ).then((_) => _loadContacts());
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
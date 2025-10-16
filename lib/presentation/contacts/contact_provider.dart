import 'package:flutter/material.dart';
import '../../data/models/contact.dart';
import 'package:mini_crm/core/services/database_service_unified.dart';

class ContactProvider with ChangeNotifier {
  List<Contact> _contacts = [];
  List<Contact> _filteredContacts = [];
  bool _isLoading = false;
  String _searchQuery = '';

  List<Contact> get contacts => _filteredContacts;
  bool get isLoading => _isLoading;

  ContactProvider() {
    loadContacts();
  }

  Future<void> loadContacts() async {
    _isLoading = true;
    notifyListeners();

    try {
      _contacts = await DatabaseService().getContacts();
      _applySearchFilter();
    } catch (e) {
      print('Error loading contacts: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addContact(Contact contact) async {
    try {
      await DatabaseService().insertContact(contact);
      await loadContacts();
    } catch (e) {
      print('Error adding contact: $e');
      rethrow;
    }
  }

  Future<void> updateContact(Contact contact) async {
    try {
      await DatabaseService().updateContact(contact);
      await loadContacts();
    } catch (e) {
      print('Error updating contact: $e');
      rethrow;
    }
  }

  Future<void> deleteContact(int id) async {
    try {
      await DatabaseService().deleteContact(id);
      await loadContacts();
    } catch (e) {
      print('Error deleting contact: $e');
      rethrow;
    }
  }

  void searchContacts(String query) {
    _searchQuery = query;
    _applySearchFilter();
  }

  void _applySearchFilter() {
    if (_searchQuery.isEmpty) {
      _filteredContacts = _contacts;
    } else {
      _filteredContacts = _contacts.where((contact) {
        final name = contact.name.toLowerCase();
        final company = contact.company?.toLowerCase() ?? '';
        final email = contact.email?.toLowerCase() ?? '';
        final query = _searchQuery.toLowerCase();
        
        return name.contains(query) || 
               company.contains(query) || 
               email.contains(query);
      }).toList();
    }
    notifyListeners();
  }
}

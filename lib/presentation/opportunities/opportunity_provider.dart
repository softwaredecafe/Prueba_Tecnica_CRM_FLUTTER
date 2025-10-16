import 'package:flutter/material.dart';
import '../../data/models/opportunity.dart';
import '../../data/models/contact.dart';
import 'package:mini_crm/core/services/database_service_unified.dart';

class OpportunityProvider with ChangeNotifier {
  List<Opportunity> _opportunities = [];
  List<Opportunity> _filteredOpportunities = [];
  List<Contact> _contacts = [];
  bool _isLoading = false;
  String _searchQuery = '';
  OpportunityStage? _filterStage;
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;

  List<Opportunity> get opportunities => _filteredOpportunities;
  List<Contact> get contacts => _contacts;
  bool get isLoading => _isLoading;

  OpportunityProvider() {
    loadOpportunities();
    loadContacts();
  }

  Future<void> loadOpportunities() async {
    _isLoading = true;
    notifyListeners();

    try {
      _opportunities = await DatabaseService().getOpportunities();
      _applyFilters();
    } catch (e) {
      print('Error loading opportunities: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadContacts() async {
    try {
      _contacts = await DatabaseService().getContacts();
    } catch (e) {
      print('Error loading contacts: $e');
    }
  }

  Future<void> addOpportunity(Opportunity opportunity) async {
    try {
      await DatabaseService().insertOpportunity(opportunity);
      await loadOpportunities();
    } catch (e) {
      print('Error adding opportunity: $e');
      rethrow;
    }
  }

  Future<void> updateOpportunity(Opportunity opportunity) async {
    try {
      await DatabaseService().updateOpportunity(opportunity);
      await loadOpportunities();
    } catch (e) {
      print('Error updating opportunity: $e');
      rethrow;
    }
  }

  Future<void> updateOpportunityStage(int id, OpportunityStage stage) async {
    try {
      await DatabaseService().updateOpportunityStage(id, stage);
      await loadOpportunities();
    } catch (e) {
      print('Error updating opportunity stage: $e');
      rethrow;
    }
  }

  void searchOpportunities(String query) {
    _searchQuery = query;
    _applyFilters();
  }

  void setStageFilter(OpportunityStage? stage) {
    _filterStage = stage;
    _applyFilters();
  }

  void setDateFilter(DateTime? startDate, DateTime? endDate) {
    _filterStartDate = startDate;
    _filterEndDate = endDate;
    _applyFilters();
  }

  void clearFilters() {
    _searchQuery = '';
    _filterStage = null;
    _filterStartDate = null;
    _filterEndDate = null;
    _applyFilters();
  }

  void _applyFilters() {
    List<Opportunity> filtered = _opportunities;

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((opportunity) {
        final title = opportunity.title.toLowerCase();
        final query = _searchQuery.toLowerCase();
        return title.contains(query);
      }).toList();
    }

    if (_filterStage != null) {
      filtered = filtered.where((opportunity) => opportunity.stage == _filterStage).toList();
    }

    if (_filterStartDate != null) {
      filtered = filtered.where((opportunity) => 
        opportunity.closeDate.isAfter(_filterStartDate!)).toList();
    }

    if (_filterEndDate != null) {
      filtered = filtered.where((opportunity) => 
        opportunity.closeDate.isBefore(_filterEndDate!)).toList();
    }

    _filteredOpportunities = filtered;
    notifyListeners();
  }

  String getContactName(int contactId) {
    final contact = _contacts.firstWhere((c) => c.id == contactId, orElse: () => Contact(name: 'Unknown'));
    return contact.name;
  }

  List<Opportunity> getOpportunitiesByStage(OpportunityStage stage) {
    return _opportunities.where((opp) => opp.stage == stage).toList();
  }
}

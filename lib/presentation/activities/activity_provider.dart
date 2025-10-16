import 'package:flutter/material.dart';
import '../../data/models/activity.dart';
import '../../data/models/contact.dart';
import '../../data/models/opportunity.dart';
import 'package:mini_crm/core/services/database_service_unified.dart';
import '../../core/services/notification_service.dart';

class ActivityProvider with ChangeNotifier {
  List<Activity> _activities = [];
  List<Activity> _filteredActivities = [];
  List<Contact> _contacts = [];
  List<Opportunity> _opportunities = [];
  bool _isLoading = false;
  String _searchQuery = '';
  ActivityType? _filterType;

  List<Activity> get activities => _filteredActivities;
  List<Contact> get contacts => _contacts;
  List<Opportunity> get opportunities => _opportunities;
  bool get isLoading => _isLoading;

  ActivityProvider() {
    loadActivities();
    loadContacts();
    loadOpportunities();
  }

  Future<void> loadActivities() async {
    _isLoading = true;
    notifyListeners();

    try {
      _activities = await DatabaseService().getActivities();
      _applyFilters();
    } catch (e) {
      print('Error loading activities: $e');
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

  Future<void> loadOpportunities() async {
    try {
      _opportunities = await DatabaseService().getOpportunities();
    } catch (e) {
      print('Error loading opportunities: $e');
    }
  }

  Future<void> addActivity(Activity activity) async {
    try {
      final id = await DatabaseService().insertActivity(activity);
      final newActivity = activity.copyWith(id: id);
      
      if (activity.dueAt != null && activity.notify) {
        await NotificationService().scheduleFromActivity(
          id: newActivity.id ?? DateTime.now().millisecondsSinceEpoch,
          activityType: _activityTypeToString(activity.type),
          content: activity.content,
          dueAt: activity.dueAt!,
        );
      }
      
      await loadActivities();
    } catch (e) {
      print('Error adding activity: $e');
      rethrow;
    }
  }

  Future<void> updateActivity(Activity activity) async {
    try {
      if (activity.id != null) {
        await NotificationService().cancelNotification(activity.id!);
      }
      
      await DatabaseService().updateActivity(activity);
      
      if (activity.dueAt != null && activity.notify) {
        await NotificationService().scheduleFromActivity(
          id: activity.id ?? DateTime.now().millisecondsSinceEpoch,
          activityType: _activityTypeToString(activity.type),
          content: activity.content,
          dueAt: activity.dueAt!,
        );
      }
      
      await loadActivities();
    } catch (e) {
      print('Error updating activity: $e');
      rethrow;
    }
  }

  Future<void> deleteActivity(int id) async {
    try {
      await DatabaseService().deleteActivity(id);
      await loadActivities();
    } catch (e) {
      print('Error deleting activity: $e');
      rethrow;
    }
  }

  void searchActivities(String query) {
    _searchQuery = query;
    _applyFilters();
  }

  void setTypeFilter(ActivityType? type) {
    _filterType = type;
    _applyFilters();
  }

  void clearFilters() {
    _searchQuery = '';
    _filterType = null;
    _applyFilters();
  }

  void _applyFilters() {
    List<Activity> filtered = _activities;

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((activity) {
        final content = activity.content.toLowerCase();
        final query = _searchQuery.toLowerCase();
        return content.contains(query);
      }).toList();
    }

    if (_filterType != null) {
      filtered = filtered.where((activity) => activity.type == _filterType).toList();
    }

    _filteredActivities = filtered;
    notifyListeners();
  }

  String getContactName(int? contactId) {
    if (contactId == null) return 'N/A';
    final contact = _contacts.firstWhere(
      (c) => c.id == contactId, 
      orElse: () => Contact(name: 'Unknown')
    );
    return contact.name;
  }

  String getOpportunityTitle(int? opportunityId) {
    if (opportunityId == null) return 'N/A';
    final opportunity = _opportunities.firstWhere(
      (o) => o.id == opportunityId, 
      orElse: () => Opportunity(
        title: 'Unknown',
        contactId: 0,
        amount: 0,
        probability: 0,
        closeDate: DateTime.now(),
        stage: OpportunityStage.newStage,
      )
    );
    return opportunity.title;
  }

  String _activityTypeToString(ActivityType type) {
    switch (type) {
      case ActivityType.note:
        return 'note';
      case ActivityType.call:
        return 'call';
      case ActivityType.meeting:
        return 'meeting';
      default:
        return 'note';
    }
  }

  List<Activity> getActivitiesForContact(int contactId) {
    return _activities.where((activity) => activity.contactId == contactId).toList();
  }

  List<Activity> getActivitiesForOpportunity(int opportunityId) {
    return _activities.where((activity) => activity.opportunityId == opportunityId).toList();
  }

  List<Activity> getUpcomingActivities() {
    final now = DateTime.now();
    final nextWeek = now.add(Duration(days: 7));
    
    return _activities.where((activity) {
      if (activity.dueAt == null) return false;
      return activity.dueAt!.isAfter(now) && activity.dueAt!.isBefore(nextWeek);
    }).toList();
  }

  List<Activity> getOverdueActivities() {
    final now = DateTime.now();
    
    return _activities.where((activity) {
      if (activity.dueAt == null) return false;
      return activity.dueAt!.isBefore(now);
    }).toList();
  }
}

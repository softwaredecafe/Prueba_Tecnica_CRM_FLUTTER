import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_crm/core/services/database_service_unified.dart';
import 'package:mini_crm/data/models/activity.dart';
import 'package:mini_crm/data/models/contact.dart';
import 'package:mini_crm/data/models/opportunity.dart';
import 'package:mini_crm/presentation/shared/providers/language_provider.dart';
import 'activity_form_screen.dart';

class ActivitiesScreen extends StatefulWidget {
  const ActivitiesScreen({Key? key}) : super(key: key);

  @override
  _ActivitiesScreenState createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  List<Activity> _activities = [];
  List<Contact> _contacts = [];
  List<Opportunity> _opportunities = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final activities = await DatabaseService().getActivities();
      final contacts = await DatabaseService().getContacts();
      final opportunities = await DatabaseService().getOpportunities();
      setState(() {
        _activities = activities;
        _contacts = contacts;
        _opportunities = opportunities;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  String _getContactName(int? contactId) {
    if (contactId == null) {
      final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      return languageProvider.getText('Sin contacto', 'No contact');
    }
    final contact = _contacts.firstWhere((c) => c.id == contactId, orElse: () => Contact(name: 'Desconocido', email: '', phone: '', createdAt: DateTime.now(), updatedAt: DateTime.now()));
    return contact.name;
  }

  String _getOpportunityTitle(int? opportunityId) {
    if (opportunityId == null) {
      final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      return languageProvider.getText('Sin oportunidad', 'No opportunity');
    }
    final opportunity = _opportunities.firstWhere((o) => o.id == opportunityId, orElse: () => Opportunity(title: 'Desconocida', contactId: 0, amount: 0, probability: 0, closeDate: DateTime.now(), stage: OpportunityStage.newStage));
    return opportunity.title;
  }

  String _getTypeName(ActivityType type, LanguageProvider languageProvider) {
    switch (type) {
      case ActivityType.note:
        return languageProvider.getText('Nota', 'Note');
      case ActivityType.call:
        return languageProvider.getText('Llamada', 'Call');
      case ActivityType.meeting:
        return languageProvider.getText('Reunión', 'Meeting');
    }
  }

  IconData _getTypeIcon(ActivityType type) {
    switch (type) {
      case ActivityType.note:
        return Icons.note;
      case ActivityType.call:
        return Icons.phone;
      case ActivityType.meeting:
        return Icons.people;
    }
  }

  Color _getTypeColor(ActivityType type) {
    switch (type) {
      case ActivityType.note:
        return Colors.blue;
      case ActivityType.call:
        return Colors.green;
      case ActivityType.meeting:
        return Colors.orange;
    }
  }

  Future<void> _deleteActivity(int id) async {
    try {
      await DatabaseService().deleteActivity(id);
      await _loadData();
    } catch (e) {
      print('Error deleting activity: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.getText('Actividades', 'Activities')),
        actions: [
          IconButton(
            icon: Icon(Icons.add),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ActivityFormScreen()),
              ).then((_) => _loadData());
            },
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _activities.isEmpty
              ? Center(
                  child: Text(
                    languageProvider.getText('No hay actividades\nPresiona + para agregar una', 'No activities\nPress + to add one'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  itemCount: _activities.length,
                  itemBuilder: (context, index) {
                    final activity = _activities[index];
                    return Card(
                      margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _getTypeColor(activity.type),
                          child: Icon(_getTypeIcon(activity.type), color: Colors.white, size: 20),
                        ),
                        title: Text(activity.content),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_getTypeName(activity.type, languageProvider)),
                            if (activity.contactId != null) 
                              Text('${languageProvider.getText('Contacto', 'Contact')}: ${_getContactName(activity.contactId)}'),
                            if (activity.opportunityId != null) 
                              Text('${languageProvider.getText('Oportunidad', 'Opportunity')}: ${_getOpportunityTitle(activity.opportunityId)}'),
                            if (activity.dueAt != null) 
                              Text('${languageProvider.getText('Vence', 'Due')}: ${activity.dueAt!.day}/${activity.dueAt!.month}/${activity.dueAt!.year}'),
                            if (activity.notify) 
                              Text('🔔 ${languageProvider.getText('Recordatorio activado', 'Reminder active')}', style: TextStyle(color: Colors.green)),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (activity.dueAt != null && activity.dueAt!.isBefore(DateTime.now()))
                              Icon(Icons.warning, color: Colors.red),
                            IconButton(
                              icon: Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteActivity(activity.id!),
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ActivityFormScreen(activity: activity),
                            ),
                          ).then((_) => _loadData());
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
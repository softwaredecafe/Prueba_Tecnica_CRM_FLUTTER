import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_crm/core/services/database_service_unified.dart';
import 'package:mini_crm/data/models/activity.dart';
import 'package:mini_crm/data/models/contact.dart';
import 'package:mini_crm/data/models/opportunity.dart';
import 'package:mini_crm/presentation/shared/providers/language_provider.dart';

class ActivityFormScreen extends StatefulWidget {
  final Activity? activity;

  const ActivityFormScreen({Key? key, this.activity}) : super(key: key);

  @override
  _ActivityFormScreenState createState() => _ActivityFormScreenState();
}

class _ActivityFormScreenState extends State<ActivityFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contentController = TextEditingController();
  
  List<Contact> _contacts = [];
  List<Opportunity> _opportunities = [];
  ActivityType _selectedType = ActivityType.note;
  int? _selectedContactId;
  int? _selectedOpportunityId;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _notify = false;
  
  bool _isLoading = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadData();
    if (widget.activity != null) {
      _contentController.text = widget.activity!.content;
      _selectedType = widget.activity!.type;
      _selectedContactId = widget.activity!.contactId;
      _selectedOpportunityId = widget.activity!.opportunityId;
      _selectedDate = widget.activity!.dueAt;
      _notify = widget.activity!.notify;
      
      _validateSelectedDate();
    }
  }

  void _validateSelectedDate() {
    if (_selectedDate != null && _selectedDate!.isBefore(DateTime.now())) {
      _selectedDate = null;
      _selectedTime = null;
    }
  }

  Future<void> _loadData() async {
    try {
      final contacts = await DatabaseService().getContacts();
      final opportunities = await DatabaseService().getOpportunities();
      
      setState(() {
        _contacts = contacts;
        _opportunities = opportunities;
      });
    } catch (e) {
      print('Error loading data: $e');
    }
  }

  Future<void> _selectDateTime(BuildContext context) async {
    final now = DateTime.now();
    
    DateTime initialDate = _selectedDate ?? now;
    if (initialDate.isBefore(now)) {
      initialDate = now;
    }

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: now,
      lastDate: DateTime(2101),
    );
    
    if (pickedDate != null) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: _selectedTime ?? TimeOfDay.now(),
      );
      
      if (pickedTime != null) {
        setState(() {
          _selectedDate = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  Future<void> _saveActivity() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final activity = Activity(
        id: widget.activity?.id,
        type: _selectedType,
        content: _contentController.text.trim(),
        contactId: _selectedContactId,
        opportunityId: _selectedOpportunityId,
        dueAt: _notify ? _selectedDate : null,
        notify: _notify,
      );

      if (widget.activity == null) {
        await DatabaseService().insertActivity(activity);
      } else {
        await DatabaseService().updateActivity(activity);
      }

      Navigator.pop(context);
      
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Widget _buildCustomDropdown({
    required String label,
    required int? value,
    required List<DropdownMenuItem<int?>> items,
    required Function(int?) onChanged,
  }) {
    final uniqueItems = <DropdownMenuItem<int?>>[];
    final seenValues = <int?>{};
    
    for (final item in items) {
      if (!seenValues.contains(item.value)) {
        seenValues.add(item.value);
        uniqueItems.add(item);
      } else {
        print('🔄 Dropdown duplicado removido: ${item.value}');
      }
    }

    int? safeValue = value;
    if (value != null && !seenValues.contains(value)) {
      safeValue = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          onChanged(null);
        }
      });
    }

    return DropdownButtonFormField<int?>(
      value: safeValue,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(),
      ),
      items: uniqueItems,
      onChanged: (newValue) {
        onChanged(newValue);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.activity == null 
          ? languageProvider.getText('Nueva Actividad', 'New Activity')
          : languageProvider.getText('Editar Actividad', 'Edit Activity')),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _contentController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: languageProvider.getText('Descripción *', 'Description *'),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return languageProvider.getText('La descripción es obligatoria', 'Description is required');
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              DropdownButtonFormField<ActivityType>(
                value: _selectedType,
                decoration: InputDecoration(
                  labelText: languageProvider.getText('Tipo *', 'Type *'),
                  border: OutlineInputBorder(),
                ),
                items: ActivityType.values.map((type) {
                  String typeName = _getTypeName(type, languageProvider);
                  return DropdownMenuItem<ActivityType>(
                    value: type,
                    child: Text(typeName),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedType = value!;
                  });
                },
              ),
              SizedBox(height: 16),
              _buildCustomDropdown(
                label: languageProvider.getText('Contacto (opcional)', 'Contact (optional)'),
                value: _selectedContactId,
                items: [
                  DropdownMenuItem<int?>(
                    value: null,
                    child: Text(languageProvider.getText('Sin contacto', 'No contact')),
                  ),
                  ..._contacts.map((contact) {
                    return DropdownMenuItem<int?>(
                      value: contact.id,
                      child: Text(contact.name),
                    );
                  }).toList(),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedContactId = value;
                  });
                },
              ),
              SizedBox(height: 16),
              _buildCustomDropdown(
                label: languageProvider.getText('Oportunidad (opcional)', 'Opportunity (optional)'),
                value: _selectedOpportunityId,
                items: [
                  DropdownMenuItem<int?>(
                    value: null,
                    child: Text(languageProvider.getText('Sin oportunidad', 'No opportunity')),
                  ),
                  ..._opportunities.map((opportunity) {
                    return DropdownMenuItem<int?>(
                      value: opportunity.id,
                      child: Text(opportunity.title),
                    );
                  }).toList(),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedOpportunityId = value;
                  });
                },
              ),
              SizedBox(height: 16),
              SwitchListTile(
                title: Text(languageProvider.getText('Activar recordatorio', 'Enable reminder')),
                value: _notify,
                onChanged: (value) {
                  setState(() {
                    _notify = value;
                  });
                },
              ),
              if (_notify) ...[
                SizedBox(height: 16),
                InkWell(
                  onTap: () => _selectDateTime(context),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: languageProvider.getText('Fecha y hora recordatorio *', 'Reminder date and time *'),
                      border: OutlineInputBorder(),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_selectedDate != null 
                            ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year} ${_selectedDate!.hour}:${_selectedDate!.minute.toString().padLeft(2, '0')}'
                            : languageProvider.getText('Seleccionar fecha y hora', 'Select date and time')),
                        Icon(Icons.calendar_today),
                      ],
                    ),
                  ),
                ),
                if (_notify && _selectedDate == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      languageProvider.getText('Selecciona fecha y hora para el recordatorio', 'Select date and time for reminder'),
                      style: TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ),
              ],
              SizedBox(height: 20),
              if (_errorMessage.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red[200]!),
                  ),
                  child: Text(_errorMessage, style: TextStyle(color: Colors.red[700])),
                ),
              SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveActivity,
                  child: _isLoading
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(languageProvider.getText('Guardar Actividad', 'Save Activity')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getTypeName(ActivityType type, LanguageProvider languageProvider) {
    switch (type) {
      case ActivityType.note:
        return languageProvider.getText('Nota', 'Note');
      case ActivityType.call:  
        return languageProvider.getText('Llamada', 'Call');
      case ActivityType.meeting:
        return languageProvider.getText('Reunión', 'Meeting');
      default:
        return languageProvider.getText('Actividad', 'Activity');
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
      default:
        return Icons.note;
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
      default:
        return Colors.blue;
    }
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }
}
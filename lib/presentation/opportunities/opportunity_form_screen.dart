import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_crm/core/services/database_service_unified.dart';
import 'package:mini_crm/data/models/opportunity.dart';
import 'package:mini_crm/data/models/contact.dart';
import 'package:mini_crm/presentation/shared/providers/language_provider.dart';

class OpportunityFormScreen extends StatefulWidget {
  final Opportunity? opportunity;

  const OpportunityFormScreen({Key? key, this.opportunity}) : super(key: key);

  @override
  _OpportunityFormScreenState createState() => _OpportunityFormScreenState();
}

class _OpportunityFormScreenState extends State<OpportunityFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _probabilityController = TextEditingController();
  
  List<Contact> _contacts = [];
  int? _selectedContactId;
  DateTime _selectedDate = DateTime.now().add(Duration(days: 30));
  OpportunityStage _selectedStage = OpportunityStage.newStage;
  
  bool _isLoading = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadContacts();
    if (widget.opportunity != null) {
      _titleController.text = widget.opportunity!.title;
      _amountController.text = widget.opportunity!.amount.toString();
      _probabilityController.text = widget.opportunity!.probability.toString();
      _selectedContactId = widget.opportunity!.contactId;
      _selectedDate = widget.opportunity!.closeDate;
      _selectedStage = widget.opportunity!.stage;
    }
  }

  Future<void> _loadContacts() async {
    try {
      final contacts = await DatabaseService().getContacts();
      setState(() {
        _contacts = contacts;
        if (_selectedContactId == null && contacts.isNotEmpty) {
          _selectedContactId = contacts.first.id;
        }
      });
    } catch (e) {
      print('Error loading contacts: $e');
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _saveOpportunity() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedContactId == null) {
      final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      setState(() {
        _errorMessage = languageProvider.getText('Selecciona un contacto', 'Select a contact');
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final opportunity = Opportunity(
        id: widget.opportunity?.id,
        title: _titleController.text.trim(),
        contactId: _selectedContactId!,
        amount: double.parse(_amountController.text),
        probability: int.parse(_probabilityController.text),
        closeDate: _selectedDate,
        stage: _selectedStage,
      );

      if (widget.opportunity == null) {
        await DatabaseService().insertOpportunity(opportunity);
      } else {
        await DatabaseService().updateOpportunity(opportunity);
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

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.opportunity == null 
          ? languageProvider.getText('Nueva Oportunidad', 'New Opportunity')
          : languageProvider.getText('Editar Oportunidad', 'Edit Opportunity')),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: languageProvider.getText('Título *', 'Title *'),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return languageProvider.getText('El título es obligatorio', 'Title is required');
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              DropdownButtonFormField<int>(
                value: _selectedContactId,
                decoration: InputDecoration(
                  labelText: languageProvider.getText('Contacto *', 'Contact *'),
                  border: OutlineInputBorder(),
                ),
                items: _contacts.map((contact) {
                  return DropdownMenuItem<int>(
                    value: contact.id,
                    child: Text(contact.name),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedContactId = value;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return languageProvider.getText('Selecciona un contacto', 'Select a contact');
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: languageProvider.getText('Monto *', 'Amount *'),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return languageProvider.getText('El monto es obligatorio', 'Amount is required');
                  }
                  if (double.tryParse(value) == null) {
                    return languageProvider.getText('Ingresa un monto válido', 'Enter a valid amount');
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _probabilityController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: languageProvider.getText('Probabilidad (%) *', 'Probability (%) *'),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return languageProvider.getText('La probabilidad es obligatoria', 'Probability is required');
                  }
                  final prob = int.tryParse(value);
                  if (prob == null || prob < 0 || prob > 100) {
                    return languageProvider.getText('Ingresa un porcentaje válido (0-100)', 'Enter a valid percentage (0-100)');
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              InkWell(
                onTap: () => _selectDate(context),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: languageProvider.getText('Fecha de cierre *', 'Close Date *'),
                    border: OutlineInputBorder(),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}'),
                      Icon(Icons.calendar_today),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16),
              DropdownButtonFormField<OpportunityStage>(
                value: _selectedStage,
                decoration: InputDecoration(
                  labelText: languageProvider.getText('Etapa *', 'Stage *'),
                  border: OutlineInputBorder(),
                ),
                items: OpportunityStage.values.map((stage) {
                  String stageName = _getStageName(stage, languageProvider);
                  return DropdownMenuItem<OpportunityStage>(
                    value: stage,
                    child: Text(stageName),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedStage = value!;
                  });
                },
              ),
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
                  onPressed: _isLoading ? null : _saveOpportunity,
                  child: _isLoading
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(languageProvider.getText('Guardar Oportunidad', 'Save Opportunity')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getStageName(OpportunityStage stage, LanguageProvider languageProvider) {
    switch (stage) {
      case OpportunityStage.newStage:
        return languageProvider.getText('Nueva', 'New');
      case OpportunityStage.qualified:
        return languageProvider.getText('Calificada', 'Qualified');
      case OpportunityStage.proposal:
        return languageProvider.getText('Propuesta', 'Proposal');
      case OpportunityStage.won:
        return languageProvider.getText('Ganada', 'Won');
      case OpportunityStage.lost:
        return languageProvider.getText('Perdida', 'Lost');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _probabilityController.dispose();
    super.dispose();
  }
}

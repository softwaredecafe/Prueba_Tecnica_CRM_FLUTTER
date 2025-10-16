import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_crm/core/services/database_service_unified.dart';
import 'package:mini_crm/data/models/opportunity.dart';
import 'package:mini_crm/data/models/contact.dart';
import 'package:mini_crm/core/utils/csv_export.dart';
import 'package:mini_crm/presentation/shared/providers/language_provider.dart';
import 'opportunity_form_screen.dart';
import 'kanban_board.dart';

class OpportunitiesScreen extends StatefulWidget {
  const OpportunitiesScreen({Key? key}) : super(key: key);

  @override
  _OpportunitiesScreenState createState() => _OpportunitiesScreenState();
}

class _OpportunitiesScreenState extends State<OpportunitiesScreen> with SingleTickerProviderStateMixin {
  List<Opportunity> _opportunities = [];
  List<Contact> _contacts = [];
  bool _isLoading = true;
  
  List<Opportunity> _filteredOpportunities = [];
  String _searchQuery = '';
  OpportunityStage? _filterStage;
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final opportunities = await DatabaseService().getOpportunities();
      final contacts = await DatabaseService().getContacts();
      setState(() {
        _opportunities = opportunities;
        _contacts = contacts;
        _filteredOpportunities = opportunities;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _filterOpportunities() {
  setState(() {
    _filteredOpportunities = _opportunities.where((opportunity) {
      final titleMatch = opportunity.title.toLowerCase().contains(_searchQuery.toLowerCase());
      final stageMatch = _filterStage == null || opportunity.stage == _filterStage;
      
      final dateMatch = (_filterStartDate == null || opportunity.closeDate.isAfter(_filterStartDate!)) &&
                      (_filterEndDate == null || opportunity.closeDate.isBefore(_filterEndDate!));
      
      return titleMatch && stageMatch && dateMatch;
    }).toList();
  });
}

  void _showFiltersDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final languageProvider = Provider.of<LanguageProvider>(context);
          
          return AlertDialog(
            title: Text(languageProvider.getText('Filtrar Oportunidades', 'Filter Opportunities')),
            content: Container(
              width: double.maxFinite,
              child: ListView(
                shrinkWrap: true,
                children: [
                  DropdownButtonFormField<OpportunityStage?>(
                    value: _filterStage,
                    decoration: InputDecoration(labelText: languageProvider.getText('Etapa', 'Stage')),
                    items: [
                      DropdownMenuItem(value: null, child: Text(languageProvider.getText('Todas las etapas', 'All Stages'))),
                      ...OpportunityStage.values.map((stage) {
                        return DropdownMenuItem(
                          value: stage,
                          child: Text(_getStageName(stage)),
                        );
                      }).toList(),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _filterStage = value;
                      });
                    },
                  ),
                  SizedBox(height: 16),
                  InkWell(
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _filterStartDate ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (date != null) {
                        setState(() {
                          _filterStartDate = date;
                        });
                      }
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(labelText: languageProvider.getText('Fecha cierre desde', 'Close Date from')),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_filterStartDate != null
                              ? '${_filterStartDate!.day}/${_filterStartDate!.month}/${_filterStartDate!.year}'
                              : languageProvider.getText('Seleccionar fecha', 'Select date')),
                          Icon(Icons.calendar_today),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  InkWell(
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _filterEndDate ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (date != null) {
                        setState(() {
                          _filterEndDate = date;
                        });
                      }
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(labelText: languageProvider.getText('Fecha cierre hasta', 'Close Date to')),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_filterEndDate != null
                              ? '${_filterEndDate!.day}/${_filterEndDate!.month}/${_filterEndDate!.year}'
                              : languageProvider.getText('Seleccionar fecha', 'Select date')),
                          Icon(Icons.calendar_today),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  setState(() {
                    _filterStage = null;
                    _filterStartDate = null;
                    _filterEndDate = null;
                  });
                  _filterOpportunities();
                  Navigator.pop(context);
                },
                child: Text(languageProvider.getText('Limpiar', 'Clear')),
              ),
              TextButton(
                onPressed: () {
                  _filterOpportunities();
                  Navigator.pop(context);
                },
                child: Text(languageProvider.getText('Aplicar', 'Apply')),
              ),
            ],
          );
        },
      ),
    );
  }

  String _getContactName(int contactId) {
    final contact = _contacts.firstWhere(
      (c) => c.id == contactId, 
      orElse: () => Contact(id: -1, name: 'Desconocido', email: '', phone: '', createdAt: DateTime.now(), updatedAt: DateTime.now())
    );
    return contact.name;
  }

  String _getStageName(OpportunityStage stage) {
    final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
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

  Color _getStageColor(OpportunityStage stage) {
    switch (stage) {
      case OpportunityStage.newStage:
        return Colors.blue;
      case OpportunityStage.qualified:
        return Colors.green;
      case OpportunityStage.proposal:
        return Colors.orange;
      case OpportunityStage.won:
        return Colors.purple;
      case OpportunityStage.lost:
        return Colors.red;
    }
  }

  Future<void> _exportOpportunitiesToCsv() async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              SizedBox(width: 10),
              Text('Generando CSV...'),
            ],
          ),
          duration: Duration(seconds: 3),
        ),
      );

      final csvContent = await CsvExportService.generateOpportunitiesCsv(
        stage: _filterStage,
        startDate: _filterStartDate,
        endDate: _filterEndDate,
      );
      
      await CsvExportService.saveAndShareCsv(csvContent, 'Oportunidades');
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('CSV exportado exitosamente - Ver consola'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
      
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error exportando CSV: $e'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  Widget _buildListView() {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return _filteredOpportunities.isEmpty
        ? Center(
            child: Text(
              _searchQuery.isEmpty && _filterStage == null && _filterStartDate == null && _filterEndDate == null
                  ? languageProvider.getText('No hay oportunidades\nPresiona + para agregar una', 'No opportunities\nPress + to add one')
                  : languageProvider.getText('No se encontraron oportunidades', 'No opportunities found'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          )
        : ListView.builder(
            itemCount: _filteredOpportunities.length,
            itemBuilder: (context, index) {
              final opportunity = _filteredOpportunities[index];
              
              final closeDate = opportunity.closeDate;

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: _getStageColor(opportunity.stage),
                  child: Text('\$${opportunity.amount.toInt()}', style: TextStyle(fontSize: 10, color: Colors.white)),
                ),
                title: Text(opportunity.title),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_getContactName(opportunity.contactId)),
                    Text('${_getStageName(opportunity.stage)} • ${opportunity.probability}%'),
                  ],
                ),
                trailing: Text('${closeDate.day}/${closeDate.month}'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => OpportunityFormScreen(opportunity: opportunity),
                    ),
                  ).then((_) => _loadData());
                },
              );
            },
          );
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(languageProvider.getText('Oportunidades', 'Opportunities')),
          actions: [
            IconButton(
              icon: Icon(Icons.file_download),
              onPressed: _exportOpportunitiesToCsv,
              tooltip: languageProvider.getText('Exportar CSV', 'Export CSV'),
            ),
            IconButton(
              icon: Icon(Icons.filter_list),
              onPressed: () => _showFiltersDialog(context),
            ),
            IconButton(
              icon: Icon(Icons.add),
              onPressed: () {
                if (_contacts.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(languageProvider.getText('Primero crea al menos un contacto', 'Please create at least one contact first'))),
                  );
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => OpportunityFormScreen()),
                ).then((_) => _loadData());
              },
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(icon: Icon(Icons.list), text: languageProvider.getText('Lista', 'List')),
              Tab(icon: Icon(Icons.dashboard), text: languageProvider.getText('Kanban', 'Kanban')),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: TextField(
                onChanged: (value) {
                  _searchQuery = value;
                  _filterOpportunities();
                },
                decoration: InputDecoration(
                  labelText: languageProvider.getText('Buscar oportunidades...', 'Search opportunities...'),
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _isLoading
                      ? Center(child: CircularProgressIndicator())
                      : _buildListView(),
                  KanbanBoard(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
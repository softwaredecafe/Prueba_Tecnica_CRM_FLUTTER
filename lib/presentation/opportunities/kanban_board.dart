import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_crm/core/services/database_service_unified.dart';
import 'package:mini_crm/data/models/opportunity.dart';
import 'package:mini_crm/presentation/shared/providers/language_provider.dart';

class KanbanBoard extends StatefulWidget {
  const KanbanBoard({Key? key}) : super(key: key);

  @override
  _KanbanBoardState createState() => _KanbanBoardState();
}

class _KanbanBoardState extends State<KanbanBoard> {
  Map<OpportunityStage, List<Opportunity>> _opportunitiesByStage = {};
  bool _isLoading = true;
  Opportunity? _draggedOpportunity;

  @override
  void initState() {
    super.initState();
    _loadOpportunities();
  }

  Future<void> _loadOpportunities() async {
    try {
      final opportunities = await DatabaseService().getOpportunitiesByStages();
      setState(() {
        _opportunitiesByStage = opportunities;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading opportunities: $e');
      setState(() {
        _isLoading = false;
      });
    }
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

  Future<void> _updateOpportunityStage(int opportunityId, OpportunityStage newStage) async {
    try {
      await DatabaseService().updateOpportunityStage(opportunityId, newStage);
      await _loadOpportunities();
    } catch (e) {
      print('Error updating opportunity stage: $e');
    }
  }

  Widget _buildOpportunityCard(Opportunity opportunity) {
    return Card(
      margin: EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      child: ListTile(
        title: Text(
          opportunity.title,
          style: TextStyle(fontSize: 14),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '\$${opportunity.amount.toStringAsFixed(0)}',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('${opportunity.probability}% prob.'),
          ],
        ),
        trailing: Icon(Icons.drag_handle, color: Colors.grey),
        onTap: () {},
      ),
    );
  }

  Widget _buildKanbanColumn(OpportunityStage stage, List<Opportunity> opportunities) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        return DragTarget<Opportunity>(
          builder: (context, candidateData, rejectedData) {
            return Container(
              width: 200,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _getStageColor(stage),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Text(
                              _getStageName(stage, languageProvider),
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                            SizedBox(width: 8),
                            CircleAvatar(
                              backgroundColor: Colors.white,
                              radius: 12,
                              child: Text(
                                opportunities.length.toString(),
                                style: TextStyle(fontSize: 12, color: _getStageColor(stage)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 8),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: candidateData.isNotEmpty ? _getStageColor(stage).withOpacity(0.1) : null,
                          ),
                          child: opportunities.isEmpty
                              ? Center(
                                  child: Text(
                                    languageProvider.getText('Arrastra aquí', 'Drag here'),
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: opportunities.length,
                                  itemBuilder: (context, index) {
                                    final opportunity = opportunities[index];
                                    return Draggable<Opportunity>(
                                      data: opportunity,
                                      feedback: Material(
                                        child: Container(
                                          width: 180,
                                          child: Card(
                                            elevation: 8,
                                            child: ListTile(
                                              title: Text(
                                                opportunity.title,
                                                style: TextStyle(fontSize: 14),
                                              ),
                                              subtitle: Text('\$${opportunity.amount.toStringAsFixed(0)}'),
                                              trailing: Icon(Icons.drag_handle),
                                            ),
                                          ),
                                        ),
                                      ),
                                      childWhenDragging: Container(
                                        height: 60,
                                        child: Card(
                                          color: Colors.grey[300],
                                          child: Center(child: Text(languageProvider.getText('Moviendo...', 'Moving...'))),
                                        ),
                                      ),
                                      child: _buildOpportunityCard(opportunity),
                                    );
                                  },
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
          onAccept: (Opportunity opportunity) {
            if (opportunity.stage != stage) {
              _updateOpportunityStage(opportunity.id!, stage);
            }
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator());
    }

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildKanbanColumn(OpportunityStage.newStage, _opportunitiesByStage[OpportunityStage.newStage] ?? []),
            SizedBox(width: 8),
            _buildKanbanColumn(OpportunityStage.qualified, _opportunitiesByStage[OpportunityStage.qualified] ?? []),
            SizedBox(width: 8),
            _buildKanbanColumn(OpportunityStage.proposal, _opportunitiesByStage[OpportunityStage.proposal] ?? []),
            SizedBox(width: 8),
            _buildKanbanColumn(OpportunityStage.won, _opportunitiesByStage[OpportunityStage.won] ?? []),
            SizedBox(width: 8),
            _buildKanbanColumn(OpportunityStage.lost, _opportunitiesByStage[OpportunityStage.lost] ?? []),
          ],
        ),
      ),
    );
  }
}
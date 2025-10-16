import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_crm/core/services/auth_service.dart';
import 'package:mini_crm/presentation/shared/providers/language_provider.dart';
import 'package:mini_crm/core/services/database_service_unified.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.getText('Mini CRM - Dashboard', 'Mini CRM - Dashboard')),
        actions: [
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: () async {
              await AuthService().logout();
              
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
        ],
      ),
      body: _buildDashboard(context, languageProvider),
      drawer: _buildDrawer(context, languageProvider),
    );
  }

  Widget _buildDrawer(BuildContext context, LanguageProvider languageProvider) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor,
            ),
            child: FutureBuilder<String?>(
              future: AuthService().getCurrentUserEmail(),
              builder: (context, snapshot) {
                final email = snapshot.data ?? 'Usuario';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.person_pin_circle, size: 40, color: Colors.white),
                    SizedBox(height: 10),
                    Text(
                      'Mini CRM',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      email,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                );
              },
            ),
          ),
          _buildDrawerItem(
            context,
            Icons.people,
            languageProvider.getText('Contactos', 'Contacts'),
            '/contacts',
          ),
          _buildDrawerItem(
            context,
            Icons.trending_up,
            languageProvider.getText('Oportunidades', 'Opportunities'),
            '/opportunities', 
          ),
          _buildDrawerItem(
            context,
            Icons.note_alt,
            languageProvider.getText('Actividades', 'Activities'),
            '/activities',
          ),
          Divider(),
          _buildDrawerItem(
            context,
            Icons.settings,
            languageProvider.getText('Configuración', 'Settings'),
            '/settings',
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(BuildContext context, IconData icon, String title, String route) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: () {
        Navigator.pop(context);
        Navigator.pushNamed(context, route);
      },
    );
  }

  Widget _buildDashboard(BuildContext context, LanguageProvider languageProvider) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<String?>(
            future: AuthService().getCurrentUserEmail(),
            builder: (context, snapshot) {
              final email = snapshot.data ?? 'Usuario';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    languageProvider.getText('¡Bienvenido!', 'Welcome!'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 5),
                  Text(
                    email,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
                  ),
                ],
              );
            },
          ),
          SizedBox(height: 30),

          
          FutureBuilder<Map<String, dynamic>>(
            future: DatabaseService().getDashboardStats(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 100,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              
              final stats = snapshot.data ?? {};
              return SizedBox(
                height: 100,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Container(
                        width: screenWidth / 3.5, 
                        child: _buildStatCard(
                          context,
                          Icons.people,
                          languageProvider.getText('Contactos', 'Contacts'),
                          '${stats['totalContacts'] ?? 0}',
                          Colors.blue,
                        ),
                      ),
                      Container(
                        width: screenWidth / 3.5,
                        child: _buildStatCard(
                          context,
                          Icons.trending_up,
                          languageProvider.getText('Oportunidades', 'Opportunities'),
                          '${stats['totalOpportunities'] ?? 0}',
                          Colors.green,
                        ),
                      ),
                      Container(
                        width: screenWidth / 3.5,
                        child: _buildStatCard(
                          context,
                          Icons.note_alt,
                          languageProvider.getText('Actividades', 'Activities'),
                          '${stats['totalActivities'] ?? 0}',
                          Colors.orange,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          SizedBox(height: 30),

          
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.0, 
              children: [
                _buildDashboardCard(
                  context,
                  languageProvider.getText('Contactos', 'Contacts'),
                  Icons.people,
                  Colors.blue,
                  languageProvider.getText('Gestiona clientes', 'Manage clients'),
                  '/contacts',
                ),
                _buildDashboardCard(
                  context,
                  languageProvider.getText('Oportunidades', 'Opportunities'),
                  Icons.trending_up,
                  Colors.green,
                  languageProvider.getText('Pipeline de ventas', 'Sales pipeline'),
                  '/opportunities', 
                ),
                _buildDashboardCard(
                  context,
                  languageProvider.getText('Actividades', 'Activities'),
                  Icons.note_alt,
                  Colors.orange,
                  languageProvider.getText('Notas, llamadas', 'Notes, calls'),
                  '/activities',
                ),
                _buildDashboardCard(
                  context,
                  languageProvider.getText('Configuración', 'Settings'),
                  Icons.settings,
                  Colors.purple,
                  languageProvider.getText('Tema, idioma', 'Theme, language'),
                  '/settings',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, IconData icon, String title, String value, Color color) {
    return Card(
      elevation: 2,
      child: Container(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 24, color: color),
            SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    String description,
    String route,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(context, route);
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: color),
              SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 6),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:device_preview/device_preview.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:mini_crm/core/services/notification_service.dart';

import 'package:mini_crm/presentation/auth/auth_provider.dart';
import 'package:mini_crm/presentation/shared/providers/theme_provider.dart';
import 'package:mini_crm/presentation/shared/providers/language_provider.dart';
import 'package:mini_crm/presentation/home/home_screen.dart';
import 'package:mini_crm/presentation/auth/login_screen.dart';
import 'package:mini_crm/presentation/contacts/contacts_list_screen.dart';
import 'package:mini_crm/presentation/opportunities/opportunities_screen.dart';
import 'package:mini_crm/presentation/activities/activities_screen.dart';
import 'package:mini_crm/presentation/settings/settings_screen.dart';
import 'package:mini_crm/presentation/contacts/contact_form_screen.dart';
import 'package:mini_crm/presentation/opportunities/opportunity_form_screen.dart';
import 'package:mini_crm/presentation/activities/activity_form_screen.dart';
import 'package:mini_crm/presentation/contacts/contact_provider.dart';
import 'package:mini_crm/presentation/opportunities/opportunity_provider.dart';
import 'package:mini_crm/presentation/activities/activity_provider.dart';

const bool kIsRunningInPreview = true;



void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  if (!kIsWeb && (Platform.isLinux || Platform.isWindows || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    print('✅ Inicializando Mini CRM para Escritorio (Linux)...');
  } else {
    print('✅ Inicializando Mini CRM para Android...');
  }
  
  if (kIsRunningInPreview) {
    runApp(
      DevicePreview(
        enabled: true, 
        builder: (context) => const MyApp(),
      ),
    );
  } else {
    runApp(const MyApp());
  }
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => ContactProvider()),
        ChangeNotifierProvider(create: (_) => OpportunityProvider()),
        ChangeNotifierProvider(create: (_) => ActivityProvider()),
      ],
      child: Consumer2<ThemeProvider, AuthProvider>(
        builder: (context, themeProvider, authProvider, child) {
          return MaterialApp(
            title: 'Mini CRM',
            theme: themeProvider.lightTheme,
            darkTheme: themeProvider.darkTheme,
            themeMode: themeProvider.themeMode,
            
            locale: kIsRunningInPreview ? DevicePreview.locale(context) : null,
            builder: kIsRunningInPreview ? DevicePreview.appBuilder : null,
            
            home: FutureBuilder<bool>(
              future: Future.delayed(const Duration(seconds: 1), () => authProvider.isAuthenticated),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                
                final isAuthenticated = snapshot.data ?? false;
                return isAuthenticated ? const HomeScreen() : const LoginScreen();
              },
            ),
            
            routes: {
              '/home': (context) => const HomeScreen(),
              '/login': (context) => const LoginScreen(),
              '/contacts': (context) => const ContactsListScreen(),
              '/opportunities': (context) => const OpportunitiesScreen(),
              '/activities': (context) => const ActivitiesScreen(),
              '/settings': (context) => const SettingsScreen(),
              '/contact-form': (context) => const ContactFormScreen(),
              '/opportunity-form': (context) => const OpportunityFormScreen(),
              '/activity-form': (context) => const ActivityFormScreen(),
            },
            
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}
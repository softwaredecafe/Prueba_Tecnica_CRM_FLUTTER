import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_crm/presentation/auth/auth_provider.dart';
import 'package:mini_crm/presentation/home/home_screen.dart';
import 'package:mini_crm/presentation/auth/login_screen.dart';

class App extends StatelessWidget {
  final AuthProvider authProvider;

  const App({Key? key, required this.authProvider}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: Future.delayed(Duration(seconds: 1), () => authProvider.isAuthenticated),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        
        final isAuthenticated = snapshot.data ?? false;
        return isAuthenticated ? HomeScreen() : LoginScreen();
      },
    );
  }
}
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_crm/core/services/auth_service.dart' as Auth;
import 'package:mini_crm/core/services/database_service_unified.dart' as DB; 
import 'package:mini_crm/presentation/shared/providers/language_provider.dart';
import 'package:mini_crm/presentation/shared/widgets/social_login_button.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';
import 'reset_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  bool _isLoading = false;
  bool _obscureText = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    setState(() {
      _isLoading = true;
      _errorMessage = 'Inicializando base de datos...';
    });
    
    try {
      await DB.DatabaseService().initializeDatabase();
      await Auth.AuthService().debugUsers(); 
    } catch (e) {
      _errorMessage = 'Error de inicialización: ${e.toString()}';
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = '';
        });
      }
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate() || _isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final user = await Auth.AuthService().login(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );
      
      if (user != null && mounted) {
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        setState(() {
          _errorMessage = 'Correo o contraseña incorrectos.';
        });
      }
      
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceFirst("Exception: ", "");
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final user = await Auth.AuthService().signInWithGoogle();
      
      if (user != null && mounted) {
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        setState(() {
          _errorMessage = 'Error en el inicio de sesión con Google';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error con Google Sign-In: ${e.toString()}';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildHeader(languageProvider),
                  const SizedBox(height: 40),
                  
                  _buildLoginForm(languageProvider),
                  const SizedBox(height: 20),
                  
                  _buildSocialLogin(languageProvider),
                  const SizedBox(height: 20),
                  
                  _buildRegisterLink(languageProvider),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(LanguageProvider languageProvider) {
    return Column(
      children: [
        Icon(
          Icons.business_center,
          size: 80,
          color: Theme.of(context).primaryColor,
        ),
        const SizedBox(height: 16),
        Text(
          'Mini CRM',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).primaryColor,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          languageProvider.getText('Inicia sesión en tu cuenta', 'Sign in to your account'),
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildLoginForm(LanguageProvider languageProvider) {
    return Column(
      children: [
        TextFormField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: languageProvider.getText('Email', 'Email'),
            prefixIcon: Icon(Icons.email),
            border: OutlineInputBorder(),
            filled: true,
            fillColor: Colors.grey[50],
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return languageProvider.getText('Por favor ingresa tu email', 'Please enter your email');
            }
            final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
            if (!emailRegex.hasMatch(value)) {
              return languageProvider.getText('Ingresa un email válido', 'Enter a valid email');
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        
        TextFormField(
          controller: _passwordController,
          obscureText: _obscureText,
          decoration: InputDecoration(
            labelText: languageProvider.getText('Contraseña', 'Password'),
            prefixIcon: Icon(Icons.lock),
            border: OutlineInputBorder(),
            filled: true,
            fillColor: Colors.grey[50],
            suffixIcon: IconButton(
              icon: Icon(
                _obscureText ? Icons.visibility : Icons.visibility_off,
                color: Colors.grey[600],
              ),
              onPressed: () {
                setState(() {
                  _obscureText = !_obscureText;
                });
              },
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return languageProvider.getText('Por favor ingresa tu contraseña', 'Please enter your password');
            }
            return null;
          },
        ),
        
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ForgotPasswordScreen()),
              );
            },
            child: Text(
              languageProvider.getText('¿Olvidaste tu contraseña?', 'Forgot your password?'),
              style: TextStyle(color: Theme.of(context).primaryColor),
            ),
          ),
        ),

        TextButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ResetPasswordScreen(),
              ),
            );
          },
          child: Text(
            languageProvider.getText('Tengo un token de recuperación', 'I have a recovery token'),
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
        ),
        
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue[200]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.info, color: Colors.blue[800], size: 16),
                  SizedBox(width: 8),
                  Text(
                    languageProvider.getText('Credenciales de Demo', 'Demo Credentials'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[800],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4),
              Text(
                'admin@crm.com / 123456',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.blue[800],
                ),
              ),
            ],
          ),
        ),
        
        if (_errorMessage.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(top: 16),
            decoration: BoxDecoration(
              color: Colors.red[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red[200]!),
            ),
            child: Row(
              children: [
                Icon(Icons.error, color: Colors.red, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage,
                    style: TextStyle(color: Colors.red[700]),
                  ),
                ),
              ],
            ),
          ),
        
        const SizedBox(height: 20),
        
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _login,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
            ),
            child: _isLoading
                ? SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    languageProvider.getText('Iniciar Sesión', 'Sign In'),
                    style: TextStyle(fontSize: 16, color: Colors.white),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildSocialLogin(LanguageProvider languageProvider) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                languageProvider.getText('O inicia sesión con', 'Or sign in with'),
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
            Expanded(child: Divider()),
          ],
        ),
        
        const SizedBox(height: 20),
        
        SocialLoginButton(
          provider: 'Google',
          icon: Icons.g_mobiledata,
          color: Colors.red,
          backgroundColor: Colors.white,
          onPressed: _signInWithGoogle,
          isLoading: _isLoading,
        ),
      ],
    );
  }


  Widget _buildRegisterLink(LanguageProvider languageProvider) {
    return Column(
      children: [
        SizedBox(height: 16),
        Wrap( 
          alignment: WrapAlignment.center, 
          crossAxisAlignment: WrapCrossAlignment.center, 
          children: [
            Text(
              languageProvider.getText('¿No tienes cuenta? ', 'Don\'t have an account? '),
              style: TextStyle(color: Colors.grey[600]),
            ),
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => RegisterScreen(),
                  ),
                );
              },
              child: Text(
                languageProvider.getText('Crea una aquí con tu email', 'Create one here with your email'),
                style: TextStyle(
                  color: Theme.of(context).primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}
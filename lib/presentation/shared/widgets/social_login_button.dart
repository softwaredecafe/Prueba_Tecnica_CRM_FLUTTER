import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mini_crm/presentation/shared/providers/language_provider.dart';

class SocialLoginButton extends StatelessWidget {
  final String provider;
  final IconData icon;
  final Color color;
  final Color backgroundColor;
  final VoidCallback onPressed;
  final bool isLoading;

  const SocialLoginButton({
    Key? key,
    required this.provider,
    required this.icon,
    required this.color,
    this.backgroundColor = Colors.white,
    required this.onPressed,
    this.isLoading = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    
    String getButtonText() {
      switch (provider.toLowerCase()) {
        case 'google':
          return languageProvider.getText('Continuar con Google', 'Continue with Google');
        case 'facebook':
          return languageProvider.getText('Continuar con Facebook', 'Continue with Facebook');
        case 'apple':
          return languageProvider.getText('Continuar con Apple', 'Continue with Apple');
        default:
          return languageProvider.getText('Continuar con $provider', 'Continue with $provider');
      }
    }

    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading)
                  SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  )
                else
                  Icon(icon, color: color, size: 20),
                
                SizedBox(width: 12),
                
                Text(
                  getButtonText(),
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[800],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
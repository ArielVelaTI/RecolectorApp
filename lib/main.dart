import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RegistroLecheApp());
}

class RegistroLecheApp extends StatelessWidget {
  const RegistroLecheApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Registro de Leche',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.green),
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const StartupScreen(),
    );
  }
}

class AppColors {
  static const green = Color(0xFF168343);
  static const deepGreen = Color(0xFF0E6C36);
  static const mist = Color(0xFFF5F7F5);
  static const ink = Color(0xFF202124);
  static const muted = Color(0xFF5F6368);
}

class StartupScreen extends StatefulWidget {
  const StartupScreen({super.key});

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen> {
  @override
  void initState() {
    super.initState();
    _openLogin();
  }

  Future<void> _openLogin() async {
    // Se conserva una transición breve; Firebase se inicializará aquí más adelante.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppLogo(size: 136),
              SizedBox(height: 22),
              Text(
                'REGISTRO DE LECHE',
                style: TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 21,
                  letterSpacing: .35,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Sistema de control diario',
                style: TextStyle(color: AppColors.muted, fontSize: 14),
              ),
              SizedBox(height: 38),
              SizedBox(
                height: 26,
                width: 26,
                child: CircularProgressIndicator(
                  color: AppColors.green,
                  strokeWidth: 2.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _isLoading = false;

  Future<void> _signIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);
    // La autenticación Firebase se conectará en la siguiente etapa.
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() => _isLoading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Autenticación pendiente de configurar.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 0),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  const AppLogo(size: 122),
                  const SizedBox(height: 8),
                  const Text(
                    'REGISTRO DE LECHE',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Sistema de control diario',
                    style: TextStyle(color: AppColors.muted, fontSize: 14),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
                      label: 'Usuario',
                      hint: 'Ingrese su usuario',
                      icon: Icons.person_outline_rounded,
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Ingrese su usuario'
                        : null,
                  ),
                  const SizedBox(height: 17),
                  TextFormField(
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _signIn(),
                    decoration: _inputDecoration(
                      label: 'Contraseña',
                      hint: 'Ingrese su contraseña',
                      icon: _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      onIconTap: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                    ),
                    validator: (value) => value == null || value.isEmpty
                        ? 'Ingrese su contraseña'
                        : null,
                  ),
                  const SizedBox(height: 17),
                  SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _signIn,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.green,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Iniciar sesión',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      SizedBox(
                        height: 28,
                        width: 28,
                        child: Checkbox(
                          value: _rememberMe,
                          activeColor: AppColors.green,
                          side: const BorderSide(color: AppColors.green),
                          onChanged: (value) => setState(
                            () => _rememberMe = value ?? false,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Text('Recordarme', style: TextStyle(fontSize: 11)),
                      const Spacer(),
                      TextButton(
                        onPressed: () => _showRecoveryMessage(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          foregroundColor: AppColors.muted,
                          textStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('¿Olvidaste tu contraseña?'),
                      ),
                    ],
                  ),
                  if (MediaQuery.viewInsetsOf(context).bottom == 0)
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: RuralLandscape(height: double.infinity),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    VoidCallback? onIconTap,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      floatingLabelBehavior: FloatingLabelBehavior.auto,
      floatingLabelStyle: const TextStyle(
        color: AppColors.green,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(color: Color(0xFF9AA0A6), fontSize: 13),
      suffixIcon: IconButton(
        onPressed: onIconTap,
        icon: Icon(icon, size: 20, color: const Color(0xFF5F6368)),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: _border(const Color(0xFFE0E3E0)),
      enabledBorder: _border(const Color(0xFFE0E3E0)),
      focusedBorder: _border(AppColors.green),
      errorBorder: _border(Colors.red.shade400),
      focusedErrorBorder: _border(Colors.red.shade400),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: color),
      );

  void _showRecoveryMessage(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Recuperar contraseña'),
        content: const Text(
          'Cuando se conecte Firebase, los usuarios con correo registrado podrán recibir un enlace de recuperación. Los recolectores con cuenta interna deberán solicitar una contraseña temporal al administrador.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }
}

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/logo.jpg',
        height: size,
        width: size,
        fit: BoxFit.contain,
      );
}

class RuralLandscape extends StatelessWidget {
  const RuralLandscape({super.key, required this.height});
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: ClipRRect(
          borderRadius:
              const BorderRadius.vertical(bottom: Radius.circular(17)),
          child: Image.asset(
            'assets/images/vacas.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.center,
          ),
        ),
      );
}

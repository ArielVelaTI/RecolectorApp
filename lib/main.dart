import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
      options: kIsWeb ? DefaultFirebaseOptions.web : null);
  runApp(const RegistroLecheApp());
}

class AppColors {
  static const navy = Color(0xFF1E4E5F);
  static const green = Color(0xFF2E7D5B);
  static const cream = Color(0xFFFAF8F5);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE6E2DA);
  static const ink = Color(0xFF1F292E);
  static const muted = Color(0xFF66747B);
}

class RegistroLecheApp extends StatelessWidget {
  const RegistroLecheApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Registro de Leche',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.green, surface: AppColors.cream),
          scaffoldBackgroundColor: AppColors.cream,
          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.navy,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          cardTheme: const CardThemeData(
            color: AppColors.surface,
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(10)),
              side: BorderSide(color: AppColors.border),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.green, width: 1.5),
            ),
          ),
          navigationBarTheme: const NavigationBarThemeData(
            backgroundColor: AppColors.navy,
            indicatorColor: Color(0x3346A878),
            labelTextStyle: WidgetStatePropertyAll(
                TextStyle(fontSize: 11, color: Color(0xFFEAF2ED))),
            iconTheme: WidgetStatePropertyAll(
                IconThemeData(color: Color(0xFFEAF2ED))),
          ),
          useMaterial3: true,
        ),
        home: const StartupScreen(),
      );
}

class _LactiHeader extends StatelessWidget {
  const _LactiHeader({this.subtitle = 'Don Paguay · Ecuador'});
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('LactiControl',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          Text(subtitle,
              style: const TextStyle(fontSize: 9, color: Color(0xD9FFFFFF))),
        ],
      );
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
    _continueToApp();
  }

  Future<void> _continueToApp() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _goTo(const LoginScreen());
      return;
    }
    try {
      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (profile.exists && profile.data()?['active'] == true) {
        _goTo(HomeScreen(
          name: profile.data()?['displayName'] as String? ?? user.email ?? '',
          role: profile.data()?['role'] as String? ?? 'user',
        ));
      } else {
        await FirebaseAuth.instance.signOut();
        _goTo(const LoginScreen(message: 'Su cuenta no está activa.'));
      }
    } catch (_) {
      _goTo(const LoginScreen(message: 'No fue posible verificar la sesión.'));
    }
  }

  void _goTo(Widget page) => Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => page),
      );

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppLogo(size: 142),
                SizedBox(height: 20),
                Text('REGISTRO DE LECHE',
                    style: TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 21)),
                SizedBox(height: 6),
                Text('Sistema de control diario',
                    style: TextStyle(color: AppColors.muted, fontSize: 14)),
                SizedBox(height: 32),
                SizedBox(
                  height: 25,
                  width: 25,
                  child: CircularProgressIndicator(
                      color: AppColors.green, strokeWidth: 2.5),
                ),
              ],
            ),
          ),
        ),
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.message});
  final String? message;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _isLoading = false;
  String? _feedback;
  bool _feedbackIsError = true;
  Timer? _feedbackTimer;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _feedbackTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const AppLogo(size: 122),
                const SizedBox(height: 8),
                const Text('REGISTRO DE LECHE',
                    style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 21,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Sistema de control diario',
                    style: TextStyle(color: AppColors.muted, fontSize: 14)),
                const SizedBox(height: 20),
                if (widget.message != null) _Notice(text: widget.message!),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    label: 'Correo electrónico',
                    hint: 'Ingrese su correo',
                    icon: Icons.person_outline_rounded,
                  ),
                  validator: (value) => value == null || !value.contains('@')
                      ? 'Ingrese un correo válido'
                      : null,
                ),
                const SizedBox(height: 17),
                TextFormField(
                  controller: _password,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _signIn(),
                  decoration: _inputDecoration(
                    label: 'Contraseña',
                    hint: 'Ingrese su contraseña',
                    icon: _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    onIconTap: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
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
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('Iniciar sesión',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  child: _feedback == null
                      ? const SizedBox(height: 8)
                      : Padding(
                          padding: const EdgeInsets.only(top: 9, bottom: 3),
                          child: _LoginFeedback(
                            message: _feedback!,
                            isError: _feedbackIsError,
                          ),
                        ),
                ),
                Row(
                  children: [
                    SizedBox(
                      height: 28,
                      width: 28,
                      child: Checkbox(
                        value: _rememberMe,
                        activeColor: AppColors.green,
                        onChanged: (value) =>
                            setState(() => _rememberMe = value ?? true),
                      ),
                    ),
                    const Text('Recordarme', style: TextStyle(fontSize: 11)),
                    const Spacer(),
                    TextButton(
                      onPressed: _showRecoveryDialog,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        foregroundColor: AppColors.muted,
                        textStyle: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      child: const Text('¿Olvidaste tu contraseña?'),
                    ),
                  ],
                ),
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(0, 12, 0, 12),
                    child: RuralLandscape(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _signIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);
    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .get();
      if (!profile.exists || profile.data()?['active'] != true) {
        await FirebaseAuth.instance.signOut();
        throw const _LoginException('Su cuenta no está activa.');
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => HomeScreen(
          name: profile.data()?['displayName'] as String? ?? _email.text,
          role: profile.data()?['role'] as String? ?? 'user',
        ),
      ));
    } on FirebaseAuthException catch (error) {
      _showError(_friendlyAuthError(error));
    } on FirebaseException catch (error) {
      _showError(_friendlyProfileError(error));
    } on _LoginException catch (error) {
      _showError(error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _friendlyAuthError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-credential':
      case 'user-not-found':
      case 'wrong-password':
        return 'Correo o contraseña incorrectos.';
      case 'too-many-requests':
        return 'Demasiados intentos. Espere unos minutos e intente de nuevo.';
      case 'network-request-failed':
        return 'Revise su conexión a Internet.';
      default:
        return 'No fue posible iniciar sesión. Intente nuevamente.';
    }
  }

  String _friendlyProfileError(FirebaseException error) {
    switch (error.code) {
      case 'permission-denied':
        return 'Firestore bloqueó el perfil: publique las reglas y confirme el UID.';
      case 'unavailable':
        return 'No se pudo conectar con Firestore. Revise Internet.';
      default:
        return 'No se pudo verificar el perfil (${error.code}).';
    }
  }

  void _showError(String message) {
    _showFeedback(message, isError: true);
  }

  void _showSuccess(String message) {
    _showFeedback(message, isError: false);
  }

  void _showFeedback(String message, {required bool isError}) {
    if (!mounted) return;
    _feedbackTimer?.cancel();
    setState(() {
      _feedback = message;
      _feedbackIsError = isError;
    });
    _feedbackTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _feedback = null);
    });
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    VoidCallback? onIconTap,
  }) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        floatingLabelStyle: const TextStyle(
            color: AppColors.green, fontWeight: FontWeight.w600),
        hintStyle: const TextStyle(color: Color(0xFF9AA0A6), fontSize: 13),
        suffixIcon: IconButton(
          onPressed: onIconTap,
          icon: Icon(icon, size: 20, color: AppColors.muted),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: _border(const Color(0xFFE0E3E0)),
        enabledBorder: _border(const Color(0xFFE0E3E0)),
        focusedBorder: _border(AppColors.green),
      );

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: color),
      );

  Future<void> _showRecoveryDialog() async {
    final email = TextEditingController(text: _email.text.trim());
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Recuperar contraseña'),
        content: TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Correo electrónico'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          TextButton(
            onPressed: () async {
              final value = email.text.trim();
              if (!value.contains('@')) return;
              try {
                await FirebaseAuth.instance
                    .sendPasswordResetEmail(email: value);
                if (context.mounted) {
                  Navigator.pop(context);
                  _showSuccess('Enviamos un enlace de recuperación a $value.');
                }
              } on FirebaseAuthException {
                if (context.mounted) {
                  _showError('No fue posible enviar el enlace.');
                }
              }
            },
            child: const Text('Enviar enlace'),
          ),
        ],
      ),
    );
    email.dispose();
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.name, required this.role});
  final String name;
  final String role;

  @override
  Widget build(BuildContext context) {
    if (role == 'collector') {
      return CollectorDashboard(name: name, role: 'Recolector');
    }
    return AdminDashboard(name: name);
  }
}

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Administración'),
          backgroundColor: AppColors.green,
          foregroundColor: Colors.white,
          actions: [
            const _LogoutButton(),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hola, $name',
                  style: const TextStyle(
                      fontSize: 23, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              const Text('Gestione recolectores, productores y sus rutas.',
                  style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 24),
              _AdminActionCard(
                icon: Icons.person_add_alt_1_rounded,
                title: 'Agregar recolector',
                subtitle: 'Crear cuenta, asignar ruta y activar acceso.',
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const AddCollectorScreen())),
              ),
              const SizedBox(height: 13),
              _AdminActionCard(
                icon: Icons.person_add_rounded,
                title: 'Registrar productor',
                subtitle: 'Crear datos del productor y asignar recolector.',
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const AddProducerScreen())),
              ),
              const SizedBox(height: 13),
              _AdminActionCard(
                icon: Icons.sell_outlined,
                title: 'Precio por litro',
                subtitle: 'Definir el valor vigente e historial de precios.',
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const PricePerLiterScreen())),
              ),
              const SizedBox(height: 13),
              const _AdminActionCard(
                icon: Icons.groups_rounded,
                title: 'Recolectores',
                subtitle: 'Próximamente: consultar y administrar cuentas.',
              ),
            ],
          ),
        ),
      );
}

class AddCollectorScreen extends StatefulWidget {
  const AddCollectorScreen({super.key});
  @override
  State<AddCollectorScreen> createState() => _AddCollectorScreenState();
}

class _AddCollectorScreenState extends State<AddCollectorScreen> {
  final _form = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String _route = 'Sin asignar';
  bool _hidePassword = true;
  bool _hideConfirmation = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _prepareCredentials() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Crear cuenta en Firebase'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'En Firebase Console abra Authentication > Users > Add user e ingrese:',
              ),
              const SizedBox(height: 14),
              _CredentialLine('Correo', _emailController.text.trim()),
              _CredentialLine('Contraseña temporal', _passwordController.text),
              const SizedBox(height: 14),
              const Text(
                'Después copie el UID creado y registre el perfil en Firestore según la guía. La contraseña no se guarda en la aplicación.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Agregar recolector'),
          backgroundColor: AppColors.green,
          foregroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Nueva cuenta de recolector',
                    style:
                        TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text(
                  'El recolector recibirá sus credenciales para acceder solo a su ruta.',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 25),
                const _FieldTitle('Nombre completo'),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(hintText: 'Ej. Ana López'),
                  validator: (value) => value == null || value.trim().length < 3
                      ? 'Ingrese el nombre completo.'
                      : null,
                ),
                const SizedBox(height: 17),
                const _FieldTitle('Correo electrónico'),
                TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration:
                        const InputDecoration(hintText: 'correo@empresa.com'),
                    validator: (value) => value == null ||
                            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(value.trim())
                        ? 'Ingrese un correo válido.'
                        : null),
                const SizedBox(height: 17),
                const _FieldTitle('Contraseña temporal'),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _hidePassword,
                  decoration: InputDecoration(
                    hintText: 'Mínimo 8 caracteres',
                    suffixIcon: IconButton(
                      icon: Icon(_hidePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                    ),
                  ),
                  validator: (value) => value == null || value.length < 8
                      ? 'Use al menos 8 caracteres.'
                      : null,
                ),
                const SizedBox(height: 17),
                const _FieldTitle('Confirmar contraseña'),
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: _hideConfirmation,
                  decoration: InputDecoration(
                    hintText: 'Repita la contraseña',
                    suffixIcon: IconButton(
                      icon: Icon(_hideConfirmation
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () => setState(
                          () => _hideConfirmation = !_hideConfirmation),
                    ),
                  ),
                  validator: (value) => value != _passwordController.text
                      ? 'Las contraseñas no coinciden.'
                      : null,
                ),
                const SizedBox(height: 17),
                const _FieldTitle('Ruta asignada'),
                DropdownButtonFormField<String>(
                  initialValue: _route,
                  items: const [
                    DropdownMenuItem(
                        value: 'Sin asignar', child: Text('Sin asignar')),
                    DropdownMenuItem(
                        value: 'Ruta norte', child: Text('Ruta norte')),
                    DropdownMenuItem(
                        value: 'Ruta sur', child: Text('Ruta sur')),
                  ],
                  onChanged: (value) =>
                      setState(() => _route = value ?? _route),
                ),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.green,
                        foregroundColor: Colors.white),
                    onPressed: _prepareCredentials,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.person_add_alt_1_rounded),
                        SizedBox(width: 8),
                        Text('Preparar credenciales'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                const _Notice(
                    text:
                        'La contraseña no se almacena en la app ni en Firestore. Créela manualmente en Firebase Authentication.'),
              ],
            ),
          ),
        ),
      );
}

class _CredentialLine extends StatelessWidget {
  const _CredentialLine(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          SelectableText(value),
        ]),
      );
}

class AddProducerScreen extends StatefulWidget {
  const AddProducerScreen({super.key});

  @override
  State<AddProducerScreen> createState() => _AddProducerScreenState();
}

class _AddProducerScreenState extends State<AddProducerScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _code = TextEditingController();
  final _identification = TextEditingController();
  final _community = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  String? _collectorId;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _identification.dispose();
    _community.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _saveProducer(
      Map<String, Map<String, dynamic>> collectors) async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_collectorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Seleccione un recolector asignado.')));
      return;
    }
    setState(() => _saving = true);
    try {
      final collector = collectors[_collectorId]!;
      await FirebaseFirestore.instance.collection('producers').add({
        'displayName': _name.text.trim(),
        'code': _code.text.trim(),
        'identification': _identification.text.trim(),
        'community': _community.text.trim(),
        'phone': _phone.text.trim(),
        'address': _address.text.trim(),
        'collectorId': _collectorId,
        'collectorName': _text(collector, 'displayName', 'Recolector'),
        'routeName': _text(collector, 'routeName', 'Sin asignar'),
        'active': true,
        'registeredAt': FieldValue.serverTimestamp(),
        'monthlyLiters': 0,
        'monthlyDeliveries': 0,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          backgroundColor: AppColors.green,
          content: Text('Productor registrado y asignado correctamente.')));
      Navigator.of(context).pop();
    } on FirebaseException catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('No se pudo guardar. Revise las reglas de Firebase.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final collectorStream = FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'collector')
        .snapshots();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar productor'),
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: collectorStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _ProducerMessage(
                icon: Icons.lock_outline_rounded,
                title: 'No se pueden cargar recolectores',
                text: 'Publique las reglas de Firestore actualizadas.');
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final collectors = <String, Map<String, dynamic>>{
            for (final item in snapshot.data!.docs)
              if (item.data()['active'] != false) item.id: item.data(),
          };
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Datos del productor',
                      style:
                          TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text(
                    'Estos datos serán visibles para el recolector asignado.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 24),
                  _ProducerTextField('Nombre completo', _name,
                      hint: 'Ej. Juan Pérez', capitalization: true),
                  _ProducerTextField('Código de productor', _code,
                      hint: 'Ej. 0001'),
                  _ProducerTextField('Cédula', _identification,
                      hint: 'Ej. 1800123456', keyboard: TextInputType.number),
                  _ProducerTextField('Comunidad', _community,
                      hint: 'Ej. San Antonio', capitalization: true),
                  _ProducerTextField('Teléfono', _phone,
                      hint: 'Ej. 0987654321', keyboard: TextInputType.phone),
                  _ProducerTextField('Dirección', _address,
                      hint: 'Ej. San Antonio - Sector Centro',
                      capitalization: true),
                  const _FieldTitle('Recolector asignado'),
                  DropdownButtonFormField<String>(
                    initialValue: _collectorId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                        hintText: 'Seleccione un recolector'),
                    items: collectors.entries
                        .map((entry) => DropdownMenuItem(
                              value: entry.key,
                              child: Text(_text(entry.value, 'displayName',
                                  _text(entry.value, 'email', 'Sin nombre'))),
                            ))
                        .toList(),
                    onChanged: collectors.isEmpty
                        ? null
                        : (value) => setState(() => _collectorId = value),
                    validator: (value) => value == null
                        ? 'Seleccione el recolector que atenderá a este productor.'
                        : null,
                  ),
                  if (collectors.isEmpty) ...[
                    const SizedBox(height: 8),
                    const Text('Primero cree y active un recolector.',
                        style:
                            TextStyle(color: Color(0xFFD54B4B), fontSize: 12)),
                  ],
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 51,
                    child: ElevatedButton.icon(
                      onPressed:
                          _saving ? null : () => _saveProducer(collectors),
                      icon: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2.5))
                          : const Icon(Icons.save_outlined),
                      label:
                          Text(_saving ? 'Guardando...' : 'Guardar productor'),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.green,
                          foregroundColor: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'La fecha de registro y el estado activo se guardan automáticamente.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProducerTextField extends StatelessWidget {
  const _ProducerTextField(this.label, this.controller,
      {required this.hint, this.capitalization = false, this.keyboard});
  final String label;
  final TextEditingController controller;
  final String hint;
  final bool capitalization;
  final TextInputType? keyboard;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 17),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _FieldTitle(label),
          TextFormField(
            controller: controller,
            keyboardType: keyboard,
            textCapitalization: capitalization
                ? TextCapitalization.words
                : TextCapitalization.none,
            decoration: InputDecoration(hintText: hint),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Este campo es obligatorio.'
                : null,
          ),
        ]),
      );
}

class CollectorDashboard extends StatelessWidget {
  const CollectorDashboard(
      {super.key, required this.name, this.role = 'Recolector', this.date});
  final String name;
  final String role;
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final collectorId = FirebaseAuth.instance.currentUser?.uid;
    if (collectorId == null) return const LoginScreen();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded),
            tooltip: 'Abrir menú',
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: const _LactiHeader(),
        centerTitle: true,
        actions: const [
          Padding(
              padding: EdgeInsets.only(right: 14),
              child: Icon(Icons.account_circle_outlined))
        ],
      ),
      body: SafeArea(
          child: _CollectorDashboardBody(
              name: name,
              role: role,
              collectorId: collectorId,
              selectedDate: date ?? DateTime.now())),
      drawer: CollectorDrawer(name: name),
      bottomNavigationBar: const _CollectorNavigation(),
    );
  }
}

class _CollectorDashboardBody extends StatelessWidget {
  const _CollectorDashboardBody(
      {required this.name,
      required this.role,
      required this.collectorId,
      required this.selectedDate});
  final String name;
  final String role;
  final String collectorId;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('producers')
            .where('collectorId', isEqualTo: collectorId)
            .snapshots(),
        builder: (context, producerSnapshot) {
          if (!producerSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (producerSnapshot.hasError) {
            return const _ProducerMessage(
                icon: Icons.cloud_off_rounded,
                title: 'No se pudo cargar el resumen',
                text: 'Revise su conexión e intente nuevamente.');
          }
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('deliveries')
                .where('collectorId', isEqualTo: collectorId)
                .snapshots(),
            builder: (context, deliverySnapshot) {
              if (!deliverySnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (deliverySnapshot.hasError) {
                return const _ProducerMessage(
                    icon: Icons.cloud_off_rounded,
                    title: 'No se pudo cargar el resumen',
                    text: 'Revise su conexión e intente nuevamente.');
              }
              final activeProducers = producerSnapshot.data!.docs
                  .where((document) => document.data()['active'] != false)
                  .toList();
              final deliveries = deliverySnapshot.data!.docs.where((document) {
                final date = document.data()['deliveryDate'];
                return date is Timestamp &&
                    _sameLocalDay(date.toDate(), selectedDate);
              }).toList();
              final deliveredProducerIds = deliveries
                  .map((document) => document.data()['producerId'])
                  .whereType<String>()
                  .toSet();
              final activeIds =
                  activeProducers.map((document) => document.id).toSet();
              final completed =
                  deliveredProducerIds.intersection(activeIds).length;
              final missing = (activeProducers.length - completed)
                  .clamp(0, activeProducers.length)
                  .toInt();
              final liters = deliveries.fold<num>(
                  0,
                  (total, document) =>
                      total + _number(document.data()['liters']));
              final lastSevenDays = <DateTime, num>{};
              for (var offset = 6; offset >= 0; offset--) {
                final day = DateTime.now().subtract(Duration(days: offset));
                lastSevenDays[DateTime(day.year, day.month, day.day)] = 0;
              }
              for (final document in deliverySnapshot.data!.docs) {
                final date = document.data()['deliveryDate'];
                if (date is Timestamp) {
                  final value = date.toDate();
                  final day = DateTime(value.year, value.month, value.day);
                  if (lastSevenDays.containsKey(day)) {
                    lastSevenDays[day] =
                        (lastSevenDays[day] ?? 0) + _number(document.data()['liters']);
                  }
                }
              }
              return _DashboardContent(
                name: name,
                role: role,
                selectedDate: selectedDate,
                producerCount: activeProducers.length,
                deliveryCount: deliveries.length,
                completedCount: completed,
                missingCount: missing,
                liters: liters,
                lastSevenDays: lastSevenDays,
              );
            },
          );
        },
      );
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent(
      {required this.name,
      required this.role,
      required this.selectedDate,
      required this.producerCount,
      required this.deliveryCount,
      required this.completedCount,
      required this.missingCount,
      required this.liters,
      required this.lastSevenDays});
  final String name;
  final String role;
  final DateTime selectedDate;
  final int producerCount;
  final int deliveryCount;
  final int completedCount;
  final int missingCount;
  final num liters;
  final Map<DateTime, num> lastSevenDays;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 17, 18, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('¡Bienvenida, $name!',
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(role,
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 10),
          InkWell(
            onTap: () async {
              final date = await _pickFortnightDate(context, selectedDate);
              if (date != null && context.mounted) {
                Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
                    builder: (_) => CollectorDashboard(
                        name: name, role: role, date: date)));
              }
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                  color: const Color(0xFFF4F7F4),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFDCE4DC))),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.calendar_today_outlined,
                    color: AppColors.green, size: 17),
                const SizedBox(width: 8),
                Text(_formatLongDate(selectedDate),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(width: 5),
                const Icon(Icons.expand_more_rounded, size: 19),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Column(children: [
                const Icon(Icons.water_drop_rounded,
                    color: AppColors.green, size: 28),
                const SizedBox(height: 4),
                Text('${_litersText(liters)} L',
                    style: const TextStyle(
                        fontSize: 32, fontWeight: FontWeight.w900)),
                Center(
                    child: Text(_sameLocalDay(selectedDate, DateTime.now())
                        ? 'Recolectados hoy'
                        : 'Fecha seleccionada',
                        style: const TextStyle(color: AppColors.muted))),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _DashboardPill('$producerCount', 'Esperados')),
            const SizedBox(width: 8),
            Expanded(child: _DashboardPill('$completedCount', 'Completados')),
            const SizedBox(width: 8),
            Expanded(child: _DashboardPill('$missingCount', 'Pendientes',
                color: const Color(0xFFD99721))),
          ]),
          const SizedBox(height: 16),
          const Text('Avance diario',
              style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: producerCount == 0 ? 0 : completedCount / producerCount,
              minHeight: 10,
              color: AppColors.green,
              backgroundColor: const Color(0xFFE3E7E2),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
                '${producerCount == 0 ? 0 : ((completedCount / producerCount) * 100).round()}% completado',
                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ),
          const SizedBox(height: 18),
          _LastSevenDaysChart(values: lastSevenDays),
          const SizedBox(height: 18),
          SizedBox(
            height: 50,
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => DailyRecordsScreen(date: selectedDate))),
              icon: const Icon(Icons.fact_check_outlined),
              label: const Text('Ver registros del día'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8))),
            ),
          ),
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const PendingDeliveriesScreen())),
            icon: const Icon(Icons.pending_actions_outlined),
            label: const Text('Pendientes de días anteriores'),
            style: TextButton.styleFrom(foregroundColor: AppColors.navy),
          ),
          ]),
        ),
      );
}

class _LastSevenDaysChart extends StatelessWidget {
  const _LastSevenDaysChart({required this.values});
  final Map<DateTime, num> values;

  @override
  Widget build(BuildContext context) {
    final entries = values.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    final maximum = entries.fold<num>(0, (value, entry) => entry.value > value ? entry.value : value);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Últimos 7 días', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          SizedBox(
            height: 90,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: entries.map((entry) {
                final height = maximum == 0 ? 4.0 : (entry.value / maximum * 54).clamp(4, 54).toDouble();
                return Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Text(entry.value == 0 ? '' : _litersText(entry.value),
                        style: const TextStyle(fontSize: 9, color: AppColors.muted)),
                    const SizedBox(height: 4),
                    Container(
                      width: 13,
                      height: height,
                      decoration: BoxDecoration(
                        color: entry.value == 0 ? const Color(0xFFDDE5DF) : AppColors.green,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text('${entry.key.day}', style: const TextStyle(fontSize: 10)),
                  ]),
                );
              }).toList(),
            ),
          ),
        ]),
      ),
    );
}

}

class _DashboardPill extends StatelessWidget {
  const _DashboardPill(this.value, this.label, {this.color = AppColors.navy});
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(children: [
          Text(value,
              style: TextStyle(
                  fontSize: 19, fontWeight: FontWeight.w900, color: color)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, color: AppColors.muted)),
        ]),
      );
}

class CollectorDrawer extends StatelessWidget {
  const CollectorDrawer({super.key, this.name});
  final String? name;

  void _closeWithMessage(BuildContext context, String message) {
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Drawer(
        child: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 25, 20, 22),
                color: AppColors.navy,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('LactiControl',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  const Text('Don Paguay · Ecuador',
                      style: TextStyle(color: Color(0xD9FFFFFF), fontSize: 11)),
                  const SizedBox(height: 18),
                  _CollectorDrawerHeader(name: name),
                ]),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.home_outlined),
                title: const Text('Inicio'),
                onTap: () => _navigateCollector(context, 0),
              ),
              ListTile(
                leading: const Icon(Icons.assignment_outlined),
                title: const Text('Registro diario'),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const DailyRegistrationScreen()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.groups_outlined),
                title: const Text('Productores'),
                subtitle: const Text('Consultar productor'),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const ProviderHubScreen()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.assessment_outlined),
                title: const Text('Reportes y pagos'),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const CollectorReportsScreen()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text('Configuración'),
                subtitle: const Text('Precio por litro'),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const SettingsScreen()));
                },
              ),
              const Spacer(),
              const Divider(),
              ListTile(
                leading:
                    const Icon(Icons.logout_rounded, color: Color(0xFFD54B4B)),
                title: const Text('Cerrar sesión'),
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute<void>(
                          builder: (_) => const LoginScreen()),
                      (_) => false,
                    );
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            backgroundColor: AppColors.navy,
            title: const _LactiHeader(subtitle: 'Configuración'),
            centerTitle: true),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Configuración',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
          const SizedBox(height: 16),
          _settingTile(context, Icons.person_outline_rounded, 'Perfil de usuario',
              'Datos de su cuenta', null),
          _settingTile(context, Icons.notifications_none_rounded, 'Notificaciones',
              'Avisos y pendientes', null),
          _settingTile(context, Icons.sell_outlined, 'Precio por litro',
              'Definir precio vigente', () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const PricePerLiterScreen()))),
          _settingTile(context, Icons.help_outline_rounded, 'Ayuda y soporte',
              'Información del sistema', null),
          _settingTile(context, Icons.article_outlined, 'Términos y condiciones',
              'Uso de la aplicación', null),
        ]),
        bottomNavigationBar: const _CollectorNavigation(selectedIndex: 4),
      );

  Widget _settingTile(BuildContext context, IconData icon, String title,
      String subtitle, VoidCallback? onTap) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          leading: CircleAvatar(
              backgroundColor: const Color(0xFFE7F3EA),
              child: Icon(icon, color: AppColors.green)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(subtitle),
          trailing: onTap == null ? null : const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        ),
      );
}

class PricePerLiterScreen extends StatefulWidget {
  const PricePerLiterScreen({super.key});
  @override
  State<PricePerLiterScreen> createState() => _PricePerLiterScreenState();
}

class _PricePerLiterScreenState extends State<PricePerLiterScreen> {
  final _form = GlobalKey<FormState>();
  final _price = TextEditingController();
  DateTime _effectiveDate = DateTime.now();
  bool _saving = false;
  @override
  void dispose() { _price.dispose(); super.dispose(); }

  Future<void> _pickDate() async {
    final result = await showDatePicker(
        context: context,
        initialDate: _effectiveDate,
        firstDate: DateTime.now().subtract(const Duration(days: 1)),
        lastDate: DateTime.now().add(const Duration(days: 365)));
    if (result != null) setState(() => _effectiveDate = result);
  }

  Future<void> _save(num previous) async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final value = num.parse(_price.text.trim().replaceAll(',', '.'));
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final db = FirebaseFirestore.instance;
      final history = db.collection('price_history').doc();
      final batch = db.batch();
      batch.set(history, {
        'price': value,
        'effectiveDate': Timestamp.fromDate(_effectiveDate),
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': uid,
        'previousPrice': previous,
      });
      batch.set(db.collection('settings').doc('milk_price'), {
        'price': value,
        'effectiveDate': Timestamp.fromDate(_effectiveDate),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      });
      await batch.commit();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Precio guardado correctamente.')));
        Navigator.of(context).pop();
      }
    } on FirebaseException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo guardar: ${error.message ?? error.code}')));
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('settings').doc('milk_price').snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? <String, dynamic>{};
        final current = _number(data['price']) == 0 ? .44 : _number(data['price']);
        return Scaffold(
          appBar: AppBar(backgroundColor: AppColors.navy, title: const Text('Precio por litro'), actions: [
            IconButton(icon: const Icon(Icons.history_rounded), tooltip: 'Historial de precios', onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PriceHistoryScreen())))
          ]),
          body: SingleChildScrollView(padding: const EdgeInsets.all(18), child: Form(key: _form, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Precio por litro', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Precio actual:'), Text('\$${current.toStringAsFixed(2)} / L', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900))])),
              const Chip(label: Text('Activo'), backgroundColor: Color(0xFFDDF4E2)),
            ]))),
            const SizedBox(height: 18),
            TextFormField(controller: _price, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Nuevo precio por litro', prefixText: '\$ '), validator: (value) { final amount = num.tryParse((value ?? '').replaceAll(',', '.')); if (amount == null || amount <= 0) return 'Ingrese un precio mayor a \$0.00.'; return null; }),
            const SizedBox(height: 14),
            const Text('Fecha de vigencia', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 7),
            InkWell(onTap: _pickDate, child: InputDecorator(decoration: const InputDecoration(prefixIcon: Icon(Icons.calendar_today_outlined)), child: Text(_formatDate(_effectiveDate)))),
            const SizedBox(height: 13),
            const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.info_outline_rounded, size: 17, color: AppColors.muted), SizedBox(width: 6), Expanded(child: Text('El precio debe ser mayor a \$0.00 y puede aplicarse en periodos existentes.', style: TextStyle(fontSize: 12, color: AppColors.muted)))]),
            const SizedBox(height: 7),
            const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.error_outline_rounded, size: 17, color: Color(0xFFD54B4B)), SizedBox(width: 6), Expanded(child: Text('No se permiten precios negativos ni solapados.', style: TextStyle(fontSize: 12, color: AppColors.muted)))]),
            const SizedBox(height: 30),
            SizedBox(width: double.infinity, height: 52, child: ElevatedButton.icon(onPressed: _saving ? null : () => _save(current), icon: const Icon(Icons.save_outlined), label: Text(_saving ? 'Guardando...' : 'Guardar precio'), style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, foregroundColor: Colors.white))),
          ]))),
          bottomNavigationBar: const _CollectorNavigation(selectedIndex: 4),
        );
      });
}

class PriceHistoryScreen extends StatelessWidget {
  const PriceHistoryScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(backgroundColor: AppColors.navy, title: const Text('Historial de precios')),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('price_history').orderBy('effectiveDate', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final prices = snapshot.data!.docs;
        if (prices.isEmpty) return const Center(child: Text('Aún no hay cambios de precio.'));
        return ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Historial de precios', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          ...prices.asMap().entries.map((entry) { final d = entry.value.data(); final effective=d['effectiveDate']; final date=effective is Timestamp ? effective.toDate() : null; return Card(margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('\$${_number(d['price']).toStringAsFixed(2)} / L', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)), Text(entry.key == 0 ? 'Vigente desde: ${date == null ? 'Sin fecha' : _formatDate(date)}' : 'Vigencia: ${date == null ? 'Sin fecha' : _formatDate(date)}') ])), Chip(label: Text(entry.key == 0 ? 'Actual' : 'Anterior'), backgroundColor: entry.key == 0 ? const Color(0xFFDDF4E2) : null)]))); }),
          const SizedBox(height: 14),
          const Card(child: Padding(padding: EdgeInsets.all(14), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.info_outline_rounded, color: AppColors.navy), SizedBox(width: 8), Expanded(child: Text('Nota: si el precio cambia a mitad de quincena, los reportes aplicarán el desglose proporcional correspondiente.'))]))),
        ]);
      },
    ),
    bottomNavigationBar: const _CollectorNavigation(selectedIndex: 4),
  );
}

class _CollectorDrawerHeader extends StatelessWidget {
  const _CollectorDrawerHeader({this.name});
  final String? name;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (name != null && name!.trim().isNotEmpty) {
      return _DrawerHeaderContent(name: name!);
    }
    if (uid == null) return const _DrawerHeaderContent(name: 'Recolector');
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
      builder: (context, snapshot) => _DrawerHeaderContent(
          name: snapshot.data == null
              ? 'Recolector'
              : _text(
                  snapshot.data!.data() ?? {}, 'displayName', 'Recolector')),
    );
  }
}

class _DrawerHeaderContent extends StatelessWidget {
  const _DrawerHeaderContent({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) => Row(children: [
        const CircleAvatar(
          radius: 25,
          backgroundColor: Colors.white,
          child: Icon(Icons.person_rounded, color: AppColors.green, size: 31),
        ),
        const SizedBox(width: 13),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 17)),
            const SizedBox(height: 3),
            const Text('Recolector',
                style: TextStyle(color: Color(0xD9FFFFFF))),
          ]),
        ),
      ]);
}

class ProviderHubScreen extends StatefulWidget {
  const ProviderHubScreen({super.key});
  @override
  State<ProviderHubScreen> createState() => _ProviderHubScreenState();
}

class _ProviderHubScreenState extends State<ProviderHubScreen> {
  final _search = TextEditingController();
  bool _fortnight = false;

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const LoginScreen();
    return Scaffold(
      appBar: AppBar(backgroundColor: AppColors.navy, title: const _LactiHeader(subtitle: 'Proveedores'), centerTitle: true, actions: [IconButton(icon: const Icon(Icons.person_add_alt_1_rounded), tooltip: 'Agregar proveedor', onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const QuickAddProviderScreen())))]),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('producers').where('collectorId', isEqualTo: uid).snapshots(),
        builder: (context, producerSnapshot) {
          if (!producerSnapshot.hasData) return const Center(child: CircularProgressIndicator());
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('deliveries').where('collectorId', isEqualTo: uid).snapshots(),
            builder: (context, deliverySnapshot) {
              if (!deliverySnapshot.hasData) return const Center(child: CircularProgressIndicator());
              final now = DateTime.now(); final start = _fortnightStart(now); final end = _fortnightEnd(now);
              final query = _search.text.toLowerCase();
              final producers = producerSnapshot.data!.docs.where((p) => p.data()['active'] != false && ('${_text(p.data(),'displayName','')} ${_text(p.data(),'code','')}'.toLowerCase().contains(query))).toList();
              num litersFor(String id) => deliverySnapshot.data!.docs.where((d) { final day=d.data()['deliveryDate']; return d.data()['producerId']==id && day is Timestamp && (_fortnight ? !day.toDate().isBefore(start)&&!day.toDate().isAfter(end) : _sameLocalDay(day.toDate(),now)); }).fold<num>(0,(sum,d)=>sum+_number(d.data()['liters']));
              return Column(children: [
                Padding(padding: const EdgeInsets.fromLTRB(16,16,16,8), child: TextField(controller:_search,onChanged:(_)=>setState((){}),decoration:const InputDecoration(prefixIcon:Icon(Icons.search_rounded),hintText:'Buscar por nombre o código...'))),
                Padding(padding:const EdgeInsets.symmetric(horizontal:16), child: SegmentedButton<bool>(segments:const [ButtonSegment(value:false,label:Text('Día')),ButtonSegment(value:true,label:Text('Quincena'))],selected:{_fortnight},onSelectionChanged:(v)=>setState(()=>_fortnight=v.first))),
                const SizedBox(height:10),
                Expanded(child: ListView.separated(padding:const EdgeInsets.all(16),itemCount:producers.length,separatorBuilder:(_,__)=>const SizedBox(height:9),itemBuilder:(context,i){final p=producers[i];final liters=litersFor(p.id);return Card(child:ListTile(title:Text(_text(p.data(),'displayName','Sin nombre'),style:const TextStyle(fontWeight:FontWeight.w800)),subtitle:Text('Código: ${_text(p.data(),'code',p.id)}'),trailing:Text('${_litersText(liters)} L',style:const TextStyle(fontSize:18,fontWeight:FontWeight.w900)),onTap:()=>Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>ProviderFullDetail(producer:p)))));}),),
              ]);
            });
        }),
      drawer: const CollectorDrawer(), bottomNavigationBar: const _CollectorNavigation(selectedIndex:2));
  }
}

class ProviderFullDetail extends StatefulWidget {
  const ProviderFullDetail({super.key,required this.producer});
  final DocumentSnapshot<Map<String,dynamic>> producer;
  @override State<ProviderFullDetail> createState()=>_ProviderFullDetailState();
}
class _ProviderFullDetailState extends State<ProviderFullDetail>{
  bool fortnight=true;
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final data = widget.producer.data() ?? {};
    final now = DateTime.now();
    final start = _fortnightStart(now);
    final end = _fortnightEnd(now);
    return Scaffold(
      appBar: AppBar(backgroundColor: AppColors.navy, title: const Text('Detalle de proveedor'), actions: [IconButton(icon: const Icon(Icons.edit_rounded), tooltip: 'Editar proveedor', onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProviderEditScreen(producer: widget.producer))))]),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('price_history').snapshots(),
        builder: (context, priceSnapshot) {
          if (!priceSnapshot.hasData) return const Center(child: CircularProgressIndicator());
          final prices = priceSnapshot.data!.docs.map((item) => item.data()).toList();
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('deliveries').where('collectorId', isEqualTo: uid).snapshots(),
            builder: (context, deliverySnapshot) {
              if (!deliverySnapshot.hasData) return const Center(child: CircularProgressIndicator());
              final rows = deliverySnapshot.data!.docs.where((d) { final x=d.data()['deliveryDate']; return d.data()['producerId']==widget.producer.id && x is Timestamp && (fortnight ? !x.toDate().isBefore(start) && !x.toDate().isAfter(end) : _sameLocalDay(x.toDate(), now)); }).toList()..sort((a,b)=>(b.data()['deliveryDate'] as Timestamp).compareTo(a.data()['deliveryDate'] as Timestamp));
              final liters = rows.fold<num>(0, (total, d) => total + _number(d.data()['liters']));
              final payment = rows.fold<num>(0, (total, d) { final values=d.data(); return total + _number(values['liters']) * _deliveryPrice(values, prices); });
              return ListView(padding: const EdgeInsets.all(16), children: [
                Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_text(data,'displayName','Sin nombre'),style:const TextStyle(fontSize:23,fontWeight:FontWeight.w900)), Text(_text(data,'code',widget.producer.id))])), Chip(label: Text(data['active'] != false ? 'Activo' : 'Inactivo'), backgroundColor: data['active'] != false ? const Color(0xFFDDF4E2) : const Color(0xFFFFE2DE))]),
                const SizedBox(height: 12),
                SegmentedButton<bool>(segments: const [ButtonSegment(value:false,label:Text('Día')),ButtonSegment(value:true,label:Text('Quincena'))], selected: {fortnight}, onSelectionChanged: (v) => setState(() => fortnight=v.first)),
                const SizedBox(height: 12),
                Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [Text(fortnight ? 'Litros acumulados' : 'Litros de hoy'), Text('${_litersText(liters)} L',style:const TextStyle(fontSize:29,fontWeight:FontWeight.w900)), Text('Pago estimado: \$${payment.toStringAsFixed(2)}',style:const TextStyle(fontSize:18,color:AppColors.green,fontWeight:FontWeight.w800))]))),
                const SizedBox(height:14), const Text('Historial diario',style:TextStyle(fontSize:18,fontWeight:FontWeight.w900)),
                ...rows.map((d) { final x=d.data(); return Card(child:ListTile(title:Text(_formatDate((x['deliveryDate'] as Timestamp).toDate())), subtitle:Text('${_litersText(_number(x['liters']))} L · \$${_deliveryPrice(x, prices).toStringAsFixed(2)}/L'), trailing:Row(mainAxisSize:MainAxisSize.min,children:[IconButton(icon:const Icon(Icons.edit_rounded),tooltip:'Corregir entrega',onPressed:()=>_showEditDeliverySheet(context,widget.producer,d,(x['deliveryDate'] as Timestamp).toDate())),const Icon(Icons.check_circle,color:AppColors.green)]))); }),
                const SizedBox(height:12), Text('Teléfono: ${_text(data,'phone','No registrado')}'), Text('Comunidad: ${_text(data,'community','No registrada')}'), Text('Ingreso: ${_date(data['registeredAt'])}')
              ]);
            },
          );
        },
      ),
    );
  }
}

class ProviderHubDetail extends StatelessWidget {
  const ProviderHubDetail({super.key,required this.producer,required this.fortnight});
  final DocumentSnapshot<Map<String,dynamic>> producer; final bool fortnight;
  @override Widget build(BuildContext context) { final uid=FirebaseAuth.instance.currentUser?.uid; final data=producer.data()??{}; final now=DateTime.now(); final start=_fortnightStart(now); final end=_fortnightEnd(now); return Scaffold(appBar:AppBar(backgroundColor:AppColors.navy,title:const Text('Detalle de proveedor')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('deliveries').where('collectorId',isEqualTo:uid).snapshots(),builder:(context,s){if(!s.hasData)return const Center(child:CircularProgressIndicator());final rows=s.data!.docs.where((d){final day=d.data()['deliveryDate'];if(d.data()['producerId']!=producer.id||day is! Timestamp)return false;final value=day.toDate();return fortnight?!value.isBefore(start)&&!value.isAfter(end):_sameLocalDay(value,now);}).toList()..sort((a,b)=>(b.data()['deliveryDate'] as Timestamp).compareTo(a.data()['deliveryDate'] as Timestamp));final liters=rows.fold<num>(0,(v,d)=>v+_number(d.data()['liters']));return ListView(padding:const EdgeInsets.all(16),children:[Text(_text(data,'displayName','Sin nombre'),style:const TextStyle(fontSize:24,fontWeight:FontWeight.w900)),Text(_text(data,'code',producer.id)),const SizedBox(height:14),Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(children:[Text('Litros ${fortnight?'acumulados':'de hoy'}'),Text('${_litersText(liters)} L',style:const TextStyle(fontSize:28,fontWeight:FontWeight.w900)),const SizedBox(height:8),Text('Pago estimado: \$${(liters*0.44).toStringAsFixed(2)}',style:const TextStyle(fontSize:18,fontWeight:FontWeight.w800,color:AppColors.green))]))),const SizedBox(height:16),const Text('Historial diario',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800)),...rows.map((d){final x=d.data();return Card(child:ListTile(title:Text(_formatDate((x['deliveryDate'] as Timestamp).toDate())),trailing:Text('${_litersText(_number(x['liters']))} L')));})]);}));}
}

class QuickAddProviderScreen extends StatefulWidget {
  const QuickAddProviderScreen({super.key});
  @override State<QuickAddProviderScreen> createState() => _QuickAddProviderScreenState();
}
class _QuickAddProviderScreenState extends State<QuickAddProviderScreen> {
  final _form=GlobalKey<FormState>(); final _name=TextEditingController(); final _phone=TextEditingController(); final _community=TextEditingController(); final _code='PR-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}'; bool _saving=false;
  @override void dispose(){_name.dispose();_phone.dispose();_community.dispose();super.dispose();}
  Future<void> _save() async {if(!(_form.currentState?.validate()??false))return;final uid=FirebaseAuth.instance.currentUser?.uid;if(uid==null)return;setState(()=>_saving=true);try{final profile=await FirebaseFirestore.instance.collection('users').doc(uid).get();await FirebaseFirestore.instance.collection('producers').add({'displayName':_name.text.trim(),'code':_code,'phone':_phone.text.trim(),'community':_community.text.trim(),'collectorId':uid,'collectorName':_text(profile.data()??{},'displayName','Recolector'),'routeName':_text(profile.data()??{},'routeName','Sin asignar'),'active':true,'registeredAt':FieldValue.serverTimestamp(),'monthlyLiters':0,'monthlyDeliveries':0});if(mounted)Navigator.of(context).pop();}finally{if(mounted)setState(()=>_saving=false);}}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(backgroundColor:AppColors.navy,title:const Text('Agregar proveedor')),body:SingleChildScrollView(padding:const EdgeInsets.all(20),child:Form(key:_form,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Datos del proveedor',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900)),const SizedBox(height:8),const Text('Quedará asignado automáticamente a usted.'),const SizedBox(height:20),TextFormField(controller:_name,textCapitalization:TextCapitalization.words,decoration:const InputDecoration(labelText:'Nombre *',hintText:'Nombre completo'),validator:(v)=>v==null||v.trim().isEmpty?'Ingrese el nombre.':null),const SizedBox(height:14),TextFormField(initialValue:_code,enabled:false,decoration:const InputDecoration(labelText:'Código (automático)')),const SizedBox(height:14),TextFormField(controller:_phone,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'Teléfono (opcional)',hintText:'Ej. 099123456')),const SizedBox(height:14),TextFormField(controller:_community,textCapitalization:TextCapitalization.words,decoration:const InputDecoration(labelText:'Comunidad (opcional)')),const SizedBox(height:14),TextFormField(initialValue:_formatDate(DateTime.now()),enabled:false,decoration:const InputDecoration(labelText:'Fecha de ingreso')),const SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Activo'),subtitle:const Text('Se podrá registrar su recolección.'),value:true,onChanged:null),const SizedBox(height:16),SizedBox(width:double.infinity,height:52,child:ElevatedButton.icon(onPressed:_saving?null:_save,icon:const Icon(Icons.save_outlined),label:Text(_saving?'Guardando...':'Guardar proveedor'),style:ElevatedButton.styleFrom(backgroundColor:AppColors.green,foregroundColor:Colors.white)))]))));
}

class ProviderEditScreen extends StatefulWidget {
  const ProviderEditScreen({super.key, required this.producer});
  final DocumentSnapshot<Map<String, dynamic>> producer;
  @override State<ProviderEditScreen> createState() => _ProviderEditScreenState();
}

class _ProviderEditScreenState extends State<ProviderEditScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _community;
  late bool _active;
  bool _saving = false;
  @override void initState() { super.initState(); final d=widget.producer.data()??{}; _name=TextEditingController(text:_text(d,'displayName','')); _phone=TextEditingController(text:_text(d,'phone','')); _community=TextEditingController(text:_text(d,'community','')); _active=d['active']!=false; }
  @override void dispose(){_name.dispose();_phone.dispose();_community.dispose();super.dispose();}
  Future<void> _save() async { if(!(_form.currentState?.validate()??false)) return; setState(()=>_saving=true); try { await widget.producer.reference.update({'displayName':_name.text.trim(),'phone':_phone.text.trim(),'community':_community.text.trim(),'active':_active,'updatedAt':FieldValue.serverTimestamp()}); if(mounted) Navigator.of(context).pop(); } finally {if(mounted)setState(()=>_saving=false);} }
  @override Widget build(BuildContext context) { final d=widget.producer.data()??{}; return Scaffold(appBar:AppBar(backgroundColor:AppColors.navy,title:const Text('Editar proveedor')),body:SingleChildScrollView(padding:const EdgeInsets.all(20),child:Form(key:_form,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Datos administrativos',style:TextStyle(fontWeight:FontWeight.w900,fontSize:22)),const SizedBox(height:20),TextFormField(controller:_name,textCapitalization:TextCapitalization.words,decoration:const InputDecoration(labelText:'Nombre *'),validator:(v)=>v==null||v.trim().isEmpty?'Ingrese el nombre.':null),const SizedBox(height:14),TextFormField(initialValue:_text(d,'code',widget.producer.id),enabled:false,decoration:const InputDecoration(labelText:'Código (automático)')),const SizedBox(height:14),TextFormField(controller:_phone,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'Teléfono (opcional)')),const SizedBox(height:14),TextFormField(controller:_community,textCapitalization:TextCapitalization.words,decoration:const InputDecoration(labelText:'Comunidad (opcional)')),const SizedBox(height:14),TextFormField(initialValue:_date(d['registeredAt']),enabled:false,decoration:const InputDecoration(labelText:'Fecha de ingreso')),SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Activo / Inactivo'),subtitle:Text(_active?'Puede recibir registros de recolección.':'No aparecerá para nuevos registros.'),value:_active,activeColor:AppColors.green,onChanged:(v)=>setState(()=>_active=v)),const SizedBox(height:18),SizedBox(width:double.infinity,height:52,child:ElevatedButton.icon(onPressed:_saving?null:_save,icon:const Icon(Icons.save_outlined),label:Text(_saving?'Guardando...':'Guardar cambios'),style:ElevatedButton.styleFrom(backgroundColor:AppColors.green,foregroundColor:Colors.white))) ])))); }
}

class ProducerListScreen extends StatelessWidget {
  const ProducerListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final collectorId = FirebaseAuth.instance.currentUser?.uid;
    if (collectorId == null) return const LoginScreen();

    final producers = FirebaseFirestore.instance
        .collection('producers')
        .where('collectorId', isEqualTo: collectorId)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const _LactiHeader(subtitle: 'Proveedores'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: producers,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _ProducerMessage(
                icon: Icons.lock_outline_rounded,
                title: 'No se pueden cargar los productores',
                text: 'Verifique las reglas de Firestore y la conexión.');
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final documents = snapshot.data!.docs;
          if (documents.isEmpty) {
            return const _ProducerMessage(
              icon: Icons.groups_outlined,
              title: 'Aún no tiene productores asignados',
              text:
                  'El administrador debe crear productores y asignarles su recolector.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
            itemCount: documents.length,
            separatorBuilder: (_, index) => const SizedBox(height: 9),
            itemBuilder: (context, index) {
              final producer = documents[index];
              final data = producer.data();
              final active = data['active'] != false;
              return Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: Color(0xFFE2E6E3))),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE2EFE6),
                    child: Icon(Icons.person_rounded, color: AppColors.green),
                  ),
                  title: Text(_text(data, 'displayName', 'Sin nombre'),
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(_text(data, 'community', 'Sin comunidad')),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(_text(data, 'code', producer.id),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 5),
                      Text(active ? 'Activo' : 'Inactivo',
                          style: TextStyle(
                              color: active
                                  ? AppColors.green
                                  : const Color(0xFFD54B4B),
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) =>
                            ProducerDetailScreen(producer: producer)),
                  ),
                ),
              );
            },
          );
        },
      ),
      drawer: const CollectorDrawer(),
      bottomNavigationBar: const _CollectorNavigation(selectedIndex: 2),
    );
  }
}

class DeliveryHistoryScreen extends StatefulWidget {
  const DeliveryHistoryScreen({super.key});

  @override
  State<DeliveryHistoryScreen> createState() => _DeliveryHistoryScreenState();
}

class _DeliveryHistoryScreenState extends State<DeliveryHistoryScreen> {
  late DateTime _from;
  late DateTime _to;
  late DateTime _appliedFrom;
  late DateTime _appliedTo;
  String? _producerId;
  String? _appliedProducerId;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _from = _fortnightStart(now);
    _to = _fortnightEnd(now);
    _appliedFrom = _from;
    _appliedTo = _to;
  }

  Future<void> _pickDate({required bool from}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: from ? _from : _to,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: from ? 'Fecha desde' : 'Fecha hasta',
    );
    if (selected == null) return;
    setState(() {
      if (from) {
        _from = selected;
        if (_from.isAfter(_to)) _to = selected;
      } else {
        _to = selected;
        if (_to.isBefore(_from)) _from = selected;
      }
    });
  }

  void _apply() => setState(() {
        _appliedFrom = _from;
        _appliedTo = _to;
        _appliedProducerId = _producerId;
      });

  @override
  Widget build(BuildContext context) {
    final collectorId = FirebaseAuth.instance.currentUser?.uid;
    if (collectorId == null) return const LoginScreen();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        title: const Text('Historial', style: TextStyle(fontSize: 16)),
        centerTitle: true,
        actions: const [
          Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.filter_alt_outlined)),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('deliveries')
            .where('collectorId', isEqualTo: collectorId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _ProducerMessage(
                icon: Icons.cloud_off_rounded,
                title: 'No se pudo cargar el historial',
                text: 'Revise su conexión e intente nuevamente.');
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final allDeliveries = snapshot.data!.docs;
          final producers = <String, String>{
            for (final delivery in allDeliveries)
              if (delivery.data()['producerId'] is String)
                delivery.data()['producerId'] as String:
                    _text(delivery.data(), 'producerName', 'Sin nombre'),
          };
          final deliveries = allDeliveries.where((document) {
            final data = document.data();
            final date = data['deliveryDate'];
            if (date is! Timestamp) return false;
            final value = date.toDate();
            final start = DateTime(
                _appliedFrom.year, _appliedFrom.month, _appliedFrom.day);
            final end = DateTime(
                _appliedTo.year, _appliedTo.month, _appliedTo.day, 23, 59, 59);
            return !value.isBefore(start) &&
                !value.isAfter(end) &&
                (_appliedProducerId == null ||
                    data['producerId'] == _appliedProducerId);
          }).toList()
            ..sort((a, b) {
              final first = (a.data()['deliveryDate'] as Timestamp).toDate();
              final second = (b.data()['deliveryDate'] as Timestamp).toDate();
              return second.compareTo(first);
            });
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(children: [
                Expanded(
                    child: _HistoryDateBox(
                        label: 'Fecha desde',
                        value: _from,
                        onTap: () => _pickDate(from: true))),
                const SizedBox(width: 14),
                Expanded(
                    child: _HistoryDateBox(
                        label: 'Fecha hasta',
                        value: _to,
                        onTap: () => _pickDate(from: false))),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: DropdownButtonFormField<String>(
                initialValue: _producerId,
                isExpanded: true,
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFDCE0DC))),
                ),
                items: [
                  const DropdownMenuItem(
                      value: null, child: Text('Todos los productores')),
                  ...producers.entries.map((entry) => DropdownMenuItem(
                      value: entry.key, child: Text(entry.value))),
                ],
                onChanged: (value) => setState(() => _producerId = value),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 53,
                child: ElevatedButton(
                  onPressed: _apply,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(7))),
                  child: const Text('Buscar',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE5E7E5)),
            Expanded(
              child: deliveries.isEmpty
                  ? const _ProducerMessage(
                      icon: Icons.history_toggle_off_rounded,
                      title: 'No hay entregas en este período',
                      text: 'Cambie el filtro o registre una nueva entrega.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      itemCount: deliveries.length,
                      separatorBuilder: (_, index) => const Divider(height: 1),
                      itemBuilder: (context, index) => _HistoryDeliveryRow(
                          delivery: deliveries[index].data()),
                    ),
            ),
          ]);
        },
      ),
      drawer: const CollectorDrawer(),
      bottomNavigationBar: const _CollectorNavigation(selectedIndex: 2),
    );
  }
}

class _HistoryDateBox extends StatelessWidget {
  const _HistoryDateBox(
      {required this.label, required this.value, required this.onTap});
  final String label;
  final DateTime value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 7),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFDCE0DC)),
                borderRadius: BorderRadius.circular(8)),
            child: Row(children: [
              Expanded(
                  child: Text(_formatDate(value),
                      style: const TextStyle(fontSize: 13))),
              const Icon(Icons.calendar_today_outlined, size: 19),
            ]),
          ),
        ),
      ]);
}

class _HistoryDeliveryRow extends StatelessWidget {
  const _HistoryDeliveryRow({required this.delivery});
  final Map<String, dynamic> delivery;

  @override
  Widget build(BuildContext context) {
    final date = (delivery['deliveryDate'] as Timestamp).toDate();
    final temperature = delivery['temperature'];
    final density = delivery['density'];
    final time =
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')} '
        '${date.hour < 12 ? 'a.m.' : 'p.m.'}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(_formatDate(date),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(width: 16),
          Text(time, style: const TextStyle(color: AppColors.muted)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
              child: Text(_text(delivery, 'producerName', 'Sin nombre'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800))),
          Text('${_litersText(_number(delivery['liters']))} L',
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 8),
        Text(
            'Temp: ${temperature is num ? '${temperature.toStringAsFixed(1)} °C' : '—'}    '
            'Dens: ${density is num ? density.toStringAsFixed(3) : '—'}',
            style: const TextStyle(color: AppColors.muted)),
      ]),
    );
  }
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

String _formatLongDate(DateTime date) {
  const months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre'
  ];
  return '${date.day.toString().padLeft(2, '0')} de ${months[date.month - 1]} de ${date.year}';
}

DateTime _fortnightStart(DateTime date) =>
    DateTime(date.year, date.month, date.day <= 15 ? 1 : 16);

DateTime _fortnightEnd(DateTime date) => date.day <= 15
    ? DateTime(date.year, date.month, 15)
    : DateTime(date.year, date.month + 1, 0);

Future<DateTime?> _pickFortnightDate(
    BuildContext context, DateTime initialDate) async {
  final now = DateTime.now();
  final first = _fortnightStart(now);
  final end = _fortnightEnd(now);
  final last = end.isAfter(now) ? DateTime(now.year, now.month, now.day) : end;
  var selected = initialDate.isBefore(first) || initialDate.isAfter(last)
      ? last
      : initialDate;
  return showDialog<DateTime>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Seleccionar fecha'),
      contentPadding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      content: SizedBox(
        width: 330,
        child: StatefulBuilder(builder: (context, setDialogState) => CalendarDatePicker(
          initialDate: selected,
          firstDate: first,
          lastDate: last,
          onDateChanged: (value) => setDialogState(() => selected = value),
        )),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.of(dialogContext).pop(selected), child: const Text('Confirmar')),
      ],
    ),
  );
}

String _deliveryKey(String collectorId, String producerId, DateTime date) =>
    '${collectorId}_${producerId}_${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';

class CollectorReportsScreen extends StatefulWidget {
  const CollectorReportsScreen({super.key});

  @override
  State<CollectorReportsScreen> createState() => _CollectorReportsScreenState();
}

class _CollectorReportsScreenState extends State<CollectorReportsScreen> {
  late DateTime _from;
  late DateTime _to;
  late DateTime _appliedFrom;
  late DateTime _appliedTo;
  String _reportType = 'Producción por fecha';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _from = _fortnightStart(now);
    _to = _fortnightEnd(now);
    _appliedFrom = _from;
    _appliedTo = _to;
  }

  Future<void> _pickDate(bool from) async {
    final date = await showDatePicker(
      context: context,
      initialDate: from ? _from : _to,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: from ? 'Fecha desde' : 'Fecha hasta',
    );
    if (date == null) return;
    setState(() {
      if (from) {
        _from = date;
        if (_from.isAfter(_to)) _to = date;
      } else {
        _to = date;
        if (_to.isBefore(_from)) _from = date;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final collectorId = FirebaseAuth.instance.currentUser?.uid;
    if (collectorId == null) return const LoginScreen();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        leading: Builder(
          builder: (context) => IconButton(
              icon: const Icon(Icons.menu_rounded),
              onPressed: () => Scaffold.of(context).openDrawer()),
        ),
        title: const _LactiHeader(subtitle: 'Reportes y pagos'),
        centerTitle: true,
        actions: const [
          Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.filter_alt_outlined)),
        ],
      ),
      drawer: const CollectorDrawer(),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('price_history').snapshots(),
        builder: (context, priceSnapshot) {
          if (!priceSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final priceHistory = priceSnapshot.data!.docs
              .map((document) => document.data())
              .toList();
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('producers')
            .where('collectorId', isEqualTo: collectorId)
            .snapshots(),
        builder: (context, producerSnapshot) {
          if (!producerSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('deliveries')
                .where('collectorId', isEqualTo: collectorId)
                .snapshots(),
            builder: (context, deliverySnapshot) {
              if (!deliverySnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final start = DateTime(
                  _appliedFrom.year, _appliedFrom.month, _appliedFrom.day);
              final end = DateTime(_appliedTo.year, _appliedTo.month,
                  _appliedTo.day, 23, 59, 59);
              final deliveries = deliverySnapshot.data!.docs.where((document) {
                final date = document.data()['deliveryDate'];
                return date is Timestamp &&
                    !date.toDate().isBefore(start) &&
                    !date.toDate().isAfter(end);
              }).toList();
              final activeProducers = producerSnapshot.data!.docs
                  .where((document) => document.data()['active'] != false)
                  .length;
              final liters = deliveries.fold<num>(
                  0,
                  (total, document) =>
                      total + _number(document.data()['liters']));
              final deliveryPayments = <String, num>{};
              for (final delivery in deliveries) {
                final values = delivery.data();
                final date = (values['deliveryDate'] as Timestamp).toDate();
                deliveryPayments[delivery.id] = _number(values['liters']) *
                    _deliveryPrice(values, priceHistory);
              }
              final totalPayment = deliveryPayments.values
                  .fold<num>(0, (sum, value) => sum + value);
              final appliedPrices = deliveries.map((delivery) =>
                  _deliveryPrice(delivery.data(), priceHistory)).toSet();
              final priceLabel = appliedPrices.length == 1
                  ? '\$${appliedPrices.first.toStringAsFixed(2)}'
                  : 'Según fecha';
              final dailyLiters = <DateTime, num>{};
              for (final delivery in deliveries) {
                final date =
                    (delivery.data()['deliveryDate'] as Timestamp).toDate();
                final day = DateTime(date.year, date.month, date.day);
                dailyLiters[day] = (dailyLiters[day] ?? 0) +
                    _number(delivery.data()['liters']);
              }
              final days = _appliedTo.difference(_appliedFrom).inDays + 1;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Período de pago',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 7),
                      DropdownButtonFormField<String>(
                        initialValue: _reportType,
                        isExpanded: true,
                        decoration: InputDecoration(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 14),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(
                                    color: Color(0xFFDCE0DC)))),
                        items: const [
                          DropdownMenuItem(
                              value: 'Producción por fecha',
                              child: Text('Quincena actual')),
                        ],
                        onChanged: (value) =>
                            setState(() => _reportType = value ?? _reportType),
                      ),
                      const SizedBox(height: 20),
                      Row(children: [
                        Expanded(
                            child: _HistoryDateBox(
                                label: 'Fecha desde',
                                value: _from,
                                onTap: () => _pickDate(true))),
                        const SizedBox(width: 14),
                        Expanded(
                            child: _HistoryDateBox(
                                label: 'Fecha hasta',
                                value: _to,
                                onTap: () => _pickDate(false))),
                      ]),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(17),
                        decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFE2E6E2)),
                            borderRadius: BorderRadius.circular(10)),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Resumen de la quincena',
                                  style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 16),
                              _ReportLine('Total productores activos',
                                  '$activeProducers'),
                              _ReportLine(
                                  'Total entregas', '${deliveries.length}'),
                              _ReportLine(
                                  'Litros totales', '${_litersText(liters)} L'),
                              _ReportLine('Promedio diario',
                                  '${_litersText(liters / days)} L'),
                              const Divider(),
                              _ReportLine('Precio por litro',
                                  priceLabel),
                              _ReportLine('Total a pagar',
                                  '\$${totalPayment.toStringAsFixed(2)}'),
                            ]),
                      ),
                      const SizedBox(height: 26),
                      SizedBox(
                        height: 54,
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                  builder: (_) => ReportChartScreen(
                                      from: _appliedFrom,
                                      to: _appliedTo,
                                      dailyLiters: dailyLiters))),
                          icon: const Icon(Icons.bar_chart_rounded),
                          label: const Text('Ver gráfico',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.green,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(7))),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 54,
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                  builder: (_) => PaymentsAndReceiptsScreen(
                                      from: _appliedFrom,
                                      to: _appliedTo,
                                      collectorId: collectorId,
                                      producers: producerSnapshot.data!.docs
                                          .map((producer) => <String, dynamic>{
                                                ...producer.data(),
                                                'id': producer.id,
                                              })
                                          .toList(),
                                      deliveries: deliveries
                                          .map((delivery) {
                                            final values = Map<String, dynamic>.from(
                                                delivery.data());
                                            values['_payment'] =
                                                deliveryPayments[delivery.id];
                                            values['_appliedPrice'] =
                                                _deliveryPrice(values, priceHistory);
                                            return values;
                                          })
                                          .toList(),
                                      pricePerLiter: appliedPrices.isEmpty
                                          ? 0.44
                                          : appliedPrices.first.toDouble()))),
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: const Text('Ver pagos y comprobantes'),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.green,
                              side: const BorderSide(color: AppColors.green),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(7))),
                        ),
                      ),
                    ]),
              );
            },
          );
        },
          );
        },
      ),
      bottomNavigationBar: const _CollectorNavigation(selectedIndex: 3),
    );
  }
}

class PaymentsAndReceiptsScreen extends StatefulWidget {
  const PaymentsAndReceiptsScreen({super.key, required this.from, required this.to, required this.collectorId, required this.producers, required this.deliveries, required this.pricePerLiter});
  final DateTime from;
  final DateTime to;
  final String collectorId;
  final List<Map<String, dynamic>> producers;
  final List<Map<String, dynamic>> deliveries;
  final double pricePerLiter;
  @override State<PaymentsAndReceiptsScreen> createState() => _PaymentsAndReceiptsScreenState();
}

class _PaymentsAndReceiptsScreenState extends State<PaymentsAndReceiptsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _search = TextEditingController();
  @override void initState() { super.initState(); _tabs = TabController(length: 4, vsync: this); }
  @override void dispose() { _tabs.dispose(); _search.dispose(); super.dispose(); }
  String get _periodKey => '${widget.collectorId}_${widget.from.year}${widget.from.month.toString().padLeft(2,'0')}${widget.from.day.toString().padLeft(2,'0')}';

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: AppColors.navy,
      title: const Text('Reportes'),
      bottom: TabBar(
        controller: _tabs,
        isScrollable: true,
        labelColor: Colors.white,
        unselectedLabelColor: const Color(0xCCFFFFFF),
        indicatorColor: const Color(0xFF7FD1A5),
        indicatorWeight: 3,
        tabs: const [
          Tab(text: 'Resumen'),
          Tab(text: 'Pagos'),
          Tab(text: 'Cierre'),
          Tab(text: 'Comprobantes'),
        ],
      ),
    ),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('payment_adjustments').where('collectorId', isEqualTo: widget.collectorId).snapshots(),
      builder: (context, snapshot) {
        final adjustments = <String, Map<String, dynamic>>{};
        if (snapshot.hasData) for (final doc in snapshot.data!.docs) { final data=doc.data(); if (data['periodKey']==_periodKey) adjustments[_text(data,'producerId','')]=data; }
        final settlements = _settlements(widget.producers, widget.deliveries, adjustments);
        return TabBarView(controller: _tabs, children: [
          _MatrixReport(from: widget.from, to: widget.to, producers: widget.producers, deliveries: widget.deliveries),
          _PaymentsTab(search: _search, settlements: settlements, onChanged: () => setState(() {}), onEdit: (item) => _editDiscount(context, item)),
          _CloseFortnightTab(periodKey: _periodKey, collectorId: widget.collectorId, from: widget.from, to: widget.to, settlements: settlements, producers: widget.producers, deliveries: widget.deliveries),
          _ReceiptsTab(from: widget.from, to: widget.to, settlements: settlements),
        ]);
      },
    ),
    bottomNavigationBar: const _CollectorNavigation(selectedIndex: 3),
  );

  Future<void> _editDiscount(BuildContext context, _Settlement item) async {
    final amount = TextEditingController(text: item.discount.toStringAsFixed(2));
    final concept = TextEditingController(text: item.concept);
    final form = GlobalKey<FormState>();
    await showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (sheetContext) => Padding(padding: EdgeInsets.fromLTRB(20,20,20,MediaQuery.viewInsetsOf(sheetContext).bottom+20), child: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Editar descuento', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)), const SizedBox(height: 16),
      Text('${item.name} · Subtotal: \$${item.subtotal.toStringAsFixed(2)}'), const SizedBox(height: 12),
      TextFormField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal:true), decoration: const InputDecoration(labelText:'Valor del descuento', prefixText:'\$ '), validator: (value) { final number=num.tryParse((value??'').replaceAll(',','.')); if(number==null||number<0||number>item.subtotal)return 'Debe estar entre \$0.00 y \$${item.subtotal.toStringAsFixed(2)}.'; return null; }),
      const SizedBox(height: 12), TextFormField(controller: concept, decoration: const InputDecoration(labelText:'Concepto', hintText:'Adelanto, Queso / Llevó queso, transporte u otro')), const SizedBox(height: 18),
      Row(children:[Expanded(child:OutlinedButton(onPressed:()=>Navigator.of(sheetContext).pop(), child:const Text('Cancelar'))), const SizedBox(width:10), Expanded(child:ElevatedButton(onPressed: () async { if(!(form.currentState?.validate()??false))return; await FirebaseFirestore.instance.collection('payment_adjustments').doc('${_periodKey}_${item.id}').set({'collectorId':widget.collectorId,'periodKey':_periodKey,'producerId':item.id,'amount':num.parse(amount.text.replaceAll(',','.')),'concept':concept.text.trim().isEmpty?'Descuento':concept.text.trim(),'updatedAt':FieldValue.serverTimestamp()}); if(sheetContext.mounted)Navigator.of(sheetContext).pop(); }, style:ElevatedButton.styleFrom(backgroundColor:AppColors.green,foregroundColor:Colors.white), child:const Text('Guardar')))])
    ]))));
    amount.dispose(); concept.dispose();
  }
}

/* Versión inicial reemplazada por componentes formateados a continuación.
class _MatrixReport extends StatelessWidget {
  const _MatrixReport({required this.from, required this.to, required this.producers, required this.deliveries});
  final DateTime from; final DateTime to; final List<Map<String,dynamic>> producers; final List<Map<String,dynamic>> deliveries;
  @override Widget build(BuildContext context) { final days=List<DateTime>.generate(to.difference(from).inDays+1,(i)=>DateTime(from.year,from.month,from.day+i)); final byKey=<String,Map<String,dynamic>>{}; for(final d in deliveries){final raw=d['deliveryDate'];if(raw is Timestamp)byKey['${d['producerId']}_${_formatDate(raw.toDate())}']=d;} final active=producers.where((p)=>p['active']!=false).toList(); return SingleChildScrollView(padding:const EdgeInsets.all(16), child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Resumen: ${_formatDate(from)} - ${_formatDate(to)}',style:const TextStyle(fontWeight:FontWeight.w900,fontSize:18)),const SizedBox(height:12),SingleChildScrollView(scrollDirection:Axis.horizontal,child:Table(border:TableBorder.all(color:AppColors.border),defaultColumnWidth:const FixedColumnWidth(72),children:[TableRow(decoration:const BoxDecoration(color:Color(0xFFEAF1F3)),children:[const SizedBox(width:128,child:Padding(padding:EdgeInsets.all(8),child:Text('Proveedor',style:TextStyle(fontWeight:FontWeight.w800))),...days.map((d)=>Padding(padding:const EdgeInsets.all(8),child:Text('${d.day}',textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800))),),const Padding(padding:EdgeInsets.all(8),child:Text('Total',style:TextStyle(fontWeight:FontWeight.w800)))]),...active.map((p){final id=_text(p,'id',_text(p,'code','')); final producerId=p['id'] is String?p['id']:''; num total=0; final row=<Widget>[SizedBox(width:128,child:Padding(padding:const EdgeInsets.all(8),child:Text(_text(p,'displayName','Sin nombre')))]; for(final day in days){final delivery=byKey['${producerId}_${_formatDate(day)}']; final value=delivery==null?null:_number(delivery['liters']); if(value!=null)total+=value; row.add(Padding(padding:const EdgeInsets.all(8),child:Text(value==null?'—':_litersText(value),textAlign:TextAlign.center)));} row.add(Padding(padding:const EdgeInsets.all(8),child:Text(_litersText(total),textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)))); return TableRow(children:row);}),TableRow(decoration:const BoxDecoration(color:Color(0xFFEAF6ED)),children:[const Padding(padding:EdgeInsets.all(8),child:Text('Total diario',style:TextStyle(fontWeight:FontWeight.w900)),),...days.map((day){final total=active.fold<num>(0,(sum,p){final pid=p['id'];final item=byKey['${pid}_${_formatDate(day)}'];return sum+(item==null?0:_number(item['liters']));});return Padding(padding:const EdgeInsets.all(8),child:Text(_litersText(total),textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w900)));}),Padding(padding:const EdgeInsets.all(8),child:Text(_litersText(deliveries.fold<num>(0,(sum,d)=>sum+_number(d['liters']))),textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w900)))])])),const SizedBox(height:14),const Text('— = pendiente o sin registro. 0.00 = entrega confirmada sin litros.',style:TextStyle(fontSize:12,color:AppColors.muted))])); }
}

class _PaymentsTab extends StatelessWidget { const _PaymentsTab({required this.search,required this.settlements,required this.onChanged,required this.onEdit}); final TextEditingController search; final List<_Settlement> settlements; final VoidCallback onChanged; final ValueChanged<_Settlement> onEdit; @override Widget build(BuildContext context){final items=settlements.where((s)=>'${s.name} ${s.code}'.toLowerCase().contains(search.text.toLowerCase())).toList();return Column(children:[Padding(padding:const EdgeInsets.all(16),child:TextField(controller:search,onChanged:(_)=>onChanged(),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Buscar productor o código...'))),Expanded(child:ListView.separated(padding:const EdgeInsets.fromLTRB(16,0,16,16),itemCount:items.length,separatorBuilder:(_,__)=>const SizedBox(height:8),itemBuilder:(context,i){final s=items[i];return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text(s.name,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:16))),Text('\$${s.net.toStringAsFixed(2)}',style:const TextStyle(fontWeight:FontWeight.w900,color:AppColors.green,fontSize:17))]),Text('${_litersText(s.liters)} L · Subtotal: \$${s.subtotal.toStringAsFixed(2)}'),const SizedBox(height:4),Text('Descuento: \$${s.discount.toStringAsFixed(2)}${s.concept.isEmpty?'':' · ${s.concept}'}'),Align(alignment:Alignment.centerRight,child:TextButton(onPressed:()=>onEdit(s),child:const Text('Editar desc.')))]));}))]);}}

class _CloseFortnightTab extends StatelessWidget { const _CloseFortnightTab({required this.periodKey,required this.collectorId,required this.from,required this.to,required this.settlements,required this.producers,required this.deliveries}); final String periodKey; final String collectorId; final DateTime from; final DateTime to; final List<_Settlement> settlements; final List<Map<String,dynamic>> producers; final List<Map<String,dynamic>> deliveries; @override Widget build(BuildContext context)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('fortnight_closures').doc(periodKey).snapshots(),builder:(context,snapshot){final state=snapshot.data?.data()?['status'] as String? ?? 'En curso'; final now=DateTime.now();final isEnded=!to.isAfter(DateTime(now.year,now.month,now.day)); final pending=producers.where((p)=>p['active']!=false).length>settlements.length;return Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[_StatusLine('En curso',state=='En curso'),_StatusLine('En revisión',state=='En revisión'),_StatusLine('Cerrada',state=='Cerrada'),const SizedBox(height:22),OutlinedButton.icon(onPressed:()=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(pending?'Hay proveedores sin liquidación. Revise la matriz.':'No hay pendientes de liquidación.'))),icon:const Icon(Icons.fact_check_outlined),label:const Text('Revisar pendientes')),const SizedBox(height:10),ElevatedButton.icon(onPressed:state=='Cerrada'||!isEnded||pending?null:() async {await FirebaseFirestore.instance.collection('fortnight_closures').doc(periodKey).set({'collectorId':collectorId,'from':Timestamp.fromDate(from),'to':Timestamp.fromDate(to),'status':'Cerrada','closedAt':FieldValue.serverTimestamp()});},style:ElevatedButton.styleFrom(backgroundColor:AppColors.green,foregroundColor:Colors.white),icon:const Icon(Icons.lock_outline),label:const Text('Cerrar quincena')),const SizedBox(height:16),Text(!isEnded?'La quincena solo puede cerrarse al terminar el período.':pending?'Existen proveedores sin liquidación.':'Al cerrar se bloquea el período; una reapertura debe quedar registrada.',style:const TextStyle(color:AppColors.muted))]);});}

class _StatusLine extends StatelessWidget { const _StatusLine(this.text,this.active); final String text;final bool active;@override Widget build(BuildContext context)=>Card(margin:const EdgeInsets.only(bottom:8),child:ListTile(leading:Icon(active?Icons.check_circle:Icons.circle_outlined,color:active?AppColors.green:AppColors.muted),title:Text(text,style:TextStyle(fontWeight:active?FontWeight.w800:FontWeight.w400))));}

class _ReceiptsTab extends StatefulWidget { const _ReceiptsTab({required this.from,required this.to,required this.settlements});final DateTime from;final DateTime to;final List<_Settlement> settlements;@override State<_ReceiptsTab> createState()=>_ReceiptsTabState();}
class _ReceiptsTabState extends State<_ReceiptsTab>{bool loading=false;Future<void> _pdf(bool share)async{setState(()=>loading=true);try{final bytes=await _receiptPdf(widget.from,widget.to,widget.settlements);if(share){await Printing.sharePdf(bytes:bytes,filename:'comprobantes_${_formatDate(widget.from).replaceAll('/','-')}.pdf');}else{await Printing.layoutPdf(onLayout:(_)=>bytes);}}finally{if(mounted)setState(()=>loading=false);}}@override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[const Icon(Icons.receipt_long_rounded,size:76,color:AppColors.green),const SizedBox(height:12),const Text('Comprobantes',textAlign:TextAlign.center,style:TextStyle(fontSize:23,fontWeight:FontWeight.w900)),Text('${widget.settlements.length} comprobantes · ${((widget.settlements.length+15)/16).floor()} página(s) A4',textAlign:TextAlign.center),const SizedBox(height:24),ElevatedButton.icon(onPressed:loading?null:()=>_pdf(false),style:ElevatedButton.styleFrom(backgroundColor:AppColors.green,foregroundColor:Colors.white),icon:const Icon(Icons.visibility_outlined),label:Text(loading?'Generando...':'Vista previa PDF')),const SizedBox(height:10),OutlinedButton.icon(onPressed:loading?null:()=>_pdf(true),icon:const Icon(Icons.share_outlined),label:const Text('Generar y compartir PDF')),const SizedBox(height:15),const Text('Se genera un único archivo PDF con hasta 16 comprobantes por hoja A4 (4 × 4), con línea de corte.',textAlign:TextAlign.center,style:TextStyle(color:AppColors.muted))]));}

class _Settlement { _Settlement({required this.id,required this.name,required this.code});final String id;final String name;final String code;num liters=0;num subtotal=0;num discount=0;String concept='';num get net=>subtotal-discount;}
List<_Settlement> _settlements(List<Map<String,dynamic>> producers,List<Map<String,dynamic>> deliveries,Map<String,Map<String,dynamic>> adjustments){final all=<String,_Settlement>{};for(final p in producers){final id=p['id'] as String? ?? '';if(id.isNotEmpty)all[id]=_Settlement(id:id,name:_text(p,'displayName','Sin nombre'),code:_text(p,'code',id));}for(final d in deliveries){final id=d['producerId'] as String? ?? '';final value=all.putIfAbsent(id,()=>_Settlement(id:id,name:_text(d,'producerName','Sin nombre'),code:_text(d,'producerCode',id)));value.liters+=_number(d['liters']);value.subtotal+=_number(d['_payment']);}for(final e in all.entries){final a=adjustments[e.key];if(a!=null){e.value.discount=_number(a['amount']);e.value.concept=_text(a,'concept','');}}return all.values.toList()..sort((a,b)=>a.name.compareTo(b.name));}
Future<List<int>> _receiptPdf(DateTime from,DateTime to,List<_Settlement> settlements) async {final pdf=pw.Document();pdf.addPage(pw.MultiPage(pageFormat:PdfPageFormat.a4,margin:const pw.EdgeInsets.all(18),build:(_)=>[pw.Wrap(spacing:4,runSpacing:4,children:settlements.map((s)=>pw.Container(width:133,height:170,padding:const pw.EdgeInsets.all(7),decoration:pw.BoxDecoration(border:pw.Border.all(color:PdfColors.blueGrey,width:.7)),child:pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[pw.Text('Don Paguay · Comprobante',style:pw.TextStyle(fontWeight:pw.FontWeight.bold,fontSize:10)),pw.Divider(),pw.Text('Prov.: ${s.name}',style:pw.TextStyle(fontWeight:pw.FontWeight.bold,fontSize:9)),pw.Text('Qna.: ${_formatDate(from)} - ${_formatDate(to)}',style:const pw.TextStyle(fontSize:8)),pw.Text('Litros: ${s.liters.toStringAsFixed(2)} L',style:const pw.TextStyle(fontSize:8)),pw.Text('Subt.: \$${s.subtotal.toStringAsFixed(2)}',style:const pw.TextStyle(fontSize:8)),pw.Text('Desc.: \$${s.discount.toStringAsFixed(2)}',style:const pw.TextStyle(fontSize:8)),if(s.concept.isNotEmpty)pw.Text(s.concept,style:const pw.TextStyle(fontSize:7)),pw.Spacer(),pw.Container(width:double.infinity,color:PdfColors.blueGrey800,padding:const pw.EdgeInsets.all(4),child:pw.Text('TOTAL: \$${s.net.toStringAsFixed(2)} USD',style:pw.TextStyle(color:PdfColors.white,fontWeight:pw.FontWeight.bold,fontSize:9),textAlign:pw.TextAlign.center))]))).toList())]);return pdf.save();}

*/

class _MatrixReport extends StatelessWidget {
  const _MatrixReport({required this.from, required this.to, required this.producers, required this.deliveries});
  final DateTime from;
  final DateTime to;
  final List<Map<String, dynamic>> producers;
  final List<Map<String, dynamic>> deliveries;

  @override
  Widget build(BuildContext context) {
    final days = List<DateTime>.generate(to.difference(from).inDays + 1, (i) => DateTime(from.year, from.month, from.day + i));
    final records = <String, Map<String, dynamic>>{};
    for (final delivery in deliveries) {
      final date = delivery['deliveryDate'];
      if (date is Timestamp) records['${delivery['producerId']}_${_formatDate(date.toDate())}'] = delivery;
    }
    final active = producers.where((item) => item['active'] != false).toList();
    final rows = <TableRow>[
      TableRow(decoration: const BoxDecoration(color: Color(0xFFEAF1F3)), children: [
        _matrixCell('Proveedor', bold: true),
        ...days.map((day) => _matrixCell('${day.day}', bold: true)),
        _matrixCell('Total', bold: true),
      ]),
    ];
    for (final producer in active) {
      final id = producer['id'] as String? ?? '';
      num total = 0;
      final cells = <Widget>[_matrixCell(_text(producer, 'displayName', 'Sin nombre'))];
      for (final day in days) {
        final record = records['${id}_${_formatDate(day)}'];
        final liters = record == null ? null : _number(record['liters']);
        if (liters != null) total += liters;
        cells.add(_matrixCell(liters == null ? '—' : _litersText(liters)));
      }
      cells.add(_matrixCell(_litersText(total), bold: true));
      rows.add(TableRow(children: cells));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Resumen: ${_formatDate(from)} - ${_formatDate(to)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(border: TableBorder.all(color: AppColors.border), defaultColumnWidth: const FixedColumnWidth(70), children: rows),
        ),
        const SizedBox(height: 12),
        const Text('— = pendiente o sin registro. 0,00 = entrega confirmada sin litros.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
      ]),
    );
  }

  Widget _matrixCell(String value, {bool bold = false}) => SizedBox(
    width: 70,
    child: Padding(padding: const EdgeInsets.all(8), child: Text(value, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: bold ? FontWeight.w800 : FontWeight.w400))),
  );
}

class _PaymentsTab extends StatelessWidget {
  const _PaymentsTab({required this.search, required this.settlements, required this.onChanged, required this.onEdit});
  final TextEditingController search;
  final List<_Settlement> settlements;
  final VoidCallback onChanged;
  final ValueChanged<_Settlement> onEdit;
  @override
  Widget build(BuildContext context) {
    final query = search.text.toLowerCase();
    final results = settlements.where((item) => '${item.name} ${item.code}'.toLowerCase().contains(query)).toList();
    return Column(children: [
      Padding(padding: const EdgeInsets.all(16), child: TextField(controller: search, onChanged: (_) => onChanged(), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar productor o código...'))),
      Expanded(child: ListView.separated(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), itemCount: results.length, separatorBuilder: (_, __) => const SizedBox(height: 8), itemBuilder: (context, index) {
        final item = results[index];
        return Card(child: ListTile(
          title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text('${_litersText(item.liters)} L · Subtotal: \$${item.subtotal.toStringAsFixed(2)}\nDescuento: \$${item.discount.toStringAsFixed(2)}${item.concept.isEmpty ? '' : ' · ${item.concept}'}'),
          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text('\$${item.net.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.green, fontWeight: FontWeight.w900)), TextButton(onPressed: () => onEdit(item), child: const Text('Editar'))]),
        ));
      })),
    ]);
  }
}

class _CloseFortnightTab extends StatelessWidget {
  const _CloseFortnightTab({required this.periodKey, required this.collectorId, required this.from, required this.to, required this.settlements, required this.producers, required this.deliveries});
  final String periodKey;
  final String collectorId;
  final DateTime from;
  final DateTime to;
  final List<_Settlement> settlements;
  final List<Map<String, dynamic>> producers;
  final List<Map<String, dynamic>> deliveries;
  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('fortnight_closures').doc(periodKey).snapshots(),
    builder: (context, snapshot) {
      final status = snapshot.data?.data()?['status'] as String? ?? 'En curso';
      final today = DateTime.now();
      final ended = !to.isAfter(DateTime(today.year, today.month, today.day));
      return Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _StatusLine('En curso', status == 'En curso'),
        _StatusLine('En revisión', status == 'En revisión'),
        _StatusLine('Cerrada', status == 'Cerrada'),
        const SizedBox(height: 20),
        OutlinedButton.icon(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Revise la matriz para completar registros pendientes.'))), icon: const Icon(Icons.fact_check_outlined), label: const Text('Revisar pendientes')),
        const SizedBox(height: 10),
        ElevatedButton.icon(onPressed: status == 'Cerrada' || !ended ? null : () => FirebaseFirestore.instance.collection('fortnight_closures').doc(periodKey).set({'collectorId': collectorId, 'from': Timestamp.fromDate(from), 'to': Timestamp.fromDate(to), 'status': 'Cerrada', 'closedAt': FieldValue.serverTimestamp()}), style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, foregroundColor: Colors.white), icon: const Icon(Icons.lock_outline), label: const Text('Cerrar quincena')),
        const SizedBox(height: 14),
        Text(ended ? 'El cierre queda registrado y requiere autorización para una reapertura.' : 'La quincena solo puede cerrarse cuando termine el período.', style: const TextStyle(color: AppColors.muted)),
      ]));
    },
  );
}

class _StatusLine extends StatelessWidget {
  const _StatusLine(this.label, this.active);
  final String label;
  final bool active;
  @override Widget build(BuildContext context) => Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(leading: Icon(active ? Icons.check_circle : Icons.circle_outlined, color: active ? AppColors.green : AppColors.muted), title: Text(label, style: TextStyle(fontWeight: active ? FontWeight.w800 : FontWeight.w400))));
}

class _ReceiptsTab extends StatefulWidget {
  const _ReceiptsTab({required this.from, required this.to, required this.settlements});
  final DateTime from;
  final DateTime to;
  final List<_Settlement> settlements;
  @override State<_ReceiptsTab> createState() => _ReceiptsTabState();
}

class _ReceiptsTabState extends State<_ReceiptsTab> {
  bool _loading = false;
  Future<void> _generate(bool share) async {
    setState(() => _loading = true);
    try {
      final bytes = await _receiptPdf(widget.from, widget.to, widget.settlements);
      if (share) {
        await Printing.sharePdf(bytes: bytes, filename: 'comprobantes_${_formatDate(widget.from).replaceAll('/', '-')}.pdf');
      } else {
        await Printing.layoutPdf(onLayout: (_) => bytes);
      }
    } finally { if (mounted) setState(() => _loading = false); }
  }
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const Icon(Icons.receipt_long_rounded, size: 76, color: AppColors.green),
    const SizedBox(height: 12), const Text('Comprobantes', textAlign: TextAlign.center, style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
    Text('${widget.settlements.length} comprobantes · ${((widget.settlements.length + 15) ~/ 16)} página(s) A4', textAlign: TextAlign.center),
    const SizedBox(height: 24),
    ElevatedButton.icon(onPressed: _loading ? null : () => _generate(false), style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, foregroundColor: Colors.white), icon: const Icon(Icons.visibility_outlined), label: Text(_loading ? 'Generando...' : 'Vista previa PDF')),
    const SizedBox(height: 10), OutlinedButton.icon(onPressed: _loading ? null : () => _generate(true), icon: const Icon(Icons.share_outlined), label: const Text('Generar y compartir PDF')),
    const SizedBox(height: 15), const Text('Un archivo PDF con hasta 16 comprobantes por hoja A4 (4 × 4) y líneas de corte.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
  ]));
}

class _Settlement {
  _Settlement({required this.id, required this.name, required this.code});
  final String id; final String name; final String code;
  num liters = 0; num subtotal = 0; num discount = 0; String concept = '';
  num get net => subtotal - discount;
}

List<_Settlement> _settlements(List<Map<String, dynamic>> producers, List<Map<String, dynamic>> deliveries, Map<String, Map<String, dynamic>> adjustments) {
  final values = <String, _Settlement>{};
  for (final producer in producers) { final id = producer['id'] as String? ?? ''; if (id.isNotEmpty) values[id] = _Settlement(id: id, name: _text(producer, 'displayName', 'Sin nombre'), code: _text(producer, 'code', id)); }
  for (final delivery in deliveries) { final id = delivery['producerId'] as String? ?? ''; final item = values.putIfAbsent(id, () => _Settlement(id: id, name: _text(delivery, 'producerName', 'Sin nombre'), code: _text(delivery, 'producerCode', id))); item.liters += _number(delivery['liters']); item.subtotal += _number(delivery['_payment']); }
  for (final entry in values.entries) { final adjustment = adjustments[entry.key]; if (adjustment != null) { entry.value.discount = _number(adjustment['amount']); entry.value.concept = _text(adjustment, 'concept', ''); } }
  return values.values.toList()..sort((a, b) => a.name.compareTo(b.name));
}

Future<Uint8List> _receiptPdf(DateTime from, DateTime to, List<_Settlement> settlements) async {
  final pdf = pw.Document();
  pdf.addPage(pw.MultiPage(pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(18), build: (_) => [
    pw.Wrap(spacing: 4, runSpacing: 4, children: settlements.map((item) => pw.Container(width: 133, height: 170, padding: const pw.EdgeInsets.all(7), decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.blueGrey)), child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text('Don Paguay · Comprobante', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)), pw.Divider(),
      pw.Text('Prov.: ${item.name}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
      pw.Text('Qna.: ${_formatDate(from)} - ${_formatDate(to)}', style: const pw.TextStyle(fontSize: 8)),
      pw.Text('Litros: ${item.liters.toStringAsFixed(2)} L', style: const pw.TextStyle(fontSize: 8)),
      pw.Text('Subt.: \$${item.subtotal.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 8)),
      pw.Text('Desc.: \$${item.discount.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 8)),
      pw.Spacer(), pw.Container(width: double.infinity, color: PdfColors.blueGrey800, padding: const pw.EdgeInsets.all(4), child: pw.Text('TOTAL: \$${item.net.toStringAsFixed(2)} USD', textAlign: pw.TextAlign.center, style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 9))),
    ]))).toList()),
  ]));
  return pdf.save();
}

class PaymentSummaryScreen extends StatelessWidget {
  const PaymentSummaryScreen(
      {super.key,
      required this.from,
      required this.to,
      required this.deliveries,
      required this.pricePerLiter});

  final DateTime from;
  final DateTime to;
  final List<Map<String, dynamic>> deliveries;
  final double pricePerLiter;

  @override
  Widget build(BuildContext context) {
    final grouped = <String, _ProviderPayment>{};
    for (final delivery in deliveries) {
      final id = _text(delivery, 'producerId', 'sin-id');
      final current = grouped[id] ?? _ProviderPayment(
          name: _text(delivery, 'producerName', 'Sin nombre'),
          code: _text(delivery, 'producerCode', id));
      current.liters += _number(delivery['liters']);
      current.total += _number(delivery['_payment']) == 0 && _number(delivery['liters']) > 0
          ? _number(delivery['liters']) * pricePerLiter
          : _number(delivery['_payment']);
      grouped[id] = current;
    }
    final payments = grouped.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final liters = payments.fold<num>(0, (total, payment) => total + payment.liters);
    final total = payments.fold<num>(0, (sum, payment) => sum + payment.total);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Pagos y comprobantes', style: TextStyle(fontSize: 16)),
        centerTitle: true,
      ),
      body: Column(children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
              color: const Color(0xFFEAF6ED),
              borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Quincena: ${_formatDate(from)} - ${_formatDate(to)}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _PaymentTotal('Proveedores', '${payments.length}')),
              Expanded(child: _PaymentTotal('Litros', '${_litersText(liters)} L')),
              Expanded(child: _PaymentTotal('Total', '\$${total.toStringAsFixed(2)}')),
            ]),
          ]),
        ),
        Expanded(
          child: payments.isEmpty
              ? const _ProducerMessage(
                  icon: Icons.receipt_long_outlined,
                  title: 'No hay registros en esta quincena',
                  text: 'Registre litros para calcular los pagos.')
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: payments.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final payment = payments[index];
                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                        side: const BorderSide(color: Color(0xFFE1E7E2))),
                      child: ListTile(
                        leading: const CircleAvatar(
                            backgroundColor: Color(0xFFE4F2E7),
                            child: Icon(Icons.person_rounded, color: AppColors.green)),
                        title: Text(payment.name,
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text('${payment.code} · ${_litersText(payment.liters)} L'),
                        trailing: Text('\$${payment.total.toStringAsFixed(2)}',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.green)),
                      ),
                    );
                  }),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
          child: SizedBox(
            height: 53,
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: payments.isEmpty
                  ? null
                  : () => showDialog<void>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        icon: const Icon(Icons.picture_as_pdf_rounded,
                            color: AppColors.green, size: 38),
                        title: const Text('Comprobantes de pago'),
                        content: Text(
                            'Se prepararán ${payments.length} comprobantes para la quincena seleccionada. La exportación PDF se conectará en el siguiente paso.'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.of(dialogContext).pop(),
                              child: const Text('Entendido')),
                        ],
                      )),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('Ver comprobantes PDF'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7))),
            ),
          ),
        ),
      ]),
      bottomNavigationBar: const _CollectorNavigation(selectedIndex: 3),
    );
  }
}

class _ProviderPayment {
  _ProviderPayment({required this.name, required this.code});
  final String name;
  final String code;
  num liters = 0;
  num total = 0;
}

class _PaymentTotal extends StatelessWidget {
  const _PaymentTotal(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          const SizedBox(height: 3),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      );
}

class ReportChartScreen extends StatelessWidget {
  const ReportChartScreen(
      {super.key,
      required this.from,
      required this.to,
      required this.dailyLiters});
  final DateTime from;
  final DateTime to;
  final Map<DateTime, num> dailyLiters;

  @override
  Widget build(BuildContext context) {
    final dates = <DateTime>[];
    for (var day = DateTime(from.year, from.month, from.day);
        !day.isAfter(to);
        day = day.add(const Duration(days: 1))) {
      dates.add(day);
    }
    final maxValue = dailyLiters.values
        .fold<num>(0, (max, value) => value > max ? value : max);
    return Scaffold(
      appBar: AppBar(
        title:
            const Text('Gráfico de producción', style: TextStyle(fontSize: 16)),
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${_formatDate(from)} - ${_formatDate(to)}',
              style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 24),
          Expanded(
            child: dates.isEmpty || maxValue == 0
                ? const _ProducerMessage(
                    icon: Icons.bar_chart_rounded,
                    title: 'No hay datos para graficar',
                    text: 'Registre entregas dentro del período seleccionado.',
                  )
                : Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 18, 14, 8),
                    decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE2E6E2)),
                        borderRadius: BorderRadius.circular(10)),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: (dates.length * 54).clamp(320, 2000).toDouble(),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: dates.map((date) {
                            final value = dailyLiters[date] ?? 0;
                            final height = (value / maxValue * 190)
                                .clamp(4, 190)
                                .toDouble();
                            return SizedBox(
                              width: 54,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(value == 0 ? '' : _litersText(value),
                                      style: const TextStyle(fontSize: 10)),
                                  const SizedBox(height: 5),
                                  Container(
                                      width: 27,
                                      height: height,
                                      decoration: BoxDecoration(
                                          color: AppColors.green,
                                          borderRadius:
                                              const BorderRadius.vertical(
                                                  top: Radius.circular(4)))),
                                  const SizedBox(height: 8),
                                  Text('${date.day}/${date.month}',
                                      style: const TextStyle(fontSize: 10)),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 17),
          Text('Máximo diario: ${_litersText(maxValue)} L',
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

class _ReportLine extends StatelessWidget {
  const _ReportLine(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(children: [
          Expanded(child: Text(label)),
          Text(value,
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        ]),
      );
}

class DailyRegistrationScreen extends StatefulWidget {
  const DailyRegistrationScreen(
      {super.key, this.initialDate, this.initialProducerId});
  final DateTime? initialDate;
  final String? initialProducerId;

  @override
  State<DailyRegistrationScreen> createState() =>
      _DailyRegistrationScreenState();
}

class _DailyRegistrationScreenState extends State<DailyRegistrationScreen> {
  final _search = TextEditingController();
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? DateTime.now();
  }

  Future<void> _changeDate() async {
    final date = await _pickFortnightDate(context, _selectedDate);
    if (date != null) setState(() => _selectedDate = date);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final collectorId = FirebaseAuth.instance.currentUser?.uid;
    if (collectorId == null) return const LoginScreen();
    return Scaffold(
      appBar: AppBar(
        title: const _LactiHeader(subtitle: 'Registro diario'),
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: const [
          Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.more_vert_rounded)),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('producers')
            .where('collectorId', isEqualTo: collectorId)
            .snapshots(),
        builder: (context, producerSnapshot) {
          if (producerSnapshot.hasError) {
            return const _ProducerMessage(
                icon: Icons.cloud_off_rounded,
                title: 'No se pueden cargar productores',
                text: 'Revise su conexión e intente nuevamente.');
          }
          if (!producerSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('deliveries')
                  .where('collectorId', isEqualTo: collectorId)
                  .snapshots(),
              builder: (context, deliverySnapshot) {
                if (!deliverySnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final query = _search.text.trim().toLowerCase();
                final producers = producerSnapshot.data!.docs.where((document) {
                  final data = document.data();
                  final text = '${_text(data, 'displayName', '')} ${_text(data, 'code', '')}'
                      .toLowerCase();
                  return data['active'] != false &&
                      (widget.initialProducerId == null ||
                          document.id == widget.initialProducerId) &&
                      (query.isEmpty || text.contains(query));
                }).toList();
                final existing = <String, DocumentSnapshot<Map<String, dynamic>>>{};
                for (final delivery in deliverySnapshot.data!.docs) {
                  final data = delivery.data();
                  final date = data['deliveryDate'];
                  final producerId = data['producerId'];
                  if (date is Timestamp && producerId is String &&
                      _sameLocalDay(date.toDate(), _selectedDate)) {
                    existing[producerId] = delivery;
                  }
                }
                return Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: InkWell(
                      onTap: _changeDate,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                        decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFDCE2DC)),
                            borderRadius: BorderRadius.circular(8)),
                        child: Row(children: [
                          const Icon(Icons.calendar_today_outlined, size: 18,
                              color: AppColors.green),
                          const SizedBox(width: 9),
                          Expanded(child: Text(_formatLongDate(_selectedDate),
                              style: const TextStyle(fontWeight: FontWeight.w700))),
                          const Icon(Icons.expand_more_rounded),
                        ]),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 6, 20, 8),
                    child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Buscar proveedor',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'Nombre o código del proveedor...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(children: [
                      const Icon(Icons.wb_sunny_outlined, color: Color(0xFFD99721)),
                      const SizedBox(width: 8),
                      Text('Registros de ${_formatDate(_selectedDate)}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: producers.isEmpty
                        ? const _ProducerMessage(
                            icon: Icons.search_off_rounded,
                            title: 'No se encontraron proveedores',
                            text: 'Cambie la búsqueda o solicite una asignación.')
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                            itemCount: producers.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final producer = producers[index];
                              final record = existing[producer.id];
                              final isRegistered = record != null;
                              return Card(
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                  side: const BorderSide(color: Color(0xFFE2E8E3))),
                                child: ListTile(
                                  leading: const CircleAvatar(
                                    backgroundColor: Color(0xFFE3F1E6),
                                    child: Icon(Icons.person_rounded, color: AppColors.green)),
                                  title: Text(_text(producer.data(), 'displayName', 'Sin nombre'),
                                      style: const TextStyle(fontWeight: FontWeight.w800)),
                                  subtitle: Text(isRegistered
                                      ? '${_litersText(_number(record.data()?['liters']))} L registrados'
                                      : 'Pendiente de registro'),
                                  trailing: IconButton(
                                    icon: Icon(isRegistered ? Icons.edit_rounded : Icons.add_circle_outline_rounded,
                                        color: AppColors.green),
                                    tooltip: isRegistered ? 'Actualizar registro' : 'Registrar entrega',
                                    onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                                      builder: (_) => NewDeliveryScreen(
                                        producer: producer,
                                        selectedDate: _selectedDate,
                                        existingDelivery: record,
                                      ),
                                    )),
                                  ),
                                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                                    builder: (_) => NewDeliveryScreen(
                                      producer: producer,
                                      selectedDate: _selectedDate,
                                      existingDelivery: record,
                                    ),
                                  )),
                                ),
                              );
                            },
                          ),
                  ),
                ]);
              });
        },
      ),
      drawer: const CollectorDrawer(),
      bottomNavigationBar: const _CollectorNavigation(selectedIndex: 1),
    );
  }
}

class DailyRecordsScreen extends StatefulWidget {
  const DailyRecordsScreen({super.key, required this.date});
  final DateTime date;

  @override
  State<DailyRecordsScreen> createState() => _DailyRecordsScreenState();
}

class _DailyRecordsScreenState extends State<DailyRecordsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final collectorId = FirebaseAuth.instance.currentUser?.uid;
    if (collectorId == null) return const LoginScreen();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        title: const _LactiHeader(subtitle: 'Registros del día'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('deliveries')
            .where('collectorId', isEqualTo: collectorId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final records = snapshot.data!.docs.where((doc) {
            final value = doc.data()['deliveryDate'];
            return value is Timestamp && _sameLocalDay(value.toDate(), widget.date);
          }).toList();
          final query = _search.text.trim().toLowerCase();
          final shownRecords = records.where((doc) => query.isEmpty ||
              '${_text(doc.data(), 'producerName', '')} ${_text(doc.data(), 'producerCode', '')}'
                  .toLowerCase().contains(query)).toList();
          final total = records.fold<num>(0, (sum, item) => sum + _number(item.data()['liters']));
          return Column(children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.calendar_today_outlined, color: AppColors.green),
                  title: Text(_formatLongDate(widget.date), style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('Total diario: ${_litersText(total)} L'),
                ),
              ),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Buscar proveedor o código...'),
            )),
            Expanded(child: shownRecords.isEmpty
                ? const _ProducerMessage(icon: Icons.event_busy_outlined, title: 'Sin registros en esta fecha', text: 'Puede registrar una nueva entrega desde Registro.')
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                    itemCount: shownRecords.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final record = shownRecords[index];
                      final data = record.data();
                      return Card(child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.person_rounded, color: AppColors.green)),
                        title: Text(_text(data, 'producerName', 'Sin nombre'), style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text(_number(data['liters']) == 0
                            ? '0 L · Sin entrega'
                            : '${_litersText(_number(data['liters']))} L'),
                        trailing: IconButton(icon: const Icon(Icons.edit_rounded, color: AppColors.green), onPressed: () async {
                          final producer = await FirebaseFirestore.instance.collection('producers').doc(data['producerId'] as String).get();
                          if (context.mounted && producer.exists) {
                            _showEditDeliverySheet(context, producer, record, widget.date);
                          }
                        }),
                      ));
                    },
                  )),
          ]);
        },
      ),
      bottomNavigationBar: const _CollectorNavigation(selectedIndex: 1),
    );
  }
}

class PendingDeliveriesScreen extends StatelessWidget {
  const PendingDeliveriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final collectorId = FirebaseAuth.instance.currentUser?.uid;
    if (collectorId == null) return const LoginScreen();
    final today = DateTime.now();
    final start = _fortnightStart(today);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        title: const _LactiHeader(subtitle: 'Pendientes de la quincena'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('producers').where('collectorId', isEqualTo: collectorId).snapshots(),
        builder: (context, producerSnapshot) {
          if (!producerSnapshot.hasData) return const Center(child: CircularProgressIndicator());
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('deliveries').where('collectorId', isEqualTo: collectorId).snapshots(),
            builder: (context, deliverySnapshot) {
              if (!deliverySnapshot.hasData) return const Center(child: CircularProgressIndicator());
              final registered = <String>{};
              for (final delivery in deliverySnapshot.data!.docs) {
                final data = delivery.data();
                final day = data['deliveryDate'];
                final producerId = data['producerId'];
                if (day is Timestamp && producerId is String) registered.add('${producerId}_${_formatDate(day.toDate())}');
              }
              final pending = <({DocumentSnapshot<Map<String, dynamic>> producer, DateTime date})>[];
              for (var day = start; day.isBefore(DateTime(today.year, today.month, today.day)); day = day.add(const Duration(days: 1))) {
                for (final producer in producerSnapshot.data!.docs.where((item) => item.data()['active'] != false)) {
                  if (!registered.contains('${producer.id}_${_formatDate(day)}')) pending.add((producer: producer, date: day));
                }
              }
              return pending.isEmpty
                  ? const _ProducerMessage(icon: Icons.check_circle_outline, title: 'Sin pendientes', text: 'Todos los proveedores tienen registros en los días anteriores de esta quincena.')
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: pending.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 9),
                      itemBuilder: (context, index) {
                        final item = pending[index];
                        return Card(child: ListTile(
                          leading: Text('${item.date.day}\n${item.date.month}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900)),
                          title: Text(_text(item.producer.data() ?? {}, 'displayName', 'Sin nombre'), style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: const Text('Pendiente de registro'),
                          trailing: FilledButton(
                            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DailyRegistrationScreen(initialDate: item.date, initialProducerId: item.producer.id))),
                            child: const Text('Ir a registro'),
                          ),
                        ));
                      });
            },
          );
        },
      ),
    );
  }
}

Future<void> _showEditDeliverySheet(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> producer,
    DocumentSnapshot<Map<String, dynamic>> delivery,
    DateTime date) async {
  final data = delivery.data() ?? {};
  final liters = TextEditingController(text: _number(data['liters']).toString());
  final observation = TextEditingController(text: _text(data, 'observation', ''));
  final reason = TextEditingController(text: _text(data, 'correctionReason', ''));
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: StatefulBuilder(builder: (context, setSheetState) {
        var saving = false;
        Future<void> save() async {
          final value = double.tryParse(liters.text.trim().replaceAll(',', '.'));
          if (value == null || value < 0 || reason.text.trim().isEmpty) return;
          setSheetState(() => saving = true);
          await delivery.reference.update({
            'liters': value,
            'observation': observation.text.trim(),
            'correctionReason': reason.text.trim(),
            'correctedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          if (context.mounted) Navigator.of(context).pop();
        }
        Future<void> cancelRecord() async {
          if (reason.text.trim().isEmpty) return;
          final confirmed = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                    title: const Text('Anular registro'),
                    content: const Text('El registro se conservará como anulado y dejará de sumar litros. ¿Desea continuar?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
                      FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Anular')),
                    ],
                  ));
          if (confirmed != true) return;
          await delivery.reference.update({
            'liters': 0,
            'status': 'cancelled',
            'cancellationReason': reason.text.trim(),
            'correctedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          if (context.mounted) Navigator.of(context).pop();
        }
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          decoration: const BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)))),
              const SizedBox(height: 16),
              const Text('Editar registro', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 14),
              Text('Proveedor: ${_text(producer.data() ?? {}, 'displayName', 'Sin nombre')}', style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('Fecha: ${_formatLongDate(date)}'),
              const SizedBox(height: 16),
              Text('Valor anterior: ${_litersText(_number(data['liters']))} L', style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 10),
              TextField(controller: liters, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Nuevo valor (L)')),
              const SizedBox(height: 12),
              TextField(controller: observation, decoration: const InputDecoration(labelText: 'Observación')),
              const SizedBox(height: 12),
              TextField(controller: reason, maxLines: 2, decoration: const InputDecoration(labelText: 'Motivo de la corrección', hintText: 'Ej. Error de digitación')),
              const SizedBox(height: 18),
              SizedBox(width: double.infinity, height: 50, child: ElevatedButton.icon(
                onPressed: saving ? null : save,
                icon: const Icon(Icons.save_outlined),
                label: Text(saving ? 'Guardando...' : 'Guardar cambios'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, foregroundColor: Colors.white),
              )),
              const SizedBox(height: 8),
              Center(child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar'))),
              Center(child: TextButton(
                onPressed: saving ? null : cancelRecord,
                style: TextButton.styleFrom(foregroundColor: const Color(0xFFB3261E)),
                child: const Text('Anular registro'),
              )),
            ],
          )),
        );
      }),
    ),
  );
  liters.dispose(); observation.dispose(); reason.dispose();
}

class NewDeliveryScreen extends StatefulWidget {
  const NewDeliveryScreen(
      {super.key,
      required this.producer,
      required this.selectedDate,
      this.existingDelivery});
  final DocumentSnapshot<Map<String, dynamic>> producer;
  final DateTime selectedDate;
  final DocumentSnapshot<Map<String, dynamic>>? existingDelivery;

  @override
  State<NewDeliveryScreen> createState() => _NewDeliveryScreenState();
}

class _NewDeliveryScreenState extends State<NewDeliveryScreen> {
  final _form = GlobalKey<FormState>();
  final _liters = TextEditingController();
  final _observation = TextEditingController();
  final _correctionReason = TextEditingController();
  bool _saving = false;

  bool get _isEditing => widget.existingDelivery != null;

  @override
  void initState() {
    super.initState();
    final data = widget.existingDelivery?.data();
    if (data != null) {
      _liters.text = _number(data['liters']).toString();
      _observation.text = _text(data, 'observation', '');
      _correctionReason.text = _text(data, 'correctionReason', '');
    }
  }

  @override
  void dispose() {
    _liters.dispose();
    _observation.dispose();
    _correctionReason.dispose();
    super.dispose();
  }

  double? _decimal(String value) =>
      double.tryParse(value.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final collectorId = FirebaseAuth.instance.currentUser?.uid;
    if (collectorId == null) return;
    final data = widget.producer.data()!;
    final date = DateTime(widget.selectedDate.year, widget.selectedDate.month,
        widget.selectedDate.day);
    setState(() => _saving = true);
    try {
      final historySnapshot = await FirebaseFirestore.instance
          .collection('price_history')
          .get();
      final price = _priceForDate(
          date, historySnapshot.docs.map((document) => document.data()));
      final delivery = <String, dynamic>{
        'producerId': widget.producer.id,
        'producerName': _text(data, 'displayName', 'Sin nombre'),
        'producerCode': _text(data, 'code', widget.producer.id),
        'collectorId': collectorId,
        'liters': _decimal(_liters.text),
        'observation': _observation.text.trim(),
        'deliveryDate': Timestamp.fromDate(date),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (_isEditing) {
        delivery['correctionReason'] = _correctionReason.text.trim();
        delivery['correctedAt'] = FieldValue.serverTimestamp();
      }
      final document = widget.existingDelivery == null
          ? FirebaseFirestore.instance
              .collection('deliveries')
              .doc(_deliveryKey(collectorId, widget.producer.id, date))
          : widget.existingDelivery!.reference;
      if (_isEditing) {
        await document.update(delivery);
      } else {
        delivery['createdAt'] = FieldValue.serverTimestamp();
        // La tarifa queda congelada con la entrega, incluso si luego se
        // registra una tarifa retroactiva para otra fecha.
        delivery['unitPrice'] = price;
        await document.set(delivery);
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
          builder: (_) => DeliverySuccessScreen(
              producerName: _text(data, 'displayName', 'Sin nombre'),
              producerCode: _text(data, 'code', widget.producer.id),
              liters: _decimal(_liters.text) ?? 0,
              date: date,
              wasEdited: _isEditing)));
    } on FirebaseException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('No se pudo guardar la entrega. Intente otra vez.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final producer = widget.producer.data()!;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Actualizar registro' : 'Nueva entrega',
            style: const TextStyle(fontSize: 16)),
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: const [
          Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(Icons.more_vert_rounded)),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Form(
          key: _form,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                  radius: 35,
                  backgroundColor: Color(0xFFE7ECE8),
                  child: Icon(Icons.person_rounded,
                      size: 44, color: AppColors.green)),
              title: Row(children: [
                Expanded(
                  child: Text(_text(producer, 'displayName', 'Sin nombre'),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: AppColors.green,
                      borderRadius: BorderRadius.circular(5)),
                  child: Text(_text(producer, 'code', widget.producer.id),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800)),
                ),
              ]),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                    'Comunidad: ${_text(producer, 'community', 'Sin comunidad')}',
                    style: const TextStyle(fontSize: 13)),
              ),
            ),
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 18),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F8F3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 17, color: AppColors.green),
                const SizedBox(width: 8),
                Text(_formatLongDate(widget.selectedDate),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ),
            const Divider(height: 30, color: Color(0xFFE5E7E5)),
            const _FieldTitle('Litros entregados *'),
            const SizedBox(height: 8),
            SizedBox(
              height: 73,
              child: TextFormField(
                controller: _liters,
                autofocus: true,
                textAlign: TextAlign.center,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style:
                    const TextStyle(fontSize: 29, fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  hintText: '0,00',
                  hintStyle: const TextStyle(color: Color(0xFF9DA39F)),
                  contentPadding: EdgeInsets.zero,
                  suffixIcon: Container(
                    width: 51,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                        border:
                            Border(left: BorderSide(color: Color(0xFFDDE1DD)))),
                    child: const Text('L',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFD6DAD6))),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFD6DAD6))),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide:
                          const BorderSide(color: AppColors.green, width: 1.5)),
                ),
                validator: (value) {
                  final liters = _decimal(value ?? '');
                  return liters == null || liters < 0
                      ? 'Ingrese 0 o una cantidad positiva.'
                      : null;
                },
              ),
            ),
            const SizedBox(height: 22),
            const _FieldTitle('Observación'),
            const SizedBox(height: 6),
            SizedBox(
              height: 58,
              child: TextFormField(
                controller: _observation,
                maxLines: 1,
                decoration: InputDecoration(
                  hintText: 'Leche en buen estado',
                  hintStyle: const TextStyle(fontSize: 13),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFDCE0DC))),
                ),
              ),
            ),
            if (_isEditing) ...[
              const SizedBox(height: 18),
              const _FieldTitle('Motivo de la corrección'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _correctionReason,
                maxLines: 2,
                decoration: const InputDecoration(
                    hintText: 'Ej. Error de digitación'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Indique el motivo de la corrección.'
                    : null,
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5))
                    : const Icon(Icons.save_outlined),
                label: Text(_saving
                    ? 'Guardando...'
                    : _isEditing
                        ? 'Guardar cambios'
                        : 'Guardar registro'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(7))),
              ),
            ),
          ]),
        ),
      ),
      drawer: const CollectorDrawer(),
      bottomNavigationBar: const _CollectorNavigation(selectedIndex: 1),
    );
  }
}

class _DeliveryField extends StatelessWidget {
  const _DeliveryField(
      {required this.label, required this.controller, required this.hint});
  final String label;
  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        TextFormField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(fontSize: 13),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFFDCE0DC))),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Color(0xFFDCE0DC))),
            )),
      ]);
}

class DeliverySuccessScreen extends StatelessWidget {
  const DeliverySuccessScreen(
      {super.key,
      required this.producerName,
      required this.producerCode,
      required this.liters,
      required this.date,
      this.wasEdited = false});
  final String producerName;
  final String producerCode;
  final double liters;
  final DateTime date;
  final bool wasEdited;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF7FBF7),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 18),
            child: Column(children: [
              const CircleAvatar(
                  radius: 38,
                  backgroundColor: AppColors.green,
                  child:
                      Icon(Icons.check_rounded, color: Colors.white, size: 48)),
              const SizedBox(height: 25),
              Text(wasEdited ? '¡Registro actualizado\ncon éxito!' : '¡Entrega registrada\ncon éxito!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
              const SizedBox(height: 28),
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                    side: const BorderSide(color: Color(0xFFE8EBE8))),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                  child: Column(children: [
                    _DeliverySummaryRow(Icons.person_outline_rounded,
                        'Productor', '$producerName ($producerCode)'),
                    _DeliverySummaryRow(Icons.water_drop_outlined, 'Litros',
                        '${liters.toStringAsFixed(2)} L'),
                    _DeliverySummaryRow(Icons.calendar_today_outlined, 'Fecha',
                        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}'),
                    _DeliverySummaryRow(Icons.event_note_outlined, 'Hora',
                        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'),
                  ]),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                    builder: (_) => const DailyRegistrationScreen())),
                    icon: const Icon(Icons.add, size: 25),
                    label: const Text('Nueva entrega',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.green,
                        side: const BorderSide(color: AppColors.green),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(7)))),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                    builder: (_) => const CollectorReportsScreen())),
                    icon: const Icon(Icons.list_alt_rounded),
                    label: const Text('Ver reportes',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(7)))),
              ),
            ]),
          ),
        ),
        drawer: const CollectorDrawer(),
        bottomNavigationBar: const _CollectorNavigation(selectedIndex: 1),
      );
}

class _DeliverySummaryRow extends StatelessWidget {
  const _DeliverySummaryRow(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(children: [
        SizedBox(
            width: 37, child: Icon(icon, color: AppColors.green, size: 24)),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ])),
      ]));
}

class ProducerDetailScreen extends StatelessWidget {
  const ProducerDetailScreen({super.key, required this.producer});
  final DocumentSnapshot<Map<String, dynamic>> producer;

  @override
  Widget build(BuildContext context) {
    final data = producer.data() ?? <String, dynamic>{};
    final active = data['active'] != false;
    final date = _date(data['registeredAt']);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title:
            const Text('Detalle del productor', style: TextStyle(fontSize: 16)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 25, 20, 20),
        child: Column(
          children: [
            Row(children: [
              const CircleAvatar(
                radius: 42,
                backgroundColor: Color(0xFFE2EFE6),
                child: Icon(Icons.person_rounded,
                    size: 52, color: AppColors.green),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(_text(data, 'displayName', 'Sin nombre'),
                            style: const TextStyle(
                                fontSize: 21, fontWeight: FontWeight.w800)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                            color: AppColors.green,
                            borderRadius: BorderRadius.circular(5)),
                        child: Text(_text(data, 'code', producer.id),
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700)),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Text(
                        'Comunidad: ${_text(data, 'community', 'Sin comunidad')}'),
                    const SizedBox(height: 4),
                    Text('Teléfono: ${_text(data, 'phone', 'No registrado')}'),
                  ],
                ),
              )
            ]),
            const SizedBox(height: 25),
            const _SectionHeading('Información'),
            _DetailRow(
                'Cédula', _text(data, 'identification', 'No registrada')),
            _DetailRow('Dirección', _text(data, 'address', 'No registrada')),
            _DetailRow('Fecha de registro', date),
            _DetailRow('Estado', active ? 'Activo' : 'Inactivo',
                valueColor: active ? AppColors.green : const Color(0xFFD54B4B)),
            const SizedBox(height: 25),
            const _SectionHeading('Resumen de entregas'),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE2E6E3)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(children: [
                Expanded(
                    child: _SummaryValue('Litros este mes',
                        '${_number(data['monthlyLiters']).toStringAsFixed(2)} L')),
                const SizedBox(width: 14),
                Expanded(
                    child: _SummaryValue('Entregas',
                        _number(data['monthlyDeliveries']).toInt().toString())),
              ]),
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 50,
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => NewDeliveryScreen(
                            producer: producer, selectedDate: DateTime.now()))),
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Registrar nueva entrega'),
                style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.green,
                    side: const BorderSide(color: AppColors.green)),
              ),
            ),
          ],
        ),
      ),
      drawer: const CollectorDrawer(),
      bottomNavigationBar: const _CollectorNavigation(selectedIndex: 2),
    );
  }
}

class _ProducerMessage extends StatelessWidget {
  const _ProducerMessage(
      {required this.icon, required this.title, required this.text});
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(35),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 52, color: AppColors.green),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            const SizedBox(height: 8),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted)),
          ]),
        ),
      );
}

String _text(Map<String, dynamic> data, String field, String fallback) {
  final value = data[field];
  return value is String && value.trim().isNotEmpty ? value.trim() : fallback;
}

num _number(dynamic value) => value is num ? value : 0;

/// Devuelve la última tarifa cuya vigencia ya había comenzado en la fecha de
/// la entrega. Las entregas anteriores al primer cambio conservan $0.44.
num _priceForDate(DateTime deliveryDate, Iterable<Map<String, dynamic>> history) {
  final day = DateTime(deliveryDate.year, deliveryDate.month, deliveryDate.day);
  num selected = 0.44;
  DateTime? selectedDate;
  for (final item in history) {
    final rawDate = item['effectiveDate'];
    if (rawDate is! Timestamp) continue;
    final effective = rawDate.toDate();
    final effectiveDay = DateTime(effective.year, effective.month, effective.day);
    if (effectiveDay.isAfter(day)) continue;
    if (selectedDate == null || effectiveDay.isAfter(selectedDate)) {
      selectedDate = effectiveDay;
      selected = _number(item['price']);
    }
  }
  return selected;
}

/// Para las entregas nuevas se usa siempre la tarifa guardada en el propio
/// documento. En las entregas antiguas sin esa tarifa, no se aplican cambios
/// de precio creados después de que la entrega fue registrada.
num _deliveryPrice(
    Map<String, dynamic> delivery, Iterable<Map<String, dynamic>> history) {
  final frozen = delivery['unitPrice'];
  if (frozen is num) return frozen;
  final deliveryDate = delivery['deliveryDate'];
  if (deliveryDate is! Timestamp) return 0.44;
  final created = delivery['createdAt'];
  final createdAt = created is Timestamp ? created.toDate() : null;
  final applicable = history.where((item) {
    if (createdAt == null) return true;
    final configured = item['createdAt'];
    return configured is! Timestamp || !configured.toDate().isAfter(createdAt);
  });
  return _priceForDate(deliveryDate.toDate(), applicable);
}

String _date(dynamic value) {
  if (value is! Timestamp) return 'No registrada';
  final date = value.toDate();
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

bool _sameLocalDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

String _litersText(num value) => value.toStringAsFixed(2).replaceAll('.', ',');

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Align(
      alignment: Alignment.centerLeft,
      child: Text(text,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)));
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value, {this.valueColor});
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFE7E9E7)))),
        child: Row(children: [
          Expanded(child: Text(label)),
          Text(value,
              textAlign: TextAlign.right,
              style: TextStyle(
                  color: valueColor ?? AppColors.ink,
                  fontWeight: FontWeight.w600)),
        ]),
      );
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 5),
          Text(value,
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        ],
      );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard(this.value, this.label, this.icon, this.color);
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        height: 88,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: const [
              BoxShadow(color: Color(0x14000000), blurRadius: 5)
            ]),
        child: Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(value,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800)),
                const Spacer(),
                Text(label,
                    style:
                        const TextStyle(fontSize: 10, color: AppColors.muted)),
              ])),
          Icon(icon, color: color, size: 26),
        ]),
      );
}

class _DailySummary extends StatelessWidget {
  const _DailySummary(
      {required this.totalProducers,
      required this.completed,
      required this.missing,
      required this.liters});
  final int totalProducers;
  final int completed;
  final int missing;
  final num liters;

  @override
  Widget build(BuildContext context) {
    final percent =
        totalProducers == 0 ? 0 : ((completed / totalProducers) * 100).round();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFFE5E7E5))),
      child: Column(children: [
        const Spacer(),
        Container(
            height: 92,
            width: 92,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE6E9E6), width: 13)),
            child: Center(
                child: Text('$percent%',
                    style: const TextStyle(fontWeight: FontWeight.w800)))),
        const SizedBox(height: 18),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _Legend(
              color: AppColors.green,
              text: 'Entregas realizadas\n$completed ($percent%)'),
          _Legend(
              color: const Color(0xFFD54B4B),
              text: 'Faltaron\n$missing (${100 - percent}%)'),
        ]),
        const Spacer(),
        const Divider(),
        const Text('Litros recibidos hoy',
            style: TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 4),
        Text('${_litersText(liters)} L',
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});
  final Color color;
  final String text;
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            height: 9,
            width: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 10)),
      ]);
}

class _CollectorNavigation extends StatelessWidget {
  const _CollectorNavigation({this.selectedIndex = 0});
  final int selectedIndex;
  @override
  Widget build(BuildContext context) => NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) => _navigateCollector(context, index),
        destinations: [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Inicio'),
          NavigationDestination(
              icon: Icon(Icons.assignment_outlined), label: 'Registro'),
          NavigationDestination(
              icon: Icon(Icons.groups_outlined), label: 'Proveedores'),
          NavigationDestination(
              icon: Icon(Icons.description_outlined), label: 'Reportes'),
          NavigationDestination(icon: Icon(Icons.menu_rounded), label: 'Menú'),
        ],
      );
}

Future<void> _navigateCollector(BuildContext context, int index) async {
  if (index == 4) {
    Scaffold.maybeOf(context)?.openDrawer();
    return;
  }
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return;
  var name = 'Recolector';
  try {
    final profile =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    name = _text(profile.data() ?? {}, 'displayName', name);
  } on FirebaseException {
    // Si no hay conexión se conserva el nombre genérico y la navegación continúa.
  }
  if (!context.mounted) return;
  final Widget destination = switch (index) {
    0 => CollectorDashboard(name: name),
    1 => const DailyRegistrationScreen(),
    2 => const ProviderHubScreen(),
    3 => const CollectorReportsScreen(),
    _ => CollectorDashboard(name: name),
  };
  Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => destination), (_) => false);
}

class _AdminActionCard extends StatelessWidget {
  const _AdminActionCard(
      {required this.icon,
      required this.title,
      required this.subtitle,
      this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: Color(0xFFE3E7E3))),
        child: ListTile(
          onTap: onTap,
          leading: CircleAvatar(
              backgroundColor: const Color(0xFFE8F5EC),
              child: Icon(icon, color: AppColors.green)),
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      );
}

class _FieldTitle extends StatelessWidget {
  const _FieldTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
      );
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton();
  @override
  Widget build(BuildContext context) => IconButton(
        icon: const Icon(Icons.logout),
        onPressed: () async {
          await FirebaseAuth.instance.signOut();
          if (context.mounted) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
              (_) => false,
            );
          }
        },
      );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(text,
            style: const TextStyle(color: Colors.red, fontSize: 12),
            textAlign: TextAlign.center),
      );
}

class _LoginFeedback extends StatelessWidget {
  const _LoginFeedback({required this.message, required this.isError});
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? const Color(0xFFB3261E) : AppColors.green;
    final background =
        isError ? const Color(0xFFFFEDEA) : const Color(0xFFE8F5EC);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Icon(isError ? Icons.error_outline : Icons.check_circle_outline,
              color: color, size: 17),
          const SizedBox(width: 7),
          Expanded(
            child: Text(message,
                style: TextStyle(color: color, fontSize: 12, height: 1.2)),
          ),
        ],
      ),
    );
  }
}

class _LoginException implements Exception {
  const _LoginException(this.message);
  final String message;
}

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => Image.asset('assets/images/logo.jpg',
      height: size, width: size, fit: BoxFit.contain);
}

class RuralLandscape extends StatelessWidget {
  const RuralLandscape({super.key});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(17)),
        child: Image.asset('assets/images/vacas.jpg',
            width: double.infinity,
            fit: BoxFit.cover,
            alignment: Alignment.center),
      );
}

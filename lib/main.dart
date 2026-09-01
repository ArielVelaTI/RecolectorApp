import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const RegistroLecheApp());
}

class AppColors {
  static const green = Color(0xFF168343);
  static const ink = Color(0xFF202124);
  static const muted = Color(0xFF5F6368);
}

class RegistroLecheApp extends StatelessWidget {
  const RegistroLecheApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Registro de Leche',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: AppColors.green),
          scaffoldBackgroundColor: Colors.white,
          useMaterial3: true,
        ),
        home: const StartupScreen(),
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
      return CollectorDashboard(name: name);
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
  const CollectorDashboard({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final collectorId = FirebaseAuth.instance.currentUser?.uid;
    if (collectorId == null) return const LoginScreen();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded),
            tooltip: 'Abrir menú',
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: const Text('Dashboard', style: TextStyle(fontSize: 15)),
        centerTitle: true,
        actions: const [
          Padding(
              padding: EdgeInsets.only(right: 14),
              child: Icon(Icons.notifications_rounded))
        ],
      ),
      body: SafeArea(
          child: _CollectorDashboardBody(name: name, collectorId: collectorId)),
      drawer: CollectorDrawer(name: name),
      bottomNavigationBar: const _CollectorNavigation(),
    );
  }
}

class _CollectorDashboardBody extends StatelessWidget {
  const _CollectorDashboardBody(
      {required this.name, required this.collectorId});
  final String name;
  final String collectorId;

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
              final today = DateTime.now();
              final deliveries = deliverySnapshot.data!.docs.where((document) {
                final date = document.data()['deliveryDate'];
                return date is Timestamp && _sameLocalDay(date.toDate(), today);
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
              return _DashboardContent(
                name: name,
                producerCount: activeProducers.length,
                deliveryCount: deliveries.length,
                completedCount: completed,
                missingCount: missing,
                liters: liters,
              );
            },
          );
        },
      );
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent(
      {required this.name,
      required this.producerCount,
      required this.deliveryCount,
      required this.completedCount,
      required this.missingCount,
      required this.liters});
  final String name;
  final int producerCount;
  final int deliveryCount;
  final int completedCount;
  final int missingCount;
  final num liters;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 17, 18, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('¡Bienvenido, $name!',
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          const Text('Resumen de hoy',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
                child: _MetricCard('$producerCount', 'Productores\nactivos',
                    Icons.groups_rounded, AppColors.green)),
            const SizedBox(width: 10),
            Expanded(
                child: _MetricCard('$deliveryCount', 'Entregas hoy',
                    Icons.assignment_rounded, AppColors.green)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
                child: _MetricCard(
                    '${_litersText(liters)} L',
                    'Litros recibidos',
                    Icons.water_drop_rounded,
                    AppColors.green)),
            const SizedBox(width: 10),
            Expanded(
                child: _MetricCard('$missingCount', 'Faltaron hoy',
                    Icons.person_off_rounded, const Color(0xFFD54B4B))),
          ]),
          const SizedBox(height: 14),
          const Text('Resumen de hoy',
              style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Expanded(
              child: _DailySummary(
                  totalProducers: producerCount,
                  completed: completedCount,
                  missing: missingCount,
                  liters: liters)),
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
                color: AppColors.green,
                child: _CollectorDrawerHeader(name: name),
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
                      builder: (_) => const ProducerListScreen()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.history_rounded),
                title: const Text('Historial'),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const DeliveryHistoryScreen()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.assessment_outlined),
                title: const Text('Reportes'),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const CollectorReportsScreen()));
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
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        title: const Text('Productores', style: TextStyle(fontSize: 16)),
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
      bottomNavigationBar: const _CollectorNavigation(),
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
    _from = DateTime(now.year, now.month, 1);
    _to = now;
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
    _from = DateTime(now.year, now.month, 1);
    _to = now;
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
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        leading: Builder(
          builder: (context) => IconButton(
              icon: const Icon(Icons.menu_rounded),
              onPressed: () => Scaffold.of(context).openDrawer()),
        ),
        title: const Text('Reportes', style: TextStyle(fontSize: 16)),
        centerTitle: true,
        actions: const [
          Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.filter_alt_outlined)),
        ],
      ),
      drawer: const CollectorDrawer(),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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
                      const Text('Tipo de reporte',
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
                              child: Text('Producción por fecha')),
                          DropdownMenuItem(
                              value: 'Producción por productor',
                              child: Text('Producción por productor')),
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
                              const Text('Resumen del período',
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
                    ]),
              );
            },
          );
        },
      ),
      bottomNavigationBar: const _CollectorNavigation(selectedIndex: 3),
    );
  }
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
  const DailyRegistrationScreen({super.key});

  @override
  State<DailyRegistrationScreen> createState() =>
      _DailyRegistrationScreenState();
}

class _DailyRegistrationScreenState extends State<DailyRegistrationScreen> {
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
        title: const Text('Registro diario', style: TextStyle(fontSize: 16)),
        backgroundColor: AppColors.green,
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
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _ProducerMessage(
                icon: Icons.cloud_off_rounded,
                title: 'No se pueden cargar productores',
                text: 'Revise su conexión e intente nuevamente.');
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final query = _search.text.trim().toLowerCase();
          final producers = snapshot.data!.docs.where((document) {
            final data = document.data();
            final text = '${_text(data, 'displayName', '')} '
                    '${_text(data, 'code', '')} '
                    '${_text(data, 'identification', '')}'
                .toLowerCase();
            return data['active'] != false &&
                (query.isEmpty || text.contains(query));
          }).toList();
          return Column(children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Buscar productor',
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700))),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: SizedBox(
                height: 40,
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 12),
                  decoration: InputDecoration(
                    hintText: 'Código, nombre o cédula...',
                    hintStyle: const TextStyle(fontSize: 12),
                    suffixIcon: const Icon(Icons.search_rounded, size: 20),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 11),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(7),
                        borderSide: const BorderSide(color: Color(0xFFDCE0DD))),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(7),
                        borderSide: const BorderSide(color: Color(0xFFDCE0DD))),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(7),
                        borderSide: const BorderSide(
                            color: AppColors.green, width: 1.4)),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                height: 39,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Escaneo QR: próximamente.'))),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: const Text('Escanear QR'),
                  style: ElevatedButton.styleFrom(
                    textStyle: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700),
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6)),
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 23, 20, 10),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Últimos productores',
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800))),
            ),
            Expanded(
              child: producers.isEmpty
                  ? const _ProducerMessage(
                      icon: Icons.search_off_rounded,
                      title: 'No se encontraron productores',
                      text: 'Cambie la búsqueda o solicite una asignación.',
                    )
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFE2E5E2)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ListView.separated(
                            padding: EdgeInsets.zero,
                            itemCount: producers.length,
                            separatorBuilder: (_, index) => const Divider(
                                height: 1, color: Color(0xFFE6E8E6)),
                            itemBuilder: (context, index) {
                              final producer = producers[index];
                              final data = producer.data();
                              return ListTile(
                                dense: true,
                                minVerticalPadding: 0,
                                contentPadding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                title: Text(
                                    _text(data, 'displayName', 'Sin nombre'),
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700)),
                                trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(_text(data, 'code', producer.id),
                                          style: const TextStyle(fontSize: 12)),
                                      const SizedBox(width: 10),
                                      const Icon(Icons.chevron_right_rounded,
                                          size: 19),
                                    ]),
                                onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                        builder: (_) => NewDeliveryScreen(
                                            producer: producer))),
                              );
                            }),
                      ),
                    ),
            ),
          ]);
        },
      ),
      drawer: const CollectorDrawer(),
      bottomNavigationBar: const _CollectorNavigation(selectedIndex: 1),
    );
  }
}

class NewDeliveryScreen extends StatefulWidget {
  const NewDeliveryScreen({super.key, required this.producer});
  final DocumentSnapshot<Map<String, dynamic>> producer;

  @override
  State<NewDeliveryScreen> createState() => _NewDeliveryScreenState();
}

class _NewDeliveryScreenState extends State<NewDeliveryScreen> {
  final _form = GlobalKey<FormState>();
  final _liters = TextEditingController();
  final _temperature = TextEditingController();
  final _density = TextEditingController();
  final _observation = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _liters.dispose();
    _temperature.dispose();
    _density.dispose();
    _observation.dispose();
    super.dispose();
  }

  double? _decimal(String value) =>
      double.tryParse(value.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final collectorId = FirebaseAuth.instance.currentUser?.uid;
    if (collectorId == null) return;
    final data = widget.producer.data()!;
    final now = DateTime.now();
    setState(() => _saving = true);
    try {
      final delivery = <String, dynamic>{
        'producerId': widget.producer.id,
        'producerName': _text(data, 'displayName', 'Sin nombre'),
        'producerCode': _text(data, 'code', widget.producer.id),
        'collectorId': collectorId,
        'liters': _decimal(_liters.text),
        'observation': _observation.text.trim(),
        'deliveryDate': Timestamp.fromDate(now),
        'createdAt': FieldValue.serverTimestamp(),
      };
      final temperature = _decimal(_temperature.text);
      final density = _decimal(_density.text);
      if (temperature != null) delivery['temperature'] = temperature;
      if (density != null) delivery['density'] = density;
      await FirebaseFirestore.instance.collection('deliveries').add(delivery);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
          builder: (_) => DeliverySuccessScreen(
              producerName: _text(data, 'displayName', 'Sin nombre'),
              producerCode: _text(data, 'code', widget.producer.id),
              liters: _decimal(_liters.text) ?? 0,
              date: now)));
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
        title: const Text('Nueva entrega', style: TextStyle(fontSize: 16)),
        backgroundColor: AppColors.green,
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
                  return liters == null || liters <= 0
                      ? 'Ingrese una cantidad válida.'
                      : null;
                },
              ),
            ),
            const SizedBox(height: 24),
            const Text('Calidad (opcional)',
                style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 9),
            Row(children: [
              Expanded(
                  child: _DeliveryField(
                      label: 'Temperatura (°C)',
                      controller: _temperature,
                      hint: '4,2')),
              const SizedBox(width: 12),
              Expanded(
                  child: _DeliveryField(
                      label: 'Densidad', controller: _density, hint: '1,029')),
            ]),
            const SizedBox(height: 18),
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
                label: Text(_saving ? 'Guardando...' : 'Guardar entrega'),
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
      required this.date});
  final String producerName;
  final String producerCode;
  final double liters;
  final DateTime date;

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
              const Text('¡Entrega registrada\ncon éxito!',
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
                            builder: (_) => const DeliveryHistoryScreen())),
                    icon: const Icon(Icons.list_alt_rounded),
                    label: const Text('Ver historial',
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
        backgroundColor: AppColors.green,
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
                        builder: (_) => NewDeliveryScreen(producer: producer))),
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
      bottomNavigationBar: const _CollectorNavigation(),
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
              icon: Icon(Icons.calendar_today_outlined), label: 'Historial'),
          NavigationDestination(
              icon: Icon(Icons.description_outlined), label: 'Reportes'),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: 'Más'),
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
    2 => const DeliveryHistoryScreen(),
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

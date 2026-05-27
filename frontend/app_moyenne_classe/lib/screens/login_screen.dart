import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _obscure = true;
  bool _obscureConfirm = true;
  bool _isRegister = false;

  // Biométrie
  bool _phoneHasBiometric = false; // Téléphone a une empreinte
  bool _userBiometricEnabled = false; // Cet user a activé
  String? _lastUsername;

  late AnimationController _bgCtrl;
  late AnimationController _contentCtrl;
  late Animation<double> _bgAnim;
  late Animation<double> _contentAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000));
    _contentCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _bgAnim =
        CurvedAnimation(parent: _bgCtrl, curve: Curves.easeOut);
    _contentAnim =
        CurvedAnimation(parent: _contentCtrl, curve: Curves.easeOut);
    _slideAnim =
        Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero)
            .animate(CurvedAnimation(
                parent: _contentCtrl, curve: Curves.easeOut));
    _bgCtrl.forward();
    Future.delayed(const Duration(milliseconds: 200),
        () => _contentCtrl.forward());
    _init();
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _contentCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    // Vérifier si téléphone a une empreinte enregistrée
    final phoneHas = await AuthService.isBiometricAvailable();
    // Récupérer dernier username connecté
    final lastUser = await AuthService.getLastUsername();

    bool userEnabled = false;
    if (phoneHas && lastUser != null) {
      // Vérifier si ce user a activé la biométrie dans l'app
      userEnabled = await ApiService.isBiometricEnabled(lastUser);
    }

    if (mounted) {
      setState(() {
        _phoneHasBiometric = phoneHas;
        _lastUsername = lastUser;
        _userBiometricEnabled = userEnabled;
        if (lastUser != null) _userCtrl.text = lastUser;
      });
    }
  }

  void _toggleMode() {
    setState(() {
      _isRegister = !_isRegister;
      _userCtrl.clear();
      _passCtrl.clear();
      _confirmCtrl.clear();
    });
    _contentCtrl.forward(from: 0.4);
  }

  Future<void> _submit() async {
    final user = _userCtrl.text.trim();
    final pass = _passCtrl.text.trim();

    if (user.isEmpty || pass.isEmpty) {
      _showMsg('Veuillez remplir tous les champs',
          const Color(0xFFFFAA00));
      return;
    }

    if (_isRegister) {
      // ── INSCRIPTION ──
      final confirm = _confirmCtrl.text.trim();
      if (pass != confirm) {
        _showMsg('Les mots de passe ne correspondent pas',
            const Color(0xFFFFAA00));
        return;
      }
      if (pass.length < 4) {
        _showMsg('Minimum 4 caractères', const Color(0xFFFFAA00));
        return;
      }
      final ok = await ApiService.register(user, pass);
      if (ok) {
        _showMsg('✅ Compte créé !', const Color(0xFF00C896));
        await AuthService.saveSession(user);
        await AuthService.saveLastUsername(user);
        // Proposer d'activer l'empreinte
        if (_phoneHasBiometric && mounted) {
          _showBiometricDialog(user);
        } else {
          _goHome();
        }
      } else {
        _showMsg('Nom d\'utilisateur déjà pris', Colors.red);
      }
    } else {
      // ── CONNEXION ──
      final result = await ApiService.login(user, pass);
      if (result != null) {
        await AuthService.saveSession(result);
        await AuthService.saveLastUsername(result);
        // Proposer d'activer si pas encore activé
        if (_phoneHasBiometric && mounted) {
          final enabled = await ApiService.isBiometricEnabled(result);
          if (!enabled) {
            _showBiometricDialog(result);
          } else {
            _goHome();
          }
        } else {
          _goHome();
        }
      } else {
        _showMsg('Identifiants incorrects', Colors.red);
      }
    }
  }

  // ── DIALOGUE ACTIVATION EMPREINTE ──
  void _showBiometricDialog(String username) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      builder: (_) => Container(
        padding: const EdgeInsets.all(28),
        decoration: const BoxDecoration(
          color: Color(0xFF0D1B2A),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),

            // Icône
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                    colors: [Color(0xFF00D2FF), Color(0xFF0055FF)]),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00D2FF).withOpacity(0.3),
                    blurRadius: 20,
                  )
                ],
              ),
              child: const Icon(Icons.fingerprint_rounded,
                  size: 36, color: Colors.white),
            ),
            const SizedBox(height: 20),

            Text('Activer l\'empreinte ?',
                style: GoogleFonts.nunito(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text(
              'Connectez-vous rapidement\navec votre empreinte digitale',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                  color: Colors.white38,
                  fontSize: 14,
                  height: 1.5),
            ),
            const SizedBox(height: 28),

            // Bouton Activer
            GestureDetector(
              onTap: () async {
                Navigator.pop(context);
                // Tester l'empreinte
                final ok =
                    await AuthService.authenticateWithBiometric();
                if (ok) {
                  // Activer dans la BDD
                  await ApiService.setBiometric(username, true);
                  if (mounted) {
                    _showMsg('✅ Empreinte activée !',
                        const Color(0xFF00C896));
                  }
                }
                _goHome();
              },
              child: Container(
                width: double.infinity,
                height: 54,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF00D2FF), Color(0xFF0055FF)]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00D2FF).withOpacity(0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    )
                  ],
                ),
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.fingerprint_rounded,
                          color: Colors.white, size: 22),
                      const SizedBox(width: 10),
                      Text('Activer maintenant',
                          style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Bouton Passer
            GestureDetector(
              onTap: () {
                Navigator.pop(context);
                _goHome();
              },
              child: Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.1)),
                ),
                child: Center(
                  child: Text('Pas maintenant',
                      style: GoogleFonts.nunito(
                          color: Colors.white38,
                          fontSize: 15,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Future<void> _loginWithBiometric() async {
    if (_lastUsername == null) {
      _showMsg('Connectez-vous d\'abord avec mot de passe',
          const Color(0xFFFFAA00));
      return;
    }
    final ok = await AuthService.authenticateWithBiometric();
    if (ok) {
      await AuthService.saveSession(_lastUsername!);
      _goHome();
    } else {
      _showMsg('Empreinte non reconnue', Colors.red);
    }
  }

  void _goHome() {
    Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  void _showMsg(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: GoogleFonts.nunito(
              color: Colors.white, fontWeight: FontWeight.w600)),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    // Afficher bouton empreinte si :
    // - Téléphone a une empreinte ET
    // - Cet utilisateur a activé dans l'app
    final showBiometric =
        _phoneHasBiometric && _userBiometricEnabled && !_isRegister;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          FadeTransition(
            opacity: _bgAnim,
            child: Container(
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF020B18),
                    Color(0xFF0A1628),
                    Color(0xFF071A3E)
                  ],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
            ),
          ),
          Positioned(
            top: -60, right: -60,
            child: Container(
              width: 220, height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  const Color(0xFF00D2FF).withOpacity(0.15),
                  Colors.transparent,
                ]),
              ),
            ),
          ),

          SafeArea(
            child: SlideTransition(
              position: _slideAnim,
              child: FadeTransition(
                opacity: _contentAnim,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(height: h * 0.06),
                      _buildLogo(),
                      const SizedBox(height: 18),
                      Text('EduManager',
                          style: GoogleFonts.nunito(
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              color: Colors.white)),
                      const SizedBox(height: 4),
                      Text('Plateforme de gestion académique',
                          style: GoogleFonts.nunito(
                              fontSize: 13, color: Colors.white30)),
                      SizedBox(height: h * 0.05),

                      // Titre mode
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Column(
                            key: ValueKey(_isRegister),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isRegister
                                    ? 'Créer un compte'
                                    : 'Bon retour 👋',
                                style: GoogleFonts.nunito(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white),
                              ),
                              Text(
                                _isRegister
                                    ? 'Remplissez les informations'
                                    : 'Connectez-vous pour continuer',
                                style: GoogleFonts.nunito(
                                    fontSize: 14,
                                    color: Colors.white38),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Champs
                      _field(
                          controller: _userCtrl,
                          label: "Nom d'utilisateur",
                          icon: Icons.person_rounded),
                      const SizedBox(height: 14),
                      _passField(
                          controller: _passCtrl,
                          label: 'Mot de passe',
                          obscure: _obscure,
                          onToggle: () =>
                              setState(() => _obscure = !_obscure)),
                      if (_isRegister) ...[
                        const SizedBox(height: 14),
                        _passField(
                            controller: _confirmCtrl,
                            label: 'Confirmer mot de passe',
                            obscure: _obscureConfirm,
                            onToggle: () => setState(
                                () => _obscureConfirm = !_obscureConfirm)),
                      ],
                      const SizedBox(height: 28),

                      // Bouton principal
                      _buildMainBtn(),
                      const SizedBox(height: 16),

                      // Bouton empreinte (comme WhatsApp)
                      if (showBiometric) ...[
                        _buildBiometricBtn(),
                        const SizedBox(height: 16),
                      ],

                      // Lien bas
                      _buildBottomLink(),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Stack(alignment: Alignment.center, children: [
      Container(
        width: 96, height: 96,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
              color: const Color(0xFF00D2FF).withOpacity(0.2), width: 2),
        ),
      ),
      Container(
        width: 60, height: 60,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
              colors: [Color(0xFF00D2FF), Color(0xFF0055FF)]),
        ),
        child:
            const Icon(Icons.school_rounded, size: 30, color: Colors.white),
      ),
    ]);
  }

  Widget _buildMainBtn() {
    return GestureDetector(
      onTap: _submit,
      child: Container(
        width: double.infinity, height: 56,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF00D2FF), Color(0xFF0055FF)]),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00D2FF).withOpacity(0.4),
              blurRadius: 20, offset: const Offset(0, 8),
            )
          ],
        ),
        child: Center(
          child: Text(
            _isRegister ? 'Créer le compte' : 'Se connecter',
            style: GoogleFonts.nunito(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }

  Widget _buildBiometricBtn() {
    return GestureDetector(
      onTap: _loginWithBiometric,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: const Color(0xFF00D2FF).withOpacity(0.3), width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.fingerprint_rounded,
                color: Color(0xFF00D2FF), size: 28),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Connexion rapide',
                    style: GoogleFonts.nunito(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15)),
                Text('Utiliser votre empreinte digitale',
                    style: GoogleFonts.nunito(
                        color: Colors.white38, fontSize: 12)),
              ],
            ),
            const Spacer(),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: Colors.white24, size: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          _isRegister ? 'Déjà un compte ? ' : 'Pas encore de compte ? ',
          style: GoogleFonts.nunito(color: Colors.white38, fontSize: 14),
        ),
        GestureDetector(
          onTap: _toggleMode,
          child: Text(
            _isRegister ? 'Se connecter' : 'Créer un compte',
            style: GoogleFonts.nunito(
              color: const Color(0xFF00D2FF),
              fontSize: 14,
              fontWeight: FontWeight.w800,
              decoration: TextDecoration.underline,
              decorationColor: const Color(0xFF00D2FF),
            ),
          ),
        ),
      ],
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      style: GoogleFonts.nunito(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
            GoogleFonts.nunito(color: Colors.white38, fontSize: 14),
        prefixIcon: Icon(icon, color: Colors.white24, size: 22),
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              BorderSide(color: Colors.white.withOpacity(0.1), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              const BorderSide(color: Color(0xFF00D2FF), width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      ),
    );
  }

  Widget _passField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      onSubmitted: (_) => _submit(),
      style: GoogleFonts.nunito(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        labelStyle:
            GoogleFonts.nunito(color: Colors.white38, fontSize: 14),
        prefixIcon: const Icon(Icons.lock_rounded,
            color: Colors.white24, size: 22),
        suffixIcon: IconButton(
          icon: Icon(
            obscure
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
            color: Colors.white24, size: 20,
          ),
          onPressed: onToggle,
        ),
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              BorderSide(color: Colors.white.withOpacity(0.1), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              const BorderSide(color: Color(0xFF00D2FF), width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      ),
    );
  }
}
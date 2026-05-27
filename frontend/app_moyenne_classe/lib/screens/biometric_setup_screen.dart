import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:local_auth/local_auth.dart';
import '../services/auth_service.dart';
import 'home_screen.dart';

class BiometricSetupScreen extends StatefulWidget {
  const BiometricSetupScreen({super.key});
  @override
  State<BiometricSetupScreen> createState() =>
      _BiometricSetupScreenState();
}

class _BiometricSetupScreenState extends State<BiometricSetupScreen>
    with TickerProviderStateMixin {
  bool _checking = false;
  bool _biometricAvailable = false;
  // ignore: unused_field
  List<BiometricType> _biometrics = [];

  late AnimationController _animCtrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _anim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();
    _checkBiometric();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkBiometric() async {
    setState(() => _checking = true);
    try {
      final auth = LocalAuthentication();
      final supported = await auth.isDeviceSupported();
      final canCheck = await auth.canCheckBiometrics;
      final types = await auth.getAvailableBiometrics();
      setState(() {
        _biometricAvailable = supported && canCheck && types.isNotEmpty;
        _biometrics = types;
      });
    } catch (_) {}
    setState(() => _checking = false);
  }

  Future<void> _testBiometric() async {
    final ok = await AuthService.authenticateWithBiometric();
    if (ok) {
      _showMsg('✅ Empreinte fonctionne !', const Color(0xFF00C896));
    } else {
      _showMsg('❌ Echec — Réessayez', Colors.red);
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
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060F1E),
      body: Stack(
        children: [
          // Fond dégradé
          Positioned(
            top: 0, left: 0, right: 0, height: 300,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF071A3E), Color(0xFF0A2550)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
          Positioned(
            top: -60, right: -60,
            child: Container(
              width: 200, height: 200,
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
            child: FadeTransition(
              opacity: _anim,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    const SizedBox(height: 20),

                    // Bouton passer
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: _goHome,
                        child: Text('Passer →',
                            style: GoogleFonts.nunito(
                                color: Colors.white38,
                                fontSize: 14)),
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Icône centrale animée
                    _buildIcon(),
                    const SizedBox(height: 32),

                    // Titre
                    Text('Connexion par empreinte',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.nunito(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        )),
                    const SizedBox(height: 12),
                    Text(
                      'Activez la connexion rapide\npar empreinte digitale',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                          color: Colors.white38,
                          fontSize: 15,
                          height: 1.5),
                    ),
                    const SizedBox(height: 40),

                    // Statut empreinte
                    _buildStatus(),
                    const SizedBox(height: 32),

                    // Instructions si pas disponible
                    if (!_biometricAvailable && !_checking)
                      _buildInstructions(),

                    const Spacer(),

                    // Boutons
                    if (_biometricAvailable) ...[
                      _buildTestBtn(),
                      const SizedBox(height: 16),
                    ],
                    _buildContinueBtn(),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIcon() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 120, height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                const Color(0xFF00D2FF).withOpacity(0.12),
                Colors.transparent,
              ],
            ),
          ),
        ),
        Container(
          width: 90, height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF00D2FF).withOpacity(0.08),
            border: Border.all(
                color: const Color(0xFF00D2FF).withOpacity(0.3),
                width: 1.5),
          ),
          child: Icon(
            Icons.fingerprint_rounded,
            size: 48,
            color: _biometricAvailable
                ? const Color(0xFF00D2FF)
                : Colors.white24,
          ),
        ),
      ],
    );
  }

  Widget _buildStatus() {
    if (_checking) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 16, height: 16,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: Color(0xFF00D2FF)),
          ),
          const SizedBox(width: 10),
          Text('Vérification...',
              style: GoogleFonts.nunito(
                  color: Colors.white38, fontSize: 14)),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: (_biometricAvailable
                ? const Color(0xFF00C896)
                : const Color(0xFFFFAA00))
            .withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (_biometricAvailable
                  ? const Color(0xFF00C896)
                  : const Color(0xFFFFAA00))
              .withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _biometricAvailable
                ? Icons.check_circle_rounded
                : Icons.warning_amber_rounded,
            color: _biometricAvailable
                ? const Color(0xFF00C896)
                : const Color(0xFFFFAA00),
            size: 20,
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              _biometricAvailable
                  ? 'Empreinte disponible sur cet appareil ✓'
                  : 'Aucune empreinte enregistrée dans Android',
              style: GoogleFonts.nunito(
                color: _biometricAvailable
                    ? const Color(0xFF00C896)
                    : const Color(0xFFFFAA00),
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructions() {
    final steps = [
      {
        'icon': Icons.settings_rounded,
        'title': 'Ouvrir Paramètres',
        'sub': 'Allez dans les paramètres Android',
      },
      {
        'icon': Icons.security_rounded,
        'title': 'Sécurité & Confidentialité',
        'sub': 'Trouvez la section Biométrie',
      },
      {
        'icon': Icons.fingerprint_rounded,
        'title': 'Empreinte digitale',
        'sub': 'Ajoutez votre empreinte',
      },
      {
        'icon': Icons.refresh_rounded,
        'title': 'Revenez ici',
        'sub': 'L\'empreinte sera détectée automatiquement',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Comment activer l\'empreinte :',
            style: GoogleFonts.nunito(
                color: Colors.white60,
                fontSize: 13,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        ...steps.asMap().entries.map((entry) {
          final i = entry.key;
          final step = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D2FF).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: const Color(0xFF00D2FF).withOpacity(0.2)),
                  ),
                  child: Center(
                    child: Text('${i + 1}',
                        style: GoogleFonts.nunito(
                            color: const Color(0xFF00D2FF),
                            fontWeight: FontWeight.w900,
                            fontSize: 14)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(step['title'] as String,
                          style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13)),
                      Text(step['sub'] as String,
                          style: GoogleFonts.nunito(
                              color: Colors.white38, fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 8),
        // Bouton rafraîchir
        GestureDetector(
          onTap: _checkBiometric,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: Colors.white.withOpacity(0.1)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.refresh_rounded,
                    color: Colors.white38, size: 18),
                const SizedBox(width: 8),
                Text('Vérifier à nouveau',
                    style: GoogleFonts.nunito(
                        color: Colors.white38, fontSize: 13)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTestBtn() {
    return GestureDetector(
      onTap: _testBiometric,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFF00D2FF).withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: const Color(0xFF00D2FF).withOpacity(0.4),
              width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.fingerprint_rounded,
                color: Color(0xFF00D2FF), size: 22),
            const SizedBox(width: 10),
            Text('Tester l\'empreinte',
                style: GoogleFonts.nunito(
                    color: const Color(0xFF00D2FF),
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _buildContinueBtn() {
    return GestureDetector(
      onTap: _goHome,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF00D2FF), Color(0xFF0055FF)]),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00D2FF).withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            )
          ],
        ),
        child: Center(
          child: Text(
            _biometricAvailable
                ? 'Continuer avec empreinte ✓'
                : 'Continuer sans empreinte',
            style: GoogleFonts.nunito(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
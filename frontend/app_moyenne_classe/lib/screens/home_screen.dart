import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/etudiant.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'add_edit_screen.dart';
import 'chart_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin {
  List<Etudiant> _etudiants = [];
  Map<String, dynamic>? _stats;
  String? _username;
  bool _fetching = false;

  late AnimationController _headerCtrl;
  late Animation<double> _headerAnim;

  @override
  void initState() {
    super.initState();
    _headerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _headerAnim =
        CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOut);
    _headerCtrl.forward();
    _init();
  }

  @override
  void dispose() {
    _headerCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    _username = await AuthService.getLoggedUser();
    await _loadData();
  }

  Future<void> _loadData() async {
    if (_fetching) return;
    setState(() => _fetching = true);
    try {
      final list = await ApiService.getEtudiants();
      final stats = await ApiService.getStats();
      if (mounted) setState(() { 
        _etudiants = list;
        _stats = stats; 
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erreur réseau : $e',
              style: GoogleFonts.nunito(color: Colors.white)),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    } finally {
      if (mounted) setState(() => _fetching = false);
    }
  }

  // Ajouter un nouvel étudiant en tête de liste
  void _addEtudiantToTop(Etudiant etudiant) {
    setState(() {
      _etudiants.insert(0, etudiant);
    });
  }

  // Mettre à jour un étudiant et le placer en tête de liste
  void _updateEtudiantAndMoveToTop(Etudiant updatedEtudiant) {
    setState(() {
      // Supprimer l'ancienne version
      _etudiants.removeWhere((e) => e.numEt == updatedEtudiant.numEt);
      // Ajouter la nouvelle version en tête
      _etudiants.insert(0, updatedEtudiant);
    });
  }

  Color _obsColor(String? obs) {
    switch (obs) {
      case 'admis': return const Color(0xFF00C896);
      case 'redoublant': return const Color(0xFFFFAA00);
      case 'exclus': return const Color(0xFFFF4C4C);
      default: return Colors.grey;
    }
  }

  IconData _obsIcon(String? obs) {
    switch (obs) {
      case 'admis': return Icons.check_circle_rounded;
      case 'redoublant': return Icons.warning_rounded;
      case 'exclus': return Icons.cancel_rounded;
      default: return Icons.help_rounded;
    }
  }

  Future<void> _delete(Etudiant e) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF0D1B2A),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Supprimer ?',
            style: GoogleFonts.nunito(
                color: Colors.white, fontWeight: FontWeight.w800)),
        content: RichText(
          text: TextSpan(
            style: GoogleFonts.nunito(color: Colors.white60, fontSize: 15),
            children: [
              const TextSpan(text: 'Voulez-vous supprimer '),
              TextSpan(
                  text: e.nom,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700)),
              const TextSpan(text: ' ?'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Annuler',
                style: GoogleFonts.nunito(color: Colors.white54)),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFFFF4C4C), Color(0xFFCC0000)]),
              borderRadius: BorderRadius.circular(10),
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text('Supprimer',
                  style: GoogleFonts.nunito(
                      color: Colors.white, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ApiService.deleteEtudiant(e.numEt!);
      _loadData();
    }
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (mounted) {
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060F1E),
      body: Stack(
        children: [
          // ── FOND DÉCORATIF ──
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 280,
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
          // Cercle déco haut droite
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  const Color(0xFF00D2FF).withOpacity(0.12),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
          // Cercle déco haut gauche
          Positioned(
            top: 60,
            left: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  const Color(0xFF0055FF).withOpacity(0.1),
                  Colors.transparent,
                ]),
              ),
            ),
          ),

          // ── CONTENU ──
          SafeArea(
            child: Column(
              children: [
                // ── HEADER ──
                FadeTransition(
                  opacity: _headerAnim,
                  child: _buildHeader(),
                ),

                // ── STATS CARDS ──
                if (_stats != null) _buildStatsCards(),

                // ── TITRE LISTE ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                  child: Row(
                    children: [
                      Text('Étudiants',
                          style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00D2FF).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('${_etudiants.length}',
                            style: GoogleFonts.nunito(
                                color: const Color(0xFF00D2FF),
                                fontWeight: FontWeight.w800,
                                fontSize: 13)),
                      ),
                      const Spacer(),
                      if (_fetching)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF00D2FF)),
                        )
                      else
                        GestureDetector(
                          onTap: _loadData,
                          child: const Icon(Icons.refresh_rounded,
                              color: Colors.white38, size: 22),
                        ),
                    ],
                  ),
                ),

                // ── LISTE ──
                Expanded(
                  child: _etudiants.isEmpty && !_fetching
                      ? _buildEmpty()
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                          itemCount: _etudiants.length,
                          itemBuilder: (ctx, i) {
                            return TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: Duration(
                                  milliseconds: 300 + (i * 60)),
                              builder: (ctx, val, child) => Opacity(
                                opacity: val,
                                child: Transform.translate(
                                  offset: Offset(0, 20 * (1 - val)),
                                  child: child,
                                ),
                              ),
                              child: _buildCard(_etudiants[i]),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),

          // ── FAB ──
          Positioned(
            bottom: 24,
            right: 20,
            child: GestureDetector(
              onTap: () async {
                final result = await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const AddEditScreen()));
                // Vérifier si le résultat est un étudiant (ajout)
                if (result != null && result is Etudiant) {
                  _addEtudiantToTop(result);
                  // Recharger les stats
                  try {
                    final stats = await ApiService.getStats();
                    if (mounted) setState(() { _stats = stats; });
                  } catch (e) {
                    print('Erreur lors du rechargement des stats: $e');
                  }
                }
              },
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00D2FF), Color(0xFF0055FF)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00D2FF).withOpacity(0.45),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    )
                  ],
                ),
                child: const Icon(Icons.person_add_rounded,
                    color: Colors.white, size: 26),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF00D2FF), Color(0xFF0055FF)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                _username != null && _username!.isNotEmpty
                    ? _username![0].toUpperCase()
                    : 'A',
                style: GoogleFonts.nunito(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bonjour, ${_username ?? 'Admin'} 👋',
                  style: GoogleFonts.nunito(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800)),
              Text('Tableau de bord',
                  style: GoogleFonts.nunito(
                      color: Colors.white38, fontSize: 12)),
            ],
          ),
          const Spacer(),
          // Bouton graphique
          _headerBtn(Icons.bar_chart_rounded, () {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ChartScreen()));
          }),
          const SizedBox(width: 8),
          // Bouton logout
          _headerBtn(Icons.logout_rounded, _logout),
        ],
      ),
    );
  }

  Widget _headerBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: Icon(icon, color: Colors.white60, size: 20),
      ),
    );
  }

  Widget _buildStatsCards() {
    final items = [
      {
        'label': 'Moy. classe',
        'value': '${_stats!['moyenne_classe']}',
        'icon': Icons.trending_up_rounded,
        'color': const Color(0xFF00D2FF),
      },
      {
        'label': 'Minimum',
        'value': '${_stats!['min_moyenne']}',
        'icon': Icons.arrow_downward_rounded,
        'color': const Color(0xFFFFAA00),
      },
      {
        'label': 'Maximum',
        'value': '${_stats!['max_moyenne']}',
        'icon': Icons.arrow_upward_rounded,
        'color': const Color(0xFF00C896),
      },
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: items.map((item) {
          final color = item['color'] as Color;
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(
                  vertical: 14, horizontal: 10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(18),
                border:
                    Border.all(color: color.withOpacity(0.2), width: 1),
              ),
              child: Column(
                children: [
                  Icon(item['icon'] as IconData, color: color, size: 20),
                  const SizedBox(height: 6),
                  Text(item['value'] as String,
                      style: GoogleFonts.nunito(
                          color: color,
                          fontSize: 20,
                          fontWeight: FontWeight.w900)),
                  Text(item['label'] as String,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                          color: Colors.white38, fontSize: 10)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCard(Etudiant e) {
    final color = _obsColor(e.obs);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1B2A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Avatar — taille fixe
            SizedBox(
              width: 46,
              height: 46,
              child: Container(
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: color.withOpacity(0.3), width: 1.5),
                ),
                child: Center(
                  child: Text(
                    e.nom.isNotEmpty ? e.nom[0].toUpperCase() : '?',
                    style: TextStyle(
                        color: color,
                        fontSize: 18,
                        fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Infos — flexible
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    e.nom,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: GoogleFonts.nunito(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15),
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      // Moyenne
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.grade_rounded,
                              color: Colors.white30, size: 12),
                          const SizedBox(width: 3),
                          Text('${e.moyenne}',
                              style: GoogleFonts.nunito(
                                  color: Colors.white38, fontSize: 12)),
                        ],
                      ),
                      // Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: color.withOpacity(0.3), width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_obsIcon(e.obs), color: color, size: 11),
                            const SizedBox(width: 3),
                            Text(e.obs ?? '',
                                style: TextStyle(
                                    color: color,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Actions — taille fixe
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _actionBtn(
                  Icons.edit_rounded,
                  const Color(0xFF00D2FF),
                  () async {
                    final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => AddEditScreen(etudiant: e)));
                    // Vérifier si le résultat est un étudiant (modification)
                    if (result != null && result is Etudiant) {
                      _updateEtudiantAndMoveToTop(result);
                      // Recharger les stats
                      try {
                        final stats = await ApiService.getStats();
                        if (mounted) setState(() { _stats = stats; });
                      } catch (err) {
                        print('Erreur lors du rechargement des stats: $err');
                      }
                    }
                  },
                ),
                const SizedBox(width: 6),
                _actionBtn(
                  Icons.delete_rounded,
                  const Color(0xFFFF4C4C),
                  () => _delete(e),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _actionBtn(
      IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.school_outlined,
                size: 40, color: Colors.white12),
          ),
          const SizedBox(height: 16),
          Text('Aucun étudiant',
              style: GoogleFonts.nunito(
                  color: Colors.white24,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text('Appuyez sur + pour en ajouter',
              style: GoogleFonts.nunito(
                  color: Colors.white12, fontSize: 13)),
        ],
      ),
    );
  }
}
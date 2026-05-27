import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/etudiant.dart';
import '../services/api_service.dart';

class AddEditScreen extends StatefulWidget {
  final Etudiant? etudiant;
  const AddEditScreen({super.key, this.etudiant});

  @override
  State<AddEditScreen> createState() => _AddEditScreenState();
}

class _AddEditScreenState extends State<AddEditScreen>
    with TickerProviderStateMixin {
  final _nomCtrl = TextEditingController();
  final _moyCtrl = TextEditingController();
  bool _saving = false;
  double _previewMoy = 0;

  late AnimationController _entryCtrl;
  late Animation<double> _entryAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _entryAnim =
        CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _slideAnim =
        Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero)
            .animate(CurvedAnimation(
                parent: _entryCtrl, curve: Curves.easeOut));
    _entryCtrl.forward();

    if (widget.etudiant != null) {
      _nomCtrl.text = widget.etudiant!.nom;
      _moyCtrl.text = widget.etudiant!.moyenne.toString();
      _previewMoy = widget.etudiant!.moyenne;
    }

    _moyCtrl.addListener(() {
      final v = double.tryParse(_moyCtrl.text) ?? 0;
      if (v >= 0 && v <= 20) setState(() => _previewMoy = v);
    });
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _nomCtrl.dispose();
    _moyCtrl.dispose();
    super.dispose();
  }

  // Couleur selon la moyenne
  Color _moyColor(double m) {
    if (m >= 10) return const Color(0xFF00C896);
    if (m >= 5) return const Color(0xFFFFAA00);
    return const Color(0xFFFF4C4C);
  }

  String _moyLabel(double m) {
    if (m >= 10) return 'Admis';
    if (m >= 5) return 'Redoublant';
    if (m > 0) return 'Exclus';
    return '—';
  }

  IconData _moyIcon(double m) {
    if (m >= 10) return Icons.check_circle_rounded;
    if (m >= 5) return Icons.warning_rounded;
    if (m > 0) return Icons.cancel_rounded;
    return Icons.help_rounded;
  }

  Future<void> _save() async {
    final nom = _nomCtrl.text.trim();
    final moyText = _moyCtrl.text.trim();
    if (nom.isEmpty || moyText.isEmpty) {
      _showMsg('Veuillez remplir tous les champs',
          const Color(0xFFFFAA00));
      return;
    }
    final moy = double.tryParse(moyText);
    if (moy == null || moy < 0 || moy > 20) {
      _showMsg('Moyenne invalide (entre 0 et 20)',
          const Color(0xFFFFAA00));
      return;
    }
    setState(() => _saving = true);
    try {
      final e = Etudiant(nom: nom, moyenne: moy);
      
      if (widget.etudiant == null) {
        // Ajout d'un nouvel étudiant
        await ApiService.addEtudiant(e);
        // Créer un objet étudiant avec les données (sans ID car l'API le génère)
        final newEtudiant = Etudiant(
          nom: nom,
          moyenne: moy,
        );
        _showSuccessMsg('Étudiant ajouté avec succès !', newEtudiant);
        if (mounted) Navigator.pop(context, newEtudiant);
      } else {
        // Modification d'un étudiant existant
        await ApiService.updateEtudiant(widget.etudiant!.numEt!, e);
        // Conserver l'ID existant
        final updatedEtudiant = Etudiant(
          numEt: widget.etudiant!.numEt,
          nom: nom,
          moyenne: moy,
        );
        _showSuccessMsg('Étudiant modifié avec succès !', updatedEtudiant);
        if (mounted) Navigator.pop(context, updatedEtudiant);
      }
    } catch (e) {
      _showMsg('Erreur : $e', Colors.red);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMsg(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: GoogleFonts.nunito(
              color: Colors.white, fontWeight: FontWeight.w600)),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ));
  }

  void _showSuccessMsg(String msg, Etudiant etudiant) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(
        children: [
          Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(msg,
                style: GoogleFonts.nunito(
                    color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      backgroundColor: const Color(0xFF00C896),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.etudiant != null;
    final color = _moyColor(_previewMoy);

    return Scaffold(
      backgroundColor: const Color(0xFF060F1E),
      body: Stack(
        children: [
          // Fond dégradé haut
          Positioned(
            top: 0, left: 0, right: 0, height: 220,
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
          // Cercle déco
          Positioned(
            top: -50, right: -50,
            child: Container(
              width: 160, height: 160,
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
                opacity: _entryAnim,
                child: Column(
                  children: [
                    // ── APP BAR ──
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                      child: Row(
                        children: [
                          IconButton(
                            icon: Container(
                              width: 38, height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.arrow_back_rounded,
                                  color: Colors.white70, size: 20),
                            ),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isEdit ? 'Modifier étudiant' : 'Nouvel étudiant',
                            style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            // ── PREVIEW CARTE ÉTUDIANT ──
                            _buildPreview(color),
                            const SizedBox(height: 28),

                            // ── SECTION NOM ──
                            _sectionLabel('Informations personnelles',
                                Icons.person_rounded),
                            const SizedBox(height: 12),
                            _buildNomField(),
                            const SizedBox(height: 20),

                            // ── SECTION MOYENNE ──
                            _sectionLabel('Résultat académique',
                                Icons.grade_rounded),
                            const SizedBox(height: 12),
                            _buildMoyenneField(color),
                            const SizedBox(height: 12),

                            // Slider moyenne
                            _buildSlider(color),
                            const SizedBox(height: 32),

                            // ── BOUTON ENREGISTRER ──
                            _buildSaveBtn(isEdit, color),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── PREVIEW ──
  Widget _buildPreview(Color color) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.25), width: 1.5),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 52, height: 52,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.4)),
            ),
            child: Center(
              child: Text(
                _nomCtrl.text.isNotEmpty
                    ? _nomCtrl.text[0].toUpperCase()
                    : '?',
                style: TextStyle(
                    color: color,
                    fontSize: 22,
                    fontWeight: FontWeight.w900),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _nomCtrl.text.isEmpty
                      ? 'Prévisualisation'
                      : _nomCtrl.text,
                  style: GoogleFonts.nunito(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.grade_rounded,
                        color: Colors.white30, size: 13),
                    const SizedBox(width: 4),
                    Text(
                      _previewMoy > 0
                          ? 'Moyenne : $_previewMoy'
                          : 'Moyenne non définie',
                      style: GoogleFonts.nunito(
                          color: Colors.white38, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Badge statut
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withOpacity(0.35)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_moyIcon(_previewMoy), color: color, size: 13),
                const SizedBox(width: 4),
                Text(_moyLabel(_previewMoy),
                    style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── LABEL SECTION ──
  Widget _sectionLabel(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF00D2FF), size: 16),
        const SizedBox(width: 8),
        Text(label,
            style: GoogleFonts.nunito(
                color: Colors.white60,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5)),
      ],
    );
  }

  // ── CHAMP NOM ──
  Widget _buildNomField() {
    return TextField(
      controller: _nomCtrl,
      style: GoogleFonts.nunito(color: Colors.white, fontSize: 16),
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Ex: Joël',
        hintStyle:
            GoogleFonts.nunito(color: Colors.white70, fontSize: 15),
        prefixIcon: const Icon(Icons.person_outline_rounded,
            color: Colors.white24, size: 22),
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
              color: Color(0xFF00D2FF), width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 18, vertical: 18),
      ),
    );
  }

  // ── CHAMP MOYENNE ──
  Widget _buildMoyenneField(Color color) {
    return TextField(
      controller: _moyCtrl,
      keyboardType:
          const TextInputType.numberWithOptions(decimal: true),
      style: GoogleFonts.nunito(color: Colors.white, fontSize: 16),
      decoration: InputDecoration(
        hintText: 'Entre 0 et 20',
        hintStyle:
            GoogleFonts.nunito(color: Colors.white70, fontSize: 15),
        prefixIcon: const Icon(Icons.grade_outlined,
            color: Colors.white24, size: 22),
        suffixIcon: Container(
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '/ 20',
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 13),
          ),
        ),
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:
              BorderSide(color: color, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 18, vertical: 18),
      ),
    );
  }

  // ── SLIDER ──
  Widget _buildSlider(Color color) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('0',
                style: GoogleFonts.nunito(
                    color: Colors.white24, fontSize: 11)),
            Row(
              children: [
                Text('Note : ',
                    style: GoogleFonts.nunito(
                        color: Colors.white38, fontSize: 12)),
                Text(
                  _previewMoy.toStringAsFixed(1),
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w900,
                      fontSize: 16),
                ),
              ],
            ),
            Text('20',
                style: GoogleFonts.nunito(
                    color: Colors.white24, fontSize: 11)),
          ],
        ),
        const SizedBox(height: 6),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: color,
            inactiveTrackColor: Colors.white.withOpacity(0.1),
            thumbColor: color,
            overlayColor: color.withOpacity(0.15),
            thumbShape:
                const RoundSliderThumbShape(enabledThumbRadius: 8),
            trackHeight: 4,
          ),
          child: Slider(
            value: _previewMoy.clamp(0, 20),
            min: 0,
            max: 20,
            divisions: 40,
            onChanged: (v) {
              setState(() => _previewMoy = v);
              _moyCtrl.text = v.toStringAsFixed(1);
            },
          ),
        ),
        // Légende
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _legendItem('Exclus', const Color(0xFFFF4C4C), '< 5'),
            _legendItem('Redoublant', const Color(0xFFFFAA00), '5–9'),
            _legendItem('Admis', const Color(0xFF00C896), '≥ 10'),
          ],
        ),
      ],
    );
  }

  Widget _legendItem(String label, Color color, String range) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 8, height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text('$label ($range)',
            style: GoogleFonts.nunito(
                color: Colors.white24, fontSize: 10)),
      ],
    );
  }

  // ── BOUTON SAVE ──
  Widget _buildSaveBtn(bool isEdit, Color color) {
    return GestureDetector(
      onTap: _saving ? null : _save,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _saving
                ? [Colors.grey.shade700, Colors.grey.shade800]
                : [const Color(0xFF00D2FF), const Color(0xFF0055FF)],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: _saving
              ? []
              : [
                  BoxShadow(
                    color: const Color(0xFF00D2FF).withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  )
                ],
        ),
        child: Center(
          child: _saving
              ? const SizedBox(
                  width: 22, height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5))
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isEdit
                          ? Icons.save_rounded
                          : Icons.person_add_rounded,
                      color: Colors.white, size: 20,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      isEdit ? 'Enregistrer' : 'Ajouter l\'étudiant',
                      style: GoogleFonts.nunito(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
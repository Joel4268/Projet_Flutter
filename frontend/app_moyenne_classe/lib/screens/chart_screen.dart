import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class ChartScreen extends StatefulWidget {
  const ChartScreen({super.key});
  @override
  State<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends State<ChartScreen>
    with TickerProviderStateMixin {
  Map<String, dynamic>? _stats;
  bool _showBar = true;
  String? _error;
  int _touchedIndex = -1;

  late AnimationController _entryCtrl;
  late AnimationController _chartCtrl;
  late Animation<double> _entryAnim;
  late Animation<double> _chartAnim;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _chartCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000));
    _entryAnim =
        CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _chartAnim =
        CurvedAnimation(parent: _chartCtrl, curve: Curves.easeOut);
    _entryCtrl.forward();
    _load();
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _chartCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final s = await ApiService.getStats();
      if (mounted) {
        setState(() => _stats = s);
        _chartCtrl.forward();
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  double _parse(String key) =>
      double.tryParse(_stats?[key]?.toString() ?? '0') ?? 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060F1E),
      body: Stack(
        children: [
          // Fond haut
          Positioned(
            top: 0, left: 0, right: 0, height: 200,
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
            top: -40, right: -40,
            child: Container(
              width: 150, height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  const Color(0xFF00D2FF).withOpacity(0.12),
                  Colors.transparent,
                ]),
              ),
            ),
          ),

          SafeArea(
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
                        Text('Statistiques',
                            style: GoogleFonts.nunito(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800)),
                        const Spacer(),
                        // Toggle chart type
                        if (_stats != null)
                          Container(
                            height: 38,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.06),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                _toggleChartBtn(
                                    Icons.bar_chart_rounded, true),
                                _toggleChartBtn(
                                    Icons.pie_chart_rounded, false),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  if (_error != null)
                    Expanded(
                      child: Center(
                        child: Text('Erreur : $_error',
                            style: const TextStyle(color: Colors.red)),
                      ),
                    )
                  else if (_stats == null)
                    const Expanded(
                      child: Center(
                        child: CircularProgressIndicator(
                            color: Color(0xFF00D2FF)),
                      ),
                    )
                  else
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            // ── 3 CARTES STATS ──
                            _buildStatsRow(),
                            const SizedBox(height: 24),

                            // ── TITRE GRAPHIQUE ──
                            Row(
                              children: [
                                Container(
                                  width: 4, height: 20,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF00D2FF),
                                        Color(0xFF0055FF)
                                      ],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                    borderRadius:
                                        BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  _showBar
                                      ? 'Histogramme des notes'
                                      : 'Répartition en camembert',
                                  style: GoogleFonts.nunito(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // ── GRAPHIQUE ──
                            AnimatedSwitcher(
                              duration:
                                  const Duration(milliseconds: 400),
                              transitionBuilder: (child, anim) =>
                                  FadeTransition(
                                      opacity: anim, child: child),
                              child: _showBar
                                  ? _buildBarChart()
                                  : _buildPieChart(),
                            ),
                            const SizedBox(height: 24),

                            // ── LÉGENDE ──
                            _buildLegend(),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toggleChartBtn(IconData icon, bool isBar) {
    final active = _showBar == isBar;
    return GestureDetector(
      onTap: () {
        setState(() {
          _showBar = isBar;
          _touchedIndex = -1;
        });
        _chartCtrl.forward(from: 0);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 40, height: 34,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  colors: [Color(0xFF00D2FF), Color(0xFF0055FF)])
              : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon,
            color: active ? Colors.white : Colors.white30,
            size: 18),
      ),
    );
  }

  Widget _buildStatsRow() {
    final items = [
      {
        'key': 'moyenne_classe',
        'label': 'Moyenne',
        'icon': Icons.trending_up_rounded,
        'color': const Color(0xFF00D2FF),
        'sub': 'de la classe',
      },
      {
        'key': 'min_moyenne',
        'label': 'Minimum',
        'icon': Icons.south_rounded,
        'color': const Color(0xFFFF4C4C),
        'sub': 'note la plus basse',
      },
      {
        'key': 'max_moyenne',
        'label': 'Maximum',
        'icon': Icons.north_rounded,
        'color': const Color(0xFF00C896),
        'sub': 'note la plus haute',
      },
    ];

    return Row(
      children: items.map((item) {
        final color = item['color'] as Color;
        final val = _parse(item['key'] as String);
        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(
                vertical: 16, horizontal: 10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.07),
              borderRadius: BorderRadius.circular(18),
              border:
                  Border.all(color: color.withOpacity(0.2), width: 1),
            ),
            child: Column(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(item['icon'] as IconData,
                      color: color, size: 18),
                ),
                const SizedBox(height: 8),
                Text(val.toStringAsFixed(1),
                    style: GoogleFonts.nunito(
                        color: color,
                        fontSize: 22,
                        fontWeight: FontWeight.w900)),
                Text(item['label'] as String,
                    style: GoogleFonts.nunito(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
                Text(item['sub'] as String,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                        color: Colors.white24, fontSize: 9)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBarChart() {
    final data = [
      _parse('min_moyenne'),
      _parse('moyenne_classe'),
      _parse('max_moyenne'),
    ];
    final colors = [
      const Color(0xFFFF4C4C),
      const Color(0xFF00D2FF),
      const Color(0xFF00C896),
    ];
    final labels = ['Min', 'Moyenne', 'Max'];

    return Container(
      key: const ValueKey('bar'),
      height: 280,
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(20),
        border:
            Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: AnimatedBuilder(
        animation: _chartAnim,
        builder: (ctx, _) => BarChart(
          BarChartData(
            maxY: 20,
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                    BarTooltipItem(
                  '${labels[groupIndex]}\n${rod.toY.toStringAsFixed(1)}',
                  GoogleFonts.nunito(
                      color: Colors.white,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ),
            barGroups: List.generate(3, (i) {
              final val = data[i] * _chartAnim.value;
              return BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: val,
                    width: 44,
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(10)),
                    gradient: LinearGradient(
                      colors: [
                        colors[i],
                        colors[i].withOpacity(0.5),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    backDrawRodData: BackgroundBarChartRodData(
                      show: true,
                      toY: 20,
                      color: colors[i].withOpacity(0.05),
                    ),
                  ),
                ],
              );
            }),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (val, _) => Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      labels[val.toInt()],
                      style: GoogleFonts.nunito(
                          color: Colors.white60,
                          fontSize: 12,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  interval: 5,
                  getTitlesWidget: (val, _) => Text(
                    '${val.toInt()}',
                    style: GoogleFonts.nunito(
                        color: Colors.white24, fontSize: 10),
                  ),
                ),
              ),
              topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false)),
            ),
            gridData: FlGridData(
              show: true,
              horizontalInterval: 5,
              getDrawingHorizontalLine: (_) => FlLine(
                color: Colors.white.withOpacity(0.05),
                strokeWidth: 1,
              ),
              drawVerticalLine: false,
            ),
            borderData: FlBorderData(show: false),
          ),
        ),
      ),
    );
  }

  Widget _buildPieChart() {
    final min = _parse('min_moyenne');
    final moy = _parse('moyenne_classe');
    final max = _parse('max_moyenne');
    final total = min + moy + max;

    final sections = [
      {'value': min, 'label': 'Min', 'color': const Color(0xFFFF4C4C)},
      {'value': moy, 'label': 'Moy', 'color': const Color(0xFF00D2FF)},
      {'value': max, 'label': 'Max', 'color': const Color(0xFF00C896)},
    ];

    return Container(
      key: const ValueKey('pie'),
      height: 280,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(20),
        border:
            Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: PieChart(
        PieChartData(
          pieTouchData: PieTouchData(
            touchCallback: (event, response) {
              setState(() {
                _touchedIndex = response
                        ?.touchedSection?.touchedSectionIndex ??
                    -1;
              });
            },
          ),
          sections: List.generate(sections.length, (i) {
            final item = sections[i];
            final val = item['value'] as double;
            final color = item['color'] as Color;
            final touched = _touchedIndex == i;
            return PieChartSectionData(
              value: val,
              title: total > 0
                  ? '${(val / total * 100).toStringAsFixed(0)}%'
                  : '0%',
              radius: touched ? 110 : 95,
              color: color,
              titleStyle: GoogleFonts.nunito(
                color: Colors.white,
                fontSize: touched ? 14 : 12,
                fontWeight: FontWeight.w800,
              ),
              badgeWidget: touched
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${item['label']}: ${val.toStringAsFixed(1)}',
                        style: GoogleFonts.nunito(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700),
                      ),
                    )
                  : null,
              badgePositionPercentageOffset: 1.3,
            );
          }),
          centerSpaceRadius: 50,
          sectionsSpace: 3,
        ),
      ),
    );
  }

  Widget _buildLegend() {
    final items = [
      {'label': 'Minimum', 'color': const Color(0xFFFF4C4C),
       'value': _parse('min_moyenne').toStringAsFixed(1)},
      {'label': 'Moyenne classe', 'color': const Color(0xFF00D2FF),
       'value': _parse('moyenne_classe').toStringAsFixed(1)},
      {'label': 'Maximum', 'color': const Color(0xFF00C896),
       'value': _parse('max_moyenne').toStringAsFixed(1)},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: items.map((item) {
          final color = item['color'] as Color;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Container(
                  width: 12, height: 12,
                  decoration: BoxDecoration(
                      color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 12),
                Text(item['label'] as String,
                    style: GoogleFonts.nunito(
                        color: Colors.white60, fontSize: 13)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(item['value'] as String,
                      style: GoogleFonts.nunito(
                          color: color,
                          fontSize: 14,
                          fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
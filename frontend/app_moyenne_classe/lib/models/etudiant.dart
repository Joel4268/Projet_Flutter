class Etudiant {
  final int? numEt;
  final String nom;
  final double moyenne;
  final String? obs;

  Etudiant({this.numEt, required this.nom, required this.moyenne, this.obs});

  factory Etudiant.fromJson(Map<String, dynamic> json) => Etudiant(
        numEt: json['numet'] as int?,
        nom: json['nom'] as String,
        moyenne: double.parse(json['moyenne'].toString()),
        obs: json['obs'] as String?,
      );

  Map<String, dynamic> toJson() => {'nom': nom, 'moyenne': moyenne};
}
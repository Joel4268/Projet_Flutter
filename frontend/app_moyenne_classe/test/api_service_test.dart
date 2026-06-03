import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart'; 

import 'package:app_moyenne_classe/services/api_service.dart';
import 'package:app_moyenne_classe/models/etudiant.dart';

void main() {
  group('Tests ApiService - getEtudiants', () {

    test('Doit retourner une liste d\'étudiants si le serveur répond 200 (Succès)', () async {
      // 💡 CORRECTION : On utilise "numet" et "moyenne" pour correspondre à ton modèle
      final fakeJsonResponse = jsonEncode([
        {'numet': 1, 'nom': 'Joel', 'moyenne': 15.5, 'obs': 'Très bien'},
        {'numet': 2, 'nom': 'Ferdinand', 'moyenne': 14.0, 'obs': 'Bien'}
      ]);

      ApiService.client = MockClient((request) async {
        if (request.url.path == '/etudiants') {
          return http.Response(fakeJsonResponse, 200);
        }
        return http.Response('Not Found', 404);
      });

      final result = await ApiService.getEtudiants();

      expect(result, isA<List<Etudiant>>());
      expect(result.length, 2);
      expect(result[0].nom, 'Joel');
      expect(result[0].moyenne, 15.5); // On vérifie aussi la moyenne !
    });

    test('Doit lever une exception si le serveur répond 500 (Échec)', () async {
      ApiService.client = MockClient((request) async {
        return http.Response('Internal Server Error', 500);
      });

      expect(() => ApiService.getEtudiants(), throwsException);
    });
  });
}
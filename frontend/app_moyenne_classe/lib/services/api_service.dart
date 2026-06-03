import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/etudiant.dart';

class ApiService {
  // ✅ Changez cette IP par celle de votre PC (ipconfig/ip addr)
  static const String baseUrl = 'http://192.168.223.128:3000';

  // Timeout pour éviter de bloquer indéfiniment
  static const Duration _timeout = Duration(seconds: 10);
  static http.Client client = http.Client();

  static Future<List<Etudiant>> getEtudiants() async {
    try {
      final res = await client
          .get(Uri.parse('$baseUrl/etudiants'))
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final List data = jsonDecode(res.body);
        return data.map((e) => Etudiant.fromJson(e)).toList();
      }
      throw Exception('Erreur chargement étudiants: ${res.statusCode}');
    } on SocketException {
      throw Exception('Impossible de joindre le serveur. Vérifiez l\'IP et le réseau.');
    }
  }

  static Future<Map<String, dynamic>> getStats() async {
    try {
      final res = await client
          .get(Uri.parse('$baseUrl/etudiants/stats'))
          .timeout(_timeout);
      if (res.statusCode == 200) return jsonDecode(res.body);
      throw Exception('Erreur stats');
    } catch (e) {
      throw Exception('Erreur stats: $e');
    }
  }

  static Future<void> addEtudiant(Etudiant e) async {
    final res = await client
        .post(
          Uri.parse('$baseUrl/etudiants'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(e.toJson()),
        )
        .timeout(_timeout);
    if (res.statusCode != 201) throw Exception('Erreur ajout: ${res.body}');
  }

  static Future<void> updateEtudiant(int id, Etudiant e) async {
    final res = await client
        .put(
          Uri.parse('$baseUrl/etudiants/$id'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(e.toJson()),
        )
        .timeout(_timeout);
    if (res.statusCode != 200) throw Exception('Erreur modification: ${res.body}');
  }

  static Future<void> deleteEtudiant(int id) async {
    final res = await client
        .delete(Uri.parse('$baseUrl/etudiants/$id'))
        .timeout(_timeout);
    if (res.statusCode != 200) throw Exception('Erreur suppression: ${res.body}');
  }

  static Future<String?> login(String username, String password) async {
    try {
      print('🔐 Tentative login: $username');

      final res = await client
          .post(
            Uri.parse('$baseUrl/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': username.trim(),
              'password': password.trim(),
            }),
          )
          .timeout(_timeout);

      print('📡 Login response: ${res.statusCode} — ${res.body}');

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['user'] as String?;
      }
      return null;
    } on SocketException {
      print('❌ SocketException: serveur inaccessible');
      return null;
    } catch (e) {
      print('❌ Erreur login: $e');
      return null;
    }
  }

  static Future<bool> register(String username, String password) async {
    try {
      print('📝 Tentative register: $username');

      final res = await client
          .post(
            Uri.parse('$baseUrl/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': username.trim(),
              'password': password.trim(),
            }),
          )
          .timeout(_timeout);

      print('📡 Register response: ${res.statusCode} — ${res.body}');

      return res.statusCode == 201;
    } on SocketException {
      print('❌ SocketException: serveur inaccessible');
      return false;
    } catch (e) {
      print('❌ Erreur register: $e');
      return false;
    }
  }

  static Future<bool> setBiometric(String username, bool enabled) async {
    try {
      final res = await client
          .post(
            Uri.parse('$baseUrl/users/biometric'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'username': username, 'enabled': enabled}),
          )
          .timeout(_timeout);
      return res.statusCode == 200;
    } catch (e) {
      print('❌ Erreur setBiometric: $e');
      return false;
    }
  }

  static Future<bool> isBiometricEnabled(String username) async {
    try {
      final res = await client
          .get(Uri.parse('$baseUrl/users/biometric/$username'))
          .timeout(_timeout);
      if (res.statusCode == 200) {
        return jsonDecode(res.body)['enabled'] ?? false;
      }
      return false;
    } catch (e) {
      print('❌ Erreur isBiometricEnabled: $e');
      return false;
    }
  }
}
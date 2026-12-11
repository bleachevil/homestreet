import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'api_client.dart';

class AuthService {
  AuthService() : _storage = const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _tokenKey = 'access_token';

  String? _token;
  String? get token => _token;

  Future<void> loadToken() async {
    _token = await _storage.read(key: _tokenKey);
  }

  Future<void> signInWithApple() async {
    final rawNonce = _generateNonce();
    final hashed = sha256.convert(utf8.encode(rawNonce)).toString();

    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: hashed,
    );

    final client = ApiClient();
    final displayName = [
      credential.givenName,
      credential.familyName,
    ].where((e) => e != null && e.isNotEmpty).join(' ');

    final resp = await client.postJson('/auth/apple', {
      'id_token': credential.identityToken,
      'nonce': rawNonce,
      if (displayName.isNotEmpty) 'display_name': displayName,
    });

    _token = resp['access_token'] as String;
    await _storage.write(key: _tokenKey, value: _token);
  }

  /// Simulator / dev without Apple ID.
  Future<void> signInMock() async {
    final client = ApiClient();
    final resp = await client.postJson('/auth/apple', {
      'provider_user_id': 'dev_${DateTime.now().millisecondsSinceEpoch}',
      'email': 'dev@example.com',
      'display_name': 'Dev Parent',
    });
    _token = resp['access_token'] as String;
    await _storage.write(key: _tokenKey, value: _token);
  }

  Future<void> deleteAccount() async {
    if (_token == null) return;
    final client = ApiClient(token: _token);
    await client.delete('/auth/account');
    await signOut();
  }

  Future<void> signOut() async {
    _token = null;
    await _storage.delete(key: _tokenKey);
  }

  String _generateNonce([int length = 32]) {
    const charset = '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(length, (_) => charset[random.nextInt(charset.length)]).join();
  }
}
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'api_service.dart';
import 'storage_service.dart';

class GoogleAuthService {
  static const String _webAndServerClientId =
      '729101956164-rm9npvconf2bulul56b0239v4jqgoq36.apps.googleusercontent.com';

  static Future<void>? _initFuture;

  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final ApiService _apiService = ApiService();

  Stream<GoogleSignInAuthenticationEvent> get authenticationEvents =>
      _googleSignIn.authenticationEvents;

  Future<void> initialize() {
    return _initFuture ??= _googleSignIn
        .initialize(
          clientId: kIsWeb ? _webAndServerClientId : null,
          serverClientId: kIsWeb ? null : _webAndServerClientId,
        )
        .catchError((Object error) {
          _initFuture = null;
          throw error;
        });
  }

  Future<Response> completeBackendSignIn(
    GoogleSignInAccount account, {
    bool rememberMe = true,
  }) async {
    final String? idToken = account.authentication.idToken;

    if (idToken == null || idToken.isEmpty) {
      throw Exception('Google ID token was not returned');
    }

    final response = await _apiService.googleLogin(idToken: idToken);
    final data = response.data;

    if (data['token'] == null) {
      throw Exception('Backend did not return an authentication token');
    }

    await StorageService.saveToken(
      data['token'],
      persist: rememberMe,
    );

    return response;
  }

  Future<Response> signIn({bool rememberMe = true}) async {
    await initialize();

    if (!_googleSignIn.supportsAuthenticate()) {
      throw UnsupportedError(
        'Direct authenticate() is not supported on this platform.',
      );
    }

    final GoogleSignInAccount account = await _googleSignIn.authenticate();
    return completeBackendSignIn(account, rememberMe: rememberMe);
  }

  Future<void> signOut() async {
    await initialize();
    await _googleSignIn.signOut();
  }
}

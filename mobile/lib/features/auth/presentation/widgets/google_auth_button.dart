import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:unify/core/services/google_auth_service.dart';
import 'package:unify/core/services/google_web_button.dart';

import 'social_login_button.dart';

/// Renders the platform-appropriate Google Sign-In control and completes
/// backend JWT exchange on both mobile and web.
class GoogleAuthButton extends StatefulWidget {
  final bool isLoading;
  final bool Function()? getRememberMe;
  final ValueChanged<bool> onLoadingChanged;
  final String successPrefix;
  final String errorPrefix;

  const GoogleAuthButton({
    super.key,
    required this.isLoading,
    required this.onLoadingChanged,
    this.getRememberMe,
    this.successPrefix = 'Google login successful',
    this.errorPrefix = 'Google Sign-In failed',
  });

  @override
  State<GoogleAuthButton> createState() => _GoogleAuthButtonState();
}

class _GoogleAuthButtonState extends State<GoogleAuthButton> {
  final GoogleAuthService _googleAuthService = GoogleAuthService();
  StreamSubscription<GoogleSignInAuthenticationEvent>? _authSub;
  Future<void>? _webInitFuture;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _webInitFuture = _googleAuthService.initialize();
      _authSub = _googleAuthService.authenticationEvents.listen(
        (event) {
          if (event is GoogleSignInAuthenticationEventSignIn) {
            _handleAccountSignIn(event.user);
          }
        },
        onError: (Object error) {
          _showMessage('${widget.errorPrefix}: $error');
        },
      );
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _handleAccountSignIn(GoogleSignInAccount account) async {
    if (widget.isLoading) return;
    final rememberMe = widget.getRememberMe?.call() ?? true;

    try {
      widget.onLoadingChanged(true);
      final response = await _googleAuthService.completeBackendSignIn(
        account,
        rememberMe: rememberMe,
      );
      if (!mounted) return;
      _onAuthResponse(response.data);
    } catch (e) {
      _showMessage('${widget.errorPrefix}: $e');
    } finally {
      if (mounted) widget.onLoadingChanged(false);
    }
  }

  Future<void> _signInMobile() async {
    if (widget.isLoading) return;
    final rememberMe = widget.getRememberMe?.call() ?? true;

    try {
      widget.onLoadingChanged(true);
      final response = await _googleAuthService.signIn(rememberMe: rememberMe);
      if (!mounted) return;
      _onAuthResponse(response.data);
    } catch (e) {
      _showMessage('${widget.errorPrefix}: $e');
    } finally {
      if (mounted) widget.onLoadingChanged(false);
    }
  }

  void _onAuthResponse(dynamic data) {
    if (data is Map && data['token'] != null) {
      final email = data['user'] is Map ? data['user']['email'] : '';
      _showMessage('${widget.successPrefix}: $email');
      context.go('/home');
    } else {
      throw Exception('Authentication token was not returned by the server');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return FutureBuilder<void>(
        future: _webInitFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return SocialLoginButton(
              icon: Icons.g_mobiledata,
              title: 'Continue with Google',
              onPressed: () =>
                  _showMessage('${widget.errorPrefix}: ${snapshot.error}'),
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const SizedBox(
              height: 55,
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }

          return AbsorbPointer(
            absorbing: widget.isLoading,
            child: Opacity(
              opacity: widget.isLoading ? 0.6 : 1.0,
              child: SizedBox(
                width: double.infinity,
                height: 55,
                child: Center(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return buildGoogleWebButton(width: constraints.maxWidth);
                    },
                  ),
                ),
              ),
            ),
          );
        },
      );
    }

    return SocialLoginButton(
      icon: Icons.g_mobiledata,
      title: widget.isLoading ? 'Connecting...' : 'Continue with Google',
      onPressed: widget.isLoading ? null : _signInMobile,
    );
  }
}

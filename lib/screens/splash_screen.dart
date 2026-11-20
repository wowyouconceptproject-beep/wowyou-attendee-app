
import "dart:async";

import "package:flutter/material.dart";
import "package:provider/provider.dart";
import "package:wowyou_event/theme/app_colors.dart";

import "../providers/auth_provider.dart";
import "../services/attendee_profile_service.dart";
import "../utils/storage.dart";

import "attendee_profile_screen.dart";
import "main_navigation_screen.dart";
import "policies/policy_consent_screen.dart";

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
  });

  @override
  State<SplashScreen> createState() =>
      _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const String _policyVersion = "v1.0";

  final AttendeeProfileService _profileService =
      AttendeeProfileService();

  late final AnimationController _controller;

  late final Animation<double> _fadeAnimation;

  String _status = "Preparing your experience...";

  bool _navigationInProgress = false;

  /*
  |--------------------------------------------------------------------------
  | Init
  |--------------------------------------------------------------------------
  */

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(
        milliseconds: 1200,
      ),
    )..repeat(reverse: true);

    _fadeAnimation = Tween<double>(
      begin: 0.45,
      end: 1,
    ).animate(_controller);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _bootstrap();
      }
    });
  }

  /*
  |--------------------------------------------------------------------------
  | Dispose
  |--------------------------------------------------------------------------
  */

  @override
  void dispose() {
    _controller.dispose();

    super.dispose();
  }

  /*
  |--------------------------------------------------------------------------
  | Update Status
  |--------------------------------------------------------------------------
  */

  void _updateStatus(String status) {
    if (!mounted) {
      return;
    }

    setState(() {
      _status = status;
    });
  }

  /*
  |--------------------------------------------------------------------------
  | Bootstrap
  |--------------------------------------------------------------------------
  */

  Future<void> _bootstrap() async {
    if (_navigationInProgress) {
      return;
    }

    final auth = context.read<AuthProvider>();

    _updateStatus(
      "Checking your account...",
    );

    try {
      await auth.loadUser();

      if (!mounted) {
        return;
      }

      /*
      |--------------------------------------------------------------------------
      | Authentication
      |--------------------------------------------------------------------------
      */

      if (!auth.isAuthenticated) {
        _navigateToHome();

        return;
      }

      /*
      |--------------------------------------------------------------------------
      | Policy Consent
      |--------------------------------------------------------------------------
      */

      _updateStatus(
        "Checking platform policies...",
      );

      final acceptedVersion =
          await Storage.getPolicyConsentVersion();

      if (!mounted) {
        return;
      }

      if (acceptedVersion != _policyVersion) {
        await _showPolicyConsent();

        return;
      }

      /*
      |--------------------------------------------------------------------------
      | Continue
      |--------------------------------------------------------------------------
      */

      await _continueAfterConsent();
    } catch (error, stackTrace) {
      debugPrint(
        "SPLASH BOOTSTRAP ERROR: $error",
      );

      debugPrint(
        stackTrace.toString(),
      );

      if (!mounted) {
        return;
      }

      _updateStatus(
        "Unable to prepare your experience.",
      );
    }
  }

  /*
  |--------------------------------------------------------------------------
  | Show Policy Consent
  |--------------------------------------------------------------------------
  |
  | IMPORTANT:
  | Use Navigator.push, not pushReplacement.
  |
  | The splash screen must remain mounted because it owns
  | the profile-loading and final navigation process.
  |
  */

  Future<void> _showPolicyConsent() async {
    if (!mounted) {
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PolicyConsentScreen(
          onAccepted: _continueAfterConsent,
        ),
      ),
    );
  }

  /*
  |--------------------------------------------------------------------------
  | Continue After Consent
  |--------------------------------------------------------------------------
  */

  Future<void> _continueAfterConsent() async {
    if (!mounted || _navigationInProgress) {
      return;
    }

    _navigationInProgress = true;

    try {
      final auth = context.read<AuthProvider>();

      if (!auth.isAuthenticated || auth.token == null) {
        throw Exception(
          "Your session has expired. Please sign in again.",
        );
      }

      /*
      |--------------------------------------------------------------------------
      | Verify Local Policy Consent
      |--------------------------------------------------------------------------
      */

      _updateStatus(
        "Confirming your policy acceptance...",
      );

      final acceptedVersion =
          await Storage.getPolicyConsentVersion();

      if (!mounted) {
        return;
      }

      if (acceptedVersion != _policyVersion) {
        throw Exception(
          "Policy acceptance could not be verified. Please try again.",
        );
      }

      /*
      |--------------------------------------------------------------------------
      | Load Attendee Profile
      |--------------------------------------------------------------------------
      */

      _updateStatus(
        "Loading your profile...",
      );

      final profile =
          await _profileService.getMyProfile(
        auth.token!,
      );

      if (!mounted) {
        return;
      }

      /*
      |--------------------------------------------------------------------------
      | Prepare Destination
      |--------------------------------------------------------------------------
      */

      _updateStatus(
        "Almost ready...",
      );

      await Future.delayed(
        const Duration(
          milliseconds: 500,
        ),
      );

      if (!mounted) {
        return;
      }

      /*
      |--------------------------------------------------------------------------
      | Navigate
      |--------------------------------------------------------------------------
      |
      | Remove both the policy screen and splash screen.
      |
      */

      final destination = profile == null
          ? const AttendeeProfileScreen()
          : const MainNavigationScreen();

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => destination,
        ),
        (route) => false,
      );
    } catch (error, stackTrace) {
      debugPrint(
        "CONTINUE AFTER CONSENT ERROR: $error",
      );

      debugPrint(
        stackTrace.toString(),
      );

      _navigationInProgress = false;

      if (!mounted) {
        return;
      }

      _updateStatus(
        "Unable to load your account.",
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString(),
          ),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  /*
  |--------------------------------------------------------------------------
  | Navigate To Home
  |--------------------------------------------------------------------------
  */

  void _navigateToHome() {
    if (!mounted || _navigationInProgress) {
      return;
    }

    _navigationInProgress = true;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const MainNavigationScreen(),
      ),
      (route) => false,
    );
  }

  /*
  |--------------------------------------------------------------------------
  | Build
  |--------------------------------------------------------------------------
  */

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 32,
          ),
          child: Column(
            children: [
              const Spacer(),

              AnimatedBuilder(
                animation: _fadeAnimation,
                builder: (_, __) {
                  return Opacity(
                    opacity: _fadeAnimation.value,
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Color(0x333E86A4),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              const Text(
                "WOWYOU",
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 8,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                "EVENT TECHNOLOGY",
                style: TextStyle(
                  color: Colors.white.withValues(
                    alpha: 0.55,
                  ),
                  letterSpacing: 5,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 40),

              const Text(
                "Where Events Connect\nPeople & Possibilities",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 24,
                  height: 1.35,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const Spacer(),

              ClipRRect(
                borderRadius: BorderRadius.circular(
                  20,
                ),
                child: const LinearProgressIndicator(
                  minHeight: 4,
                  backgroundColor: AppColors.border,
                  valueColor: AlwaysStoppedAnimation(
                    AppColors.primary,
                  ),
                ),
              ),

              const SizedBox(height: 18),

              AnimatedSwitcher(
                duration: const Duration(
                  milliseconds: 300,
                ),
                child: Text(
                  _status,
                  key: ValueKey(_status),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    letterSpacing: 0.5,
                  ),
                ),
              ),

              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}

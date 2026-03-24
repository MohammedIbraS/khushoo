import 'package:flutter/material.dart';
import 'package:mosque_silence/gen_l10n/app_localizations.dart';
import 'package:permission_handler/permission_handler.dart';
import '../app_controller.dart';
import '../services/notification_service.dart';
import '../services/geofence_service.dart';
import '../services/ringer_service.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final AppController controller;
  const OnboardingScreen({super.key, required this.controller});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  static const _totalPages = 6;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
          duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
    }
  }

  Future<void> _finish() async {
    await widget.controller.completeOnboarding();
    if (mounted) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => HomeScreen(controller: widget.controller)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Page indicator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: List.generate(
                  _totalPages,
                  (i) => Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: i <= _currentPage
                            ? cs.primary
                            : cs.onSurface.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _currentPage = i),
                children: [
                  _WelcomePage(l10n: l10n, cs: cs),
                  _PermissionPage(
                    icon: Icons.location_on,
                    title: l10n.onboardingLocationTitle,
                    desc: l10n.onboardingLocationDesc,
                    buttonLabel: l10n.grantAccess,
                    cs: cs,
                    onGrant: () async {
                      await GeofenceService.requestLocationPermission();
                      _next();
                    },
                    onSkip: _next,
                    l10n: l10n,
                  ),
                  _PermissionPage(
                    icon: Icons.notifications_active,
                    title: l10n.onboardingNotifTitle,
                    desc: l10n.onboardingNotifDesc,
                    buttonLabel: l10n.allowNotifications,
                    cs: cs,
                    onGrant: () async {
                      await NotificationService().requestPermissions();
                      _next();
                    },
                    onSkip: _next,
                    l10n: l10n,
                  ),
                  _PermissionPage(
                    icon: Icons.volume_off,
                    title: l10n.onboardingDndTitle,
                    desc: l10n.onboardingDndDesc,
                    buttonLabel: l10n.enableDnd,
                    cs: cs,
                    onGrant: () async {
                      await RingerService().requestDndPermission();
                      _next();
                    },
                    onSkip: _next,
                    l10n: l10n,
                  ),
                  _PermissionPage(
                    icon: Icons.battery_saver,
                    title: l10n.onboardingBatteryTitle,
                    desc: l10n.onboardingBatteryDesc,
                    buttonLabel: l10n.excludeBattery,
                    cs: cs,
                    onGrant: () async {
                      await Permission.ignoreBatteryOptimizations.request();
                      _next();
                    },
                    onSkip: _next,
                    l10n: l10n,
                  ),
                  _DonePage(
                    l10n: l10n,
                    cs: cs,
                    onFinish: _finish,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  final AppLocalizations l10n;
  final ColorScheme cs;
  const _WelcomePage({required this.l10n, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.mosque, size: 56, color: cs.primary),
          ),
          const SizedBox(height: 32),
          Text(
            l10n.onboardingWelcomeTitle,
            style: TextStyle(
                color: cs.onSurface,
                fontSize: 28,
                fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.onboardingWelcomeDesc,
            style: TextStyle(
                color: cs.onSurface.withValues(alpha: 0.6), fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: cs.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => context
                  .findAncestorStateOfType<_OnboardingScreenState>()
                  ?._next(),
              child: Text(l10n.next, style: const TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;
  final String buttonLabel;
  final ColorScheme cs;
  final VoidCallback onGrant;
  final VoidCallback onSkip;
  final AppLocalizations l10n;

  const _PermissionPage({
    required this.icon,
    required this.title,
    required this.desc,
    required this.buttonLabel,
    required this.cs,
    required this.onGrant,
    required this.onSkip,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 48, color: cs.primary),
          ),
          const SizedBox(height: 32),
          Text(
            title,
            style: TextStyle(
                color: cs.onSurface,
                fontSize: 24,
                fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            desc,
            style: TextStyle(
                color: cs.onSurface.withValues(alpha: 0.6), fontSize: 15),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: cs.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: onGrant,
              child: Text(buttonLabel, style: const TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onSkip,
            child: Text(l10n.skip,
                style:
                    TextStyle(color: cs.onSurface.withValues(alpha: 0.4))),
          ),
        ],
      ),
    );
  }
}

class _DonePage extends StatelessWidget {
  final AppLocalizations l10n;
  final ColorScheme cs;
  final VoidCallback onFinish;

  const _DonePage(
      {required this.l10n, required this.cs, required this.onFinish});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle, size: 60, color: Colors.green),
          ),
          const SizedBox(height: 32),
          Text(
            l10n.onboardingDoneTitle,
            style: TextStyle(
                color: cs.onSurface,
                fontSize: 28,
                fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.onboardingDoneDesc,
            style: TextStyle(
                color: cs.onSurface.withValues(alpha: 0.6), fontSize: 15),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: cs.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: onFinish,
              child: Text(l10n.getStarted, style: const TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }
}

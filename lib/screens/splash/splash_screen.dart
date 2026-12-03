import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback? onSplashComplete;

  const SplashScreen({super.key, this.onSplashComplete});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late TapGestureRecognizer _privacyTapRecognizer;

  @override
  void initState() {
    super.initState();

    // Pick a random background image each launch
    final bgOptions = [
      'assets/images/load-bg.jpg',
      'assets/images/load-bg-2.jpg',
      'assets/images/load-bg-3.jpg',
    ];
    _bgAsset = bgOptions[Random().nextInt(bgOptions.length)];

    _fadeController = AnimationController(
      duration: Duration(milliseconds: 1000),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeIn));
    _fadeController.forward();

    _privacyTapRecognizer = TapGestureRecognizer()
      ..onTap = () async {
        final url = Uri.parse(
          'https://sites.google.com/view/policy-privacy-cs/ana-sayfa',
        );
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
        }
      };

    _checkPrivacyPolicy();
  }

  Future<void> _checkPrivacyPolicy() async {
    final prefs = await SharedPreferences.getInstance();
    final accepted = prefs.getBool('privacyAccepted') ?? false;
    if (!accepted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showPrivacyDialog());
    } else {
      _startSplashSequence();
    }
  }

  void _startSplashSequence() async {
    await Future.delayed(const Duration(milliseconds: 3000));
    if (!mounted) return;
    try {
      await _fadeController.reverse();
    } catch (_) {}
    if (!mounted) return;
    widget.onSplashComplete?.call();
  }

  void _showPrivacyDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF181A20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            'Gizlilik Politikası',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          content: RichText(
            text: TextSpan(
              style: TextStyle(
                color: Colors.white..withValues(alpha: 0.87),
                fontSize: 16,
              ),
              children: [
                TextSpan(text: 'Uygulamayı kullanmaya devam edebilmek için '),
                TextSpan(
                  text: 'Gizlilik Politikası',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.lightBlueAccent,
                    decoration: TextDecoration.underline,
                  ),
                  recognizer: _privacyTapRecognizer,
                ),
                TextSpan(
                  text: ' metnimizi okuduğunuzu ve kabul ettiğinizi onaylayın.',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Colors.lightBlueAccent,
              ),
              onPressed: () async {
                Navigator.of(context).pop();
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool('privacyAccepted', true);
                _startSplashSequence();
              },
              child: Text(
                'Kabul Ediyorum',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _privacyTapRecognizer.dispose();

    super.dispose();
  }

  late final String _bgAsset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          color: Color(0xFF0A0E27),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  _bgAsset,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  gaplessPlayback: true,
                ),
              ),
              Positioned(
                top: 30,
                right: 20,
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                    value: null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

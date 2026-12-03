import 'package:pod_fighter/services/game_settings.dart';
import 'package:flutter/material.dart';
import 'package:pod_fighter/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:math' as math;

class ScoresScreen extends StatefulWidget {
  const ScoresScreen({super.key});

  @override
  State<ScoresScreen> createState() => _ScoresScreenState();
}

class _ScoresScreenState extends State<ScoresScreen>
    with TickerProviderStateMixin {
  List<int> scores = [];
  late AnimationController _particleController;
  late AnimationController _fadeController;
  final AudioPlayer _buttonSoundPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _loadScores();

    _particleController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    )..repeat();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..forward();
  }

  Future<void> _loadScores() async {
    final prefs = await SharedPreferences.getInstance();
    final scoreList = prefs.getStringList('scoreHistory') ?? [];
    setState(() {
      scores = scoreList.map((s) => int.parse(s)).toList()
        ..sort((a, b) => b.compareTo(a)); // En yüksekten en düşüğe sırala
    });
  }

  Future<void> _clearScores() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('scoreHistory');
    setState(() {
      scores = [];
    });
  }

  Future<void> _playButtonSound() async {
    final prefs = await SharedPreferences.getInstance();
    final soundEnabled = prefs.getBool('soundEnabled') ?? true;
    final sfx = GameSettings.instance.sfxVolume;
    if (soundEnabled && sfx > 0) {
      _buttonSoundPlayer.setVolume(0.5 * sfx);
      _buttonSoundPlayer.play(AssetSource('sounds/arcade-coin-sfx.wav'));
    }
  }

  @override
  void dispose() {
    _particleController.dispose();
    _fadeController.dispose();
    _buttonSoundPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F0C29), Color(0xFF302B63), Color(0xFF24243e)],
          ),
        ),
        child: Stack(
          children: [
            // Arka plan partikülleri
            ...List.generate(20, (index) => _buildParticle(index)),

            SafeArea(
              child: FadeTransition(
                opacity: _fadeController,
                child: Column(
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Row(
                        children: [
                          // Geri butonu
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(15),
                              onTap: () {
                                _playButtonSound();
                                Navigator.pop(context);
                              },
                              child: Container(
                                padding: EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(15),
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.cyan.withValues(alpha: 0.3),
                                      Colors.purple.withValues(alpha: 0.3),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    width: 1,
                                  ),
                                ),
                                child: Image.asset(
                                  'assets/images/icons/back-row-ic.png',
                                  width: 24,
                                  height: 24,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),

                          Spacer(),
                          // Başlık
                          ShaderMask(
                            shaderCallback: (bounds) => LinearGradient(
                              colors: [
                                Colors.cyan.shade300,
                                Colors.purple.shade300,
                              ],
                            ).createShader(bounds),
                            child: Text(
                              AppLocalizations.of(context)!.score,
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 4,
                              ),
                            ),
                          ),
                          Spacer(),
                          // Temizle butonu
                          if (scores.isNotEmpty)
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(15),
                                onTap: () {
                                  _playButtonSound();
                                  _showClearDialog();
                                },
                                child: Container(
                                  padding: EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(15),
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.red.withValues(alpha: 0.4),
                                        Colors.red.withValues(alpha: 0.2),
                                      ],
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.2,
                                      ),
                                      width: 1,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.delete_outline,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Skor Listesi
                    Expanded(
                      child: scores.isEmpty
                          ? _buildEmptyState()
                          : _buildScoreList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParticle(int index) {
    final random = math.Random(index);
    final size = 2.0 + random.nextDouble() * 4;

    return AnimatedBuilder(
      animation: _particleController,
      builder: (context, child) {
        final progress = (_particleController.value + index / 20) % 1.0;
        final screenHeight = MediaQuery.of(context).size.height;
        final screenWidth = MediaQuery.of(context).size.width;

        return Positioned(
          left: (random.nextDouble() * screenWidth),
          top: progress * screenHeight,
          child: Opacity(
            opacity: (0.2 + math.sin(progress * math.pi) * 0.3).clamp(0.0, 1.0),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.cyan.withValues(alpha: 0.8),
                    Colors.purple.withValues(alpha: 0.4),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.cyan.withValues(alpha: 0.5),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  Colors.cyan.withValues(alpha: 0.2),
                  Colors.purple.withValues(alpha: 0.2),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
                width: 2,
              ),
            ),
            child: Icon(
              Icons.emoji_events_outlined,
              size: 60,
              color: Colors.white.withValues(alpha: 0.3),
            ),
          ),
          SizedBox(height: 30),
          Text(
            'No Scores Yet',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 24,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Play the game to earn scores!',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 16,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreList() {
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: scores.length,
      itemBuilder: (context, index) {
        final score = scores[index];
        final rank = index + 1;
        final isTop3 = rank <= 3;

        Color rankColor;
        IconData? medalIcon;

        if (rank == 1) {
          rankColor = Colors.amber;
          medalIcon = Icons.emoji_events;
        } else if (rank == 2) {
          rankColor = Colors.grey.shade300;
          medalIcon = Icons.emoji_events;
        } else if (rank == 3) {
          rankColor = Colors.orange.shade300;
          medalIcon = Icons.emoji_events;
        } else {
          rankColor = Colors.cyan.shade300;
        }

        return TweenAnimationBuilder<double>(
          duration: Duration(milliseconds: 300 + (index * 50)),
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(0, 30 * (1 - value)),
              child: Opacity(opacity: value, child: child),
            );
          },
          child: Container(
            margin: EdgeInsets.only(bottom: 12),
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                colors: isTop3
                    ? [
                        rankColor.withValues(alpha: 0.3),
                        rankColor.withValues(alpha: 0.1),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.1),
                        Colors.white.withValues(alpha: 0.05),
                      ],
              ),
              border: Border.all(
                color: isTop3
                    ? rankColor.withValues(alpha: 0.5)
                    : Colors.white.withValues(alpha: 0.2),
                width: isTop3 ? 2 : 1,
              ),
              boxShadow: isTop3
                  ? [
                      BoxShadow(
                        color: rankColor.withValues(alpha: 0.3),
                        blurRadius: 15,
                        spreadRadius: 2,
                      ),
                    ]
                  : [],
            ),
            child: Row(
              children: [
                // Sıralama
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        rankColor.withValues(alpha: 0.4),
                        rankColor.withValues(alpha: 0.2),
                      ],
                    ),
                    border: Border.all(
                      color: rankColor.withValues(alpha: 0.6),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: medalIcon != null
                        ? Icon(medalIcon, color: rankColor, size: 28)
                        : Text(
                            '#$rank',
                            style: TextStyle(
                              color: rankColor,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                SizedBox(width: 20),
                // Skor
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Game #$rank',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 14,
                          letterSpacing: 1,
                        ),
                      ),
                      SizedBox(height: 4),
                      ShaderMask(
                        shaderCallback: (bounds) => LinearGradient(
                          colors: [
                            Colors.cyan.shade200,
                            Colors.purple.shade200,
                          ],
                        ).createShader(bounds),
                        child: Text(
                          '$score Points',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Sağ tarafta dekoratif ikon
                Icon(
                  Icons.stars,
                  color: rankColor.withValues(alpha: 0.4),
                  size: 32,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showClearDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.red.withValues(alpha: 0.5), width: 2),
        ),
        title: Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.red.shade400),
            SizedBox(width: 10),
            Text('Clear Scores', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Text(
          'All scores will be deleted. Are you sure?',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _playButtonSound();
              Navigator.pop(context);
            },
            child: Text(
              'CANCEL',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade400,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              _playButtonSound();
              _clearScores();
              Navigator.pop(context);
            },
            child: Text('CLEAR'),
          ),
        ],
      ),
    );
  }
}

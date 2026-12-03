import 'package:flutter/material.dart';

class AdChainStepData {
  final int stepNumber;
  final String title;
  final String rewardText;
  final IconData icon;
  final Color accentColor;
  final bool isCompleted;
  final bool isCurrent;

  const AdChainStepData({
    required this.stepNumber,
    required this.title,
    required this.rewardText,
    required this.icon,
    required this.accentColor,
    required this.isCompleted,
    required this.isCurrent,
  });

  bool get isLocked => !isCompleted && !isCurrent;
}

class AdChainHolographicDialog extends StatelessWidget {
  final List<AdChainStepData> steps;
  final int remainingAds;
  final bool isLoading;
  final VoidCallback onClose;
  final ValueChanged<int> onWatchStep;

  const AdChainHolographicDialog({
    super.key,
    required this.steps,
    required this.remainingAds,
    required this.isLoading,
    required this.onClose,
    required this.onWatchStep,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 30),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.cyanAccent.withValues(alpha: 0.28),
              const Color(0xFF143B6E).withValues(alpha: 0.92),
              const Color(0xFF24163F).withValues(alpha: 0.96),
            ],
          ),
          border: Border.all(
            color: Colors.cyanAccent.withValues(alpha: 0.45),
            width: 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.cyanAccent.withValues(alpha: 0.18),
              blurRadius: 28,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Colors.cyanAccent.withValues(alpha: 0.95),
                        Colors.blueAccent.withValues(alpha: 0.75),
                      ],
                    ),
                  ),
                  child: const Icon(
                    Icons.rocket_launch,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Reklam Zinciri',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.96),
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Gunluk hak: $remainingAds / 5',
                        style: TextStyle(
                          color: Colors.cyanAccent.withValues(alpha: 0.85),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: isLoading ? null : onClose,
                  icon: const Icon(Icons.close, color: Colors.white70),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Her adim farkli odul verir. Son adim ekstra skin karti ve coin aciyor.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 13,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 20),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (int i = 0; i < steps.length; i++) ...[
                    _StepCard(
                      step: steps[i],
                      isLoading: isLoading,
                      onWatchStep: onWatchStep,
                    ),
                    if (i != steps.length - 1)
                      Container(
                        width: 26,
                        height: 2,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              steps[i].isCompleted
                                  ? steps[i].accentColor.withValues(alpha: 0.9)
                                  : Colors.white12,
                              steps[i + 1].isCurrent
                                  ? steps[i + 1].accentColor.withValues(
                                      alpha: 0.9,
                                    )
                                  : Colors.white12,
                            ],
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                children: [
                  Icon(
                    remainingAds > 0 ? Icons.bolt : Icons.schedule,
                    color: remainingAds > 0
                        ? Colors.amberAccent
                        : Colors.white54,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      remainingAds > 0
                          ? 'Siradaki aktif dugmeye basarak zinciri devam ettirebilirsin.'
                          : 'Bugunluk tum reklam zinciri tamamlandi. Zincir yarin resetlenir.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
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

class _StepCard extends StatelessWidget {
  final AdChainStepData step;
  final bool isLoading;
  final ValueChanged<int> onWatchStep;

  const _StepCard({
    required this.step,
    required this.isLoading,
    required this.onWatchStep,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = step.isCompleted
        ? Colors.greenAccent
        : step.isCurrent
        ? step.accentColor
        : Colors.white24;

    final background = step.isCompleted
        ? Colors.greenAccent.withValues(alpha: 0.08)
        : step.isCurrent
        ? step.accentColor.withValues(alpha: 0.10)
        : Colors.black.withValues(alpha: 0.18);

    return Container(
      width: 150,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: background,
        border: Border.all(color: borderColor.withValues(alpha: 0.9), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: borderColor.withValues(alpha: 0.18),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      borderColor.withValues(alpha: 0.95),
                      borderColor.withValues(alpha: 0.45),
                    ],
                  ),
                ),
                alignment: Alignment.center,
                child: step.isCompleted
                    ? const Icon(Icons.check, color: Colors.white, size: 18)
                    : Text(
                        '${step.stepNumber}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
              ),
              const Spacer(),
              Icon(step.icon, color: borderColor, size: 19),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            step.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            step.rewardText,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.76),
              fontSize: 12.5,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          _StatusChip(step: step),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: step.isCurrent && !isLoading
                  ? () => onWatchStep(step.stepNumber)
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: step.isCurrent
                    ? step.accentColor
                    : Colors.white12,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.white10,
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: isLoading && step.isCurrent
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      step.isCompleted
                          ? 'Tamamlandi'
                          : step.isCurrent
                          ? 'Reklam Izle'
                          : 'Kilitli',
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final AdChainStepData step;

  const _StatusChip({required this.step});

  @override
  Widget build(BuildContext context) {
    final Color color = step.isCompleted
        ? Colors.greenAccent
        : step.isCurrent
        ? step.accentColor
        : Colors.white54;

    final String label = step.isCompleted
        ? 'Tamam'
        : step.isCurrent
        ? 'Aktif'
        : 'Kilitli';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

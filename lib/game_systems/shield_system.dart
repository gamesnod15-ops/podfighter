/// Shield system for pod protection
class ShieldSystem {
  bool isActive = false;
  double remainingTime = 0.0;
  double totalDuration = 10.0; // 10 second shield

  bool get isShielded => isActive && remainingTime > 0;

  double get shieldPercent => remainingTime / totalDuration;

  void activate() {
    isActive = true;
    remainingTime = totalDuration;
  }

  void update(double deltaTime) {
    if (isActive && isShielded) {
      remainingTime -= deltaTime;
      if (remainingTime <= 0) {
        isActive = false;
        remainingTime = 0;
      }
    }
  }

  void deactivate() {
    isActive = false;
    remainingTime = 0;
  }

  void reset() {
    isActive = false;
    remainingTime = 0;
  }
}

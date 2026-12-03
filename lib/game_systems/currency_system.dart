/// Currency system for managing in-game coins
class CurrencySystem {
  int totalCoins = 0;

  void addCoins(int amount) {
    totalCoins = (totalCoins + amount).clamp(0, 999999999);
  }

  void removeCoins(int amount) {
    totalCoins = (totalCoins - amount).clamp(0, totalCoins);
  }

  bool canAfford(int cost) => totalCoins >= cost;

  void reset() {
    totalCoins = 0;
  }
}

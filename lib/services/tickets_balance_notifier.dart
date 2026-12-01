import 'package:flutter/foundation.dart';

/// Sinaliza que o saldo de bilhetes ativos mudou (ex.: após `POST /xp/tickets/deduzir`).
/// O [ProfilePage] escuta e volta a chamar `GET /xp/tickets` para atualizar o hero.
class TicketsBalanceNotifier extends ChangeNotifier {
  TicketsBalanceNotifier._();
  static final TicketsBalanceNotifier instance = TicketsBalanceNotifier._();

  void notifyTicketsConsumed() {
    notifyListeners();
  }
}

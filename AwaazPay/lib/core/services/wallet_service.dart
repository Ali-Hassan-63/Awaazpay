import 'repo_manager.dart';

class WalletService {
  WalletService(this._repos);
  final RepoManager _repos;
  Future<double> balance() => _repos.current.getBalance();
  Future<bool> canAfford(double amount) async => (await balance()) >= amount;
}

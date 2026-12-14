import '../core/errors/app_exception.dart';
import '../core/utils/ids.dart';
import '../models/recharge_model.dart';
import '../models/results.dart';
import '../models/user_model.dart';
import 'business_rules.dart';
import 'fake_backend.dart';
import 'wallet_service.dart';

class FakeWalletService implements WalletService {
  FakeWalletService({required this.backend});

  final FakeBackend backend;

  @override
  Stream<List<UserModel>> etudiants({String recherche = ''}) {
    final q = recherche.trim().toLowerCase();
    return backend.users.stream.map((all) {
      final list =
          all
              .where((u) => u.role == UserRole.student)
              .where(
                (u) =>
                    q.isEmpty ||
                    u.nom.toLowerCase().contains(q) ||
                    u.email.toLowerCase().contains(q),
              )
              .toList()
            ..sort(
              (a, b) => a.nom.toLowerCase().compareTo(b.nom.toLowerCase()),
            );
      return list;
    });
  }

  @override
  Future<RechargeResult> recharger({
    required String studentId,
    required int montant,
  }) async {
    final manager = backend.session.value;
    if (manager == null) throw AppException.unauthenticated();
    if (manager.role != UserRole.manager) throw AppException.permissionDenied();
    WalletRules.validateAmount(montant);
    await backend.wait();
    final student = backend.userById(studentId);
    if (student == null || student.role != UserRole.student) {
      throw AppException.notFound('Étudiant');
    }
    final updated = student.copyWith(solde: student.solde + montant);
    final recharge = RechargeModel(
      id: generateUuidV4(),
      studentId: student.uid,
      studentNom: student.nom,
      managerId: manager.uid,
      montant: montant,
      date: backend.clock(),
    );
    backend.recharges.value = [recharge, ...backend.recharges.value];
    backend.saveUser(updated);
    return RechargeResult(recharge: recharge, nouveauSolde: updated.solde);
  }

  @override
  Stream<List<RechargeModel>> recharges({String? studentId, int limite = 50}) {
    return backend.recharges.stream.map((all) {
      final list =
          all
              .where((r) => studentId == null || r.studentId == studentId)
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date));
      return list.take(limite).toList();
    });
  }
}

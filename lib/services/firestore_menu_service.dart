import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants/firestore_paths.dart';
import '../core/errors/app_exception.dart';
import '../core/errors/firebase_error_mapper.dart';
import '../core/utils/date_keys.dart';
import '../core/utils/network_guard.dart';
import '../models/menu_model.dart';
import '../models/results.dart';
import 'business_rules.dart';
import 'menu_service.dart';

class FirestoreMenuService implements MenuService {
  FirestoreMenuService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _db = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection(FirestorePaths.menus);

  static int _compare(MenuModel a, MenuModel b) {
    final d = a.dateKey.compareTo(b.dateKey);
    if (d != 0) return d;
    final s = a.service.compareTo(b.service); // « midi » < « soir »
    if (s != 0) return s;
    return a.nomPlat.compareTo(b.nomPlat);
  }

  Stream<List<MenuModel>> _watch(
    Query<Map<String, dynamic>> query, {
    required bool onlyActive,
  }) {
    return mapStreamErrors(
      query.snapshots().map((snap) {
        final list =
            snap.docs
                .map((d) => MenuModel.fromMap(d.id, d.data()))
                .where((m) => !onlyActive || m.actif)
                .toList()
              ..sort(_compare);
        return list;
      }),
    );
  }

  Stream<List<MenuModel>> _range(
    int fromOffset,
    int toOffset, {
    required bool onlyActive,
  }) {
    final today = dayOnly(DateTime.now());
    final q = _col
        .where(
          'dateKey',
          isGreaterThanOrEqualTo: dateKeyOf(addDays(today, fromOffset)),
        )
        .where(
          'dateKey',
          isLessThanOrEqualTo: dateKeyOf(addDays(today, toOffset)),
        );
    return _watch(q, onlyActive: onlyActive);
  }

  @override
  Stream<List<MenuModel>> menusDuJour() =>
      _watch(_col.where('dateKey', isEqualTo: todayKey()), onlyActive: true);

  @override
  Stream<List<MenuModel>> menusSemaine() => _range(0, 6, onlyActive: true);

  @override
  Stream<List<MenuModel>> tousLesMenus() => _range(-7, 30, onlyActive: false);

  String _requireUid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw AppException.unauthenticated();
    return uid;
  }

  @override
  Future<void> publierMenu(MenuDraft draft) async {
    MenuRules.validateDraft(draft);
    final uid = _requireUid();
    final key = dateKeyOf(draft.date);
    final ref = _col.doc(MenuRules.menuId(key, draft.service));
    await NetworkGuard.run(
      () => _db.runTransaction<void>((tx) async {
        final snap = await tx.get(ref);
        if (snap.exists) throw AppException.menuAlreadyExists();
        tx.set(ref, {
          'dateKey': key,
          'service': draft.service,
          'nomPlat': draft.nomPlat.trim(),
          'description': draft.description.trim(),
          'prix': draft.prix,
          'stockInitial': draft.stock,
          'stockRestant': draft.stock,
          'actif': draft.actif,
          'creePar': uid,
          'creeLe': FieldValue.serverTimestamp(),
        });
      }),
    );
  }

  @override
  Future<void> modifierMenu(String menuId, MenuDraft draft) async {
    MenuRules.validateDraft(draft);
    _requireUid();
    final ref = _col.doc(menuId);
    await NetworkGuard.run(
      () => _db.runTransaction<void>((tx) async {
        final snap = await tx.get(ref);
        final data = snap.data();
        if (!snap.exists || data == null) throw AppException.notFound('Menu');
        final old = MenuModel.fromMap(snap.id, data);
        tx.update(ref, {
          'nomPlat': draft.nomPlat.trim(),
          'description': draft.description.trim(),
          'prix': draft.prix,
          'stockInitial': draft.stock,
          'stockRestant': MenuRules.stockAfterEdit(
            oldInitial: old.stockInitial,
            oldRestant: old.stockRestant,
            newInitial: draft.stock,
          ),
          'actif': draft.actif,
        });
      }),
    );
  }

  @override
  Future<void> supprimerMenu(String menuId) async {
    _requireUid();
    await NetworkGuard.run(() => _col.doc(menuId).delete());
  }
}

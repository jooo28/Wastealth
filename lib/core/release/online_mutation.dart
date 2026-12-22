import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Critical mutations are confirmed by an online Firestore transaction, not
/// queued for later replay. This does not replace server rules. A network
/// failure after commit may still be ambiguous; refresh before retrying.
class OnlineMutation {
  static void requireAccount(String expected, String? actual) {
    if (expected.isEmpty || expected != actual) {
      throw StateError('Account changed');
    }
  }

  static Future<void> run(String uid,
      Future<void> Function(Transaction tx) operation) => runResult<void>(uid, operation);

  static Future<T> runResult<T>(String uid,
      Future<T> Function(Transaction tx) operation) async {
    requireAccount(uid, FirebaseAuth.instance.currentUser?.uid);
    final result = await FirebaseFirestore.instance.runTransaction<T>((tx) async {
      requireAccount(uid, FirebaseAuth.instance.currentUser?.uid);
      final value = await operation(tx);
      requireAccount(uid, FirebaseAuth.instance.currentUser?.uid);
      return value;
    });
    requireAccount(uid, FirebaseAuth.instance.currentUser?.uid);
    return result;
  }

  /// Compare exactly the fields the user saw, inside the server transaction.
  /// Never rebase a destructive action onto a newer record silently.
  static void expectFields(Map<String, dynamic> current,
      Map<String, dynamic> shown, Iterable<String> fields) {
    for (final key in fields) {
      if (current.containsKey(key) != shown.containsKey(key) ||
          current[key] != shown[key]) {
        throw StateError('Record changed. Refresh and review first.');
      }
    }
  }

  /// Only for the loan/swap create-only recovery paths. Their current rules
  /// deny a get of a nonexistent private document. A permission denial does
  /// not prove absence: the following create must use the SAME ID and existing
  /// rules must reject an overwrite. Network errors are never treated as absent.
  static Future<Map<String, dynamic>?> readCreateReceipt(String uid,
      DocumentReference<Map<String, dynamic>> ref) async {
    if (!['lending_loans','swap_offers'].contains(ref.parent.id)) {
      throw ArgumentError('Unsupported recovery collection');
    }
    requireAccount(uid, FirebaseAuth.instance.currentUser?.uid);
    try {
      final snapshot = await ref.get(const GetOptions(source: Source.server));
      requireAccount(uid, FirebaseAuth.instance.currentUser?.uid);
      if (snapshot.metadata.isFromCache || snapshot.metadata.hasPendingWrites) {
        throw StateError('Receipt is not server confirmed');
      }
      return snapshot.data();
    } on FirebaseException catch (e) {
      requireAccount(uid, FirebaseAuth.instance.currentUser?.uid);
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }

  /// A server read anchors the transaction to the current canonical record.
  static Future<Map<String, dynamic>> read(Transaction tx,
      DocumentReference<Map<String, dynamic>> ref) async {
    final data = (await tx.get(ref)).data();
    if (data == null) throw StateError('Record unavailable');
    return data;
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SearchResults {
  final List<Map<String, dynamic>> todos;
  final List<Map<String, dynamic>> plans;

  SearchResults({required this.todos, required this.plans});
}

/// Simple contains-based search over user's todos and plans.
/// Firestore doesn't support substring queries natively, so we
/// fetch user's items and filter on the client side.
Future<SearchResults> searchTodosAndPlans(String query) async {
  final trimmed = query.trim();
  if (trimmed.isEmpty) {
    return SearchResults(todos: [], plans: []);
  }

  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) {
    return SearchResults(todos: [], plans: []);
  }

  final firestore = FirebaseFirestore.instance;

  final todosSnap = await firestore
      .collection('todos')
      .where('uid', isEqualTo: uid)
      .get();

  final plansSnap = await firestore
      .collection('plans')
      .where('uid', isEqualTo: uid)
      .get();

  final lower = trimmed.toLowerCase();

  final todos = todosSnap.docs
      .where((doc) {
        final data = doc.data();
        final text = (data['text'] ?? data['title'] ?? '')
            .toString()
            .toLowerCase();
        return text.contains(lower);
      })
      .map((doc) {
        final data = doc.data();
        return {'id': doc.id, ...data};
      })
      .toList();

  final plans = plansSnap.docs
      .where((doc) {
        final data = doc.data();
        final title = (data['title'] ?? '').toString().toLowerCase();
        final memo = (data['memo'] ?? '').toString().toLowerCase();
        return title.contains(lower) || memo.contains(lower);
      })
      .map((doc) {
        final data = doc.data();
        return {'id': doc.id, ...data};
      })
      .toList();

  return SearchResults(todos: todos, plans: plans);
}

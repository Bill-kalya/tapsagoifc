import 'package:cloud_firestore/cloud_firestore.dart';

/// All reads and writes to Firestore. Firestore's own offline cache keeps
/// the last data available when the device has no connection.
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Club profile: name, motto, story, values, contacts, social links.
  Stream<DocumentSnapshot<Map<String, dynamic>>> club() => _db.collection('club').doc('info').snapshots();

  // Chat
  Stream<QuerySnapshot<Map<String, dynamic>>> chat() =>
      _db.collection('chat').orderBy('ts').limitToLast(200).snapshots();

  Future<void> sendMessage(String text, String fromUid, String fromEmail) => _db.collection('chat').add({
        'text': text,
        'fromUid': fromUid,
        'fromEmail': fromEmail,
        'ts': FieldValue.serverTimestamp(),
      });

  Future<void> deleteMessage(String id) => _db.collection('chat').doc(id).delete();

  // Players and officials share the same shape; only the label field differs.
  Stream<QuerySnapshot<Map<String, dynamic>>> people(String collection) =>
      _db.collection(collection).orderBy('name').snapshots();

  Future<bool> isRegistered(String collection, String email) async {
    final snap = await _db.collection(collection).where('email', isEqualTo: email).limit(1).get();
    return snap.docs.isNotEmpty;
  }

  Future<void> addPerson(String collection, Map<String, dynamic> data) =>
      _db.collection(collection).add({...data, 'createdAt': FieldValue.serverTimestamp()});

  Future<void> deletePerson(String collection, String id) => _db.collection(collection).doc(id).delete();

  // Fixtures, soonest first.
  Stream<QuerySnapshot<Map<String, dynamic>>> fixtures() => _db.collection('fixtures').orderBy('kickoff').snapshots();

  Future<void> addFixture(Map<String, dynamic> data) => _db.collection('fixtures').add(data);

  Future<void> deleteFixture(String id) => _db.collection('fixtures').doc(id).delete();

  // League table
  Stream<QuerySnapshot<Map<String, dynamic>>> standings() => _db.collection('standings').snapshots();

  Future<void> saveTeam(String? id, Map<String, dynamic> data) =>
      id == null ? _db.collection('standings').add(data) : _db.collection('standings').doc(id).set(data);

  Future<void> deleteTeam(String id) => _db.collection('standings').doc(id).delete();

  // Gallery
  Stream<QuerySnapshot<Map<String, dynamic>>> gallery() =>
      _db.collection('gallery').orderBy('createdAt', descending: true).snapshots();

  Future<void> addPhoto(String url, String caption) => _db.collection('gallery').add({
        'url': url,
        'caption': caption,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> deletePhoto(String id) => _db.collection('gallery').doc(id).delete();
}

/// Sorts league rows by points, then goal difference, then goals scored.
int compareStandings(Map<String, dynamic> a, Map<String, dynamic> b) {
  int n(Map<String, dynamic> m, String k) => (m[k] as num?)?.toInt() ?? 0;
  for (final key in ['points', 'gd', 'gf']) {
    final c = n(b, key).compareTo(n(a, key));
    if (c != 0) return c;
  }
  return (a['team'] ?? '').toString().compareTo((b['team'] ?? '').toString());
}

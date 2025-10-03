import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Chat methods
  Stream<QuerySnapshot> getChatMessages() {
    return _firestore
        .collection('chat')
        .orderBy('ts', descending: false)
        .snapshots();
  }

  Future<void> sendMessage(String text, String fromUid, String fromEmail) {
    return _firestore.collection('chat').add({
      'text': text,
      'fromUid': fromUid,
      'fromEmail': fromEmail,
      'ts': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteMessage(String messageId) {
    return _firestore.collection('chat').doc(messageId).delete();
  }

  // Players methods
  Stream<QuerySnapshot> getPlayers() {
    return _firestore.collection('players').orderBy('position').snapshots();
  }

  Future<bool> isPlayerRegistered(String email) async {
    final snapshot = await _firestore
        .collection('players')
        .where('email', isEqualTo: email)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  Future<void> registerPlayer(Map<String, dynamic> playerData) {
    return _firestore.collection('players').add({
      ...playerData,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deletePlayer(String playerId) {
    return _firestore.collection('players').doc(playerId).delete();
  }

  // Officials methods
  Query getOfficialsQuery() {
    return _firestore.collection('officials').orderBy('role');
  }

  Stream<QuerySnapshot> getOfficials() {
    return getOfficialsQuery().snapshots();
  }

  Future<bool> isOfficialRegistered(String email) async {
    final snapshot = await _firestore
        .collection('officials')
        .where('email', isEqualTo: email)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  Future<void> registerOfficial(Map<String, dynamic> officialData) {
    return _firestore.collection('officials').add({
      ...officialData,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteOfficial(String officialId) {
    return _firestore.collection('officials').doc(officialId).delete();
  }

  // Standings methods
  Query getStandingsQuery() {
    return _firestore.collection('standings');
  }

  Stream<QuerySnapshot> getStandings() {
    return getStandingsQuery().snapshots();
  }

  Future<void> updateStandings(String id, Map<String, dynamic> data) {
    return _firestore.collection('standings').doc(id).set(data);
  }

  Future<void> deleteStanding(String standingId) {
    return _firestore.collection('standings').doc(standingId).delete();
  }

  // Fixtures methods
  Query getFixturesQuery() {
    return _firestore.collection('fixtures');
  }

  Stream<QuerySnapshot> getFixtures() {
    return getFixturesQuery().snapshots();
  }

  Future<void> addFixture(Map<String, dynamic> fixtureData) {
    return _firestore.collection('fixtures').add(fixtureData);
  }

  Future<void> deleteFixture(String fixtureId) {
    return _firestore.collection('fixtures').doc(fixtureId).delete();
  }
}

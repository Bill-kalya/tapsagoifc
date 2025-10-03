import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'cache_service.dart';
import 'connectivity_service.dart';

class OfflineService {
  static Future<QuerySnapshot> getCachedOrLiveQuery(
    String collection, {
    Query? query,
    BuildContext? context,
  }) async {
    final connectivity = context != null
        ? Provider.of<ConnectivityService>(context, listen: false)
        : null;

    final isOnline = connectivity?.isOnline ?? true;

    if (!isOnline) {
      // Try to get cached data
      final cached = await CacheService.getCachedData(collection);
      if (cached != null) {
        // Return mock QuerySnapshot with cached data
        return _createMockQuerySnapshot(cached);
      }
    }

    // Get live data and cache it
    final liveData =
        await (query ?? FirebaseFirestore.instance.collection(collection))
            .get();

    if (isOnline) {
      // Cache the live data
      final data = liveData.docs
          .map((doc) => {
                'id': doc.id,
                'data': doc.data(),
              })
          .toList();
      await CacheService.cacheData(collection, data);
    }

    return liveData;
  }

  static Stream<QuerySnapshot> getCachedOrLiveStream(
    String collection, {
    Query? query,
    BuildContext? context,
  }) {
    if (context != null) {
      final connectivity =
          Provider.of<ConnectivityService>(context, listen: false);
      if (!connectivity.isOnline) {
        // Return cached data as stream
        return _getCachedStream(collection);
      }
    }

    // Return live stream and cache updates
    final stream = (query ?? FirebaseFirestore.instance.collection(collection))
        .snapshots();

    return stream.asyncMap((snapshot) async {
      if (context != null) {
        final connectivity =
            Provider.of<ConnectivityService>(context, listen: false);
        if (connectivity.isOnline) {
          // Cache the updated data
          final data = snapshot.docs
              .map((doc) => {
                    'id': doc.id,
                    'data': doc.data(),
                  })
              .toList();
          await CacheService.cacheData(collection, data);
        }
      }
      return snapshot;
    });
  }

  static Stream<QuerySnapshot> _getCachedStream(String collection) async* {
    final cached = await CacheService.getCachedData(collection);
    if (cached != null) {
      yield _createMockQuerySnapshot(cached);
    } else {
      yield _createMockQuerySnapshot([]);
    }
  }

  static QuerySnapshot _createMockQuerySnapshot(dynamic cachedData) {
    // TODO: Implement proper mock QuerySnapshot for offline mode
    throw UnimplementedError(
        'Mock QuerySnapshot not implemented for offline mode');
  }
}

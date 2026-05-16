import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreLogger {
  /// A central method to log all Firebase requests and responses
  /// acting similarly to a request interceptor.
  static Future<T> logQuery<T>({
    required String action,
    required String collection,
    String? documentId,
    dynamic data,
    required Future<T> Function() query,
  }) async {
    final startTime = DateTime.now();
    
    // 1. Request Log
    developer.log(
      '--------------------------------------------------\n'
      '🚀 FIREBASE REQUEST\n'
      'Action: $action\n'
      'Collection: $collection'
      '${documentId != null ? '\nDocument ID: $documentId' : ''}'
      '${data != null ? '\nData: $data' : ''}\n'
      '--------------------------------------------------',
      name: 'FirestoreInterceptor',
    );
    
    try {
      // 2. Execute Query
      final result = await query();
      
      final duration = DateTime.now().difference(startTime).inMilliseconds;
      
      // 3. Response Log
      String resultLog = 'Success';
      if (result is QuerySnapshot) {
         resultLog = '${result.docs.length} documents fetched';
      } else if (result is DocumentReference) {
         resultLog = 'DocumentReference(id: ${result.id})';
      } else if (result != null) {
         resultLog = result.toString();
      }

      developer.log(
        '--------------------------------------------------\n'
        '✅ FIREBASE RESPONSE (${duration}ms)\n'
        'Action: $action\n'
        'Collection: $collection\n'
        'Result: $resultLog\n'
        '--------------------------------------------------',
        name: 'FirestoreInterceptor',
      );
      
      return result;
    } catch (e, stackTrace) {
      final duration = DateTime.now().difference(startTime).inMilliseconds;
      
      // 4. Error Log
      developer.log(
        '--------------------------------------------------\n'
        '❌ FIREBASE ERROR (${duration}ms)\n'
        'Action: $action\n'
        'Collection: $collection\n'
        'Error: $e\n'
        '--------------------------------------------------',
        name: 'FirestoreInterceptor',
        error: e,
        stackTrace: stackTrace,
      );
      
      rethrow;
    }
  }
}

import 'dart:async';
import 'dart:io';

import 'package:appwrite/appwrite.dart';

/// Identifies whether an exception represents a transient network/connectivity failure.
bool isNetworkException(Object error) {
  if (error is SocketException ||
      error is TimeoutException ||
      error is HttpException) {
    return true;
  }
  if (error is AppwriteException) {
    if (error.code == null || error.code == 0) {
      return true;
    }
    final msg = (error.message ?? '').toLowerCase();
    return msg.contains('socketexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('network is unreachable') ||
        msg.contains('connection refused') ||
        msg.contains('connection reset') ||
        msg.contains('timed out');
  }
  return false;
}

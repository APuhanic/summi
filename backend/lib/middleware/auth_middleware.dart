import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

/// Paths that do not require authentication.
const _publicPaths = <String>['/'];

Middleware authMiddleware() {
  return (handler) {
    return (context) async {
      final request = context.request;

      if (_publicPaths.contains(request.uri.path)) {
        return handler(context);
      }

      final authHeader = request.headers['Authorization'];
      if (authHeader == null || !authHeader.startsWith('Bearer ')) {
        return Response(statusCode: 401, body: 'Missing or invalid token');
      }

      final token = authHeader.substring(7);

      try {
        final jwtSecret = Platform.environment['SUPABASE_JWT_SECRET'];
        if (jwtSecret == null || jwtSecret.isEmpty) {
          return Response(
            statusCode: 500,
            body: 'Server misconfiguration: JWT secret not set',
          );
        }
        final jwt = JWT.verify(token, SecretKey(jwtSecret));
        final payload = jwt.payload as Map<String, dynamic>;
        final userId = payload['sub'] as String?;

        if (userId == null) {
          return Response(statusCode: 401, body: 'Invalid token payload');
        }

        // Provide userId to downstream handlers
        return handler(context.provide<String>(() => userId));
      } catch (_) {
        return Response(statusCode: 401, body: 'Invalid or expired token');
      }
    };
  };
}

import 'dart:io';

import 'package:dart_frog/dart_frog.dart';

Future<Response> onRequest(RequestContext context) async {
  if (context.request.method != HttpMethod.post) {
    return Response(statusCode: HttpStatus.methodNotAllowed);
  }

  // TODO(backend): Implement CSV parsing + categorization.
  return Response.json(
    body: {'message': 'CSV import endpoint — coming soon'},
  );
}

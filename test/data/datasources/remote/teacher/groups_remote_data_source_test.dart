import 'dart:convert';

import 'package:aplicador_evaluador_mobile/core/network/api_exception.dart';
import 'package:aplicador_evaluador_mobile/data/datasources/remote/teacher/groups_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('GroupsRemoteDataSource', () {
    test('parsea lista de grupos (200)', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/v1/teacher/groups');
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 5,
                'materia': 'POO',
                'folio_codigo': 'K3YU',
                'activo': true,
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final ds = GroupsRemoteDataSource(client: client);
      final groups = await ds.fetchGroups();

      expect(groups, hasLength(1));
      expect(groups.single.subject, 'POO');
    });

    test('401 lanza invalidCredentials', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'message': 'No autorizado'}),
          401,
          headers: {'content-type': 'application/json'},
        ),
      );

      final ds = GroupsRemoteDataSource(client: client);

      expect(
        () => ds.fetchGroups(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiFailureType.invalidCredentials,
          ),
        ),
      );
    });
  });
}

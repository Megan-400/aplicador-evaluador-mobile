import 'dart:convert';

import 'package:aplicador_evaluador_mobile/core/network/api_exception.dart';
import 'package:aplicador_evaluador_mobile/data/datasources/remote/teacher/groups_remote_data_source.dart';
import 'package:aplicador_evaluador_mobile/data/repositories/teacher/groups_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const groupJson = {
    'id': 5,
    'materia': 'POO',
    'folio_codigo': 'K3YU',
    'activo': true,
  };

  http.Response response(Object? body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  GroupsRepositoryImpl repository(MockClientHandler handler) {
    final remote = GroupsRemoteDataSource(client: MockClient(handler));
    addTearDown(remote.close);
    return GroupsRepositoryImpl(
      remoteDataSource: remote,
      accessTokenProvider: () async => 'token-docente',
    );
  }

  group('GroupsRemoteDataSource', () {
    test('GET lee fecha inclusiva, nula y ausente, y respeta activo', () async {
      final repo = repository((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/teacher/groups');
        expect(request.headers['Authorization'], 'Bearer token-docente');
        return response({
          'data': [
            {
              ...groupJson,
              'fecha_fin': '2000-02-29',
              'fecha_fin_minima': '2000-02-29',
            },
            {...groupJson, 'id': 6, 'activo': false, 'fecha_fin': '2024-01-01'},
            {
              ...groupJson,
              'id': 7,
              'fecha_fin': null,
              'fecha_fin_minima': '2028-03-01',
            },
            {...groupJson, 'id': 8},
          ],
        });
      });

      final groups = await repo.getGroups();
      expect(groups.map((g) => g.endDate), [
        DateTime.utc(2000, 2, 29),
        DateTime.utc(2024, 1, 1),
        null,
        null,
      ]);
      expect(groups.map((g) => g.isActive), [true, false, true, true]);
      expect(groups.map((g) => g.minimumEndDate), [
        DateTime.utc(2000, 2, 29),
        null,
        DateTime.utc(2028, 3, 1),
        null,
      ]);
      expect(groups.first.subject, 'POO');
    });

    for (final date in [
      DateTime.utc(2028, 2, 29, 0, 1),
      DateTime(2028, 2, 29, 23, 59),
    ]) {
      test(
        'PATCH envía el día de calendario de $date y usa el grupo devuelto',
        () async {
          final repo = repository((request) async {
            expect(request.method, 'PATCH');
            expect(request.url.path, '/api/v1/teacher/groups/5/vigencia');
            expect(request.headers['Authorization'], 'Bearer token-docente');
            expect(request.headers['Accept'], 'application/json');
            expect(
              request.headers['Content-Type'],
              startsWith('application/json'),
            );
            expect(jsonDecode(request.body), {'fecha_fin': '2028-02-29'});
            return response({
              'data': {
                ...groupJson,
                'materia': 'Cálculo',
                'folio_codigo': 'NUEVO',
                'activo': false,
                'fecha_fin': '2028-02-29',
                'fecha_fin_minima': '2028-03-01',
              },
            });
          });

          final actual = await repo.updateEndDate(5, date);
          expect(actual.id, 5);
          expect(actual.subject, 'Cálculo');
          expect(actual.folio, 'NUEVO');
          expect(actual.isActive, isFalse);
          expect(actual.endDate, DateTime.utc(2028, 2, 29));
          expect(actual.minimumEndDate, DateTime.utc(2028, 3, 1));
        },
      );
    }

    test('PATCH quita la fecha con null explícito', () async {
      final repo = repository((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, '/api/v1/teacher/groups/5/vigencia');
        expect(jsonDecode(request.body), {'fecha_fin': null});
        return response({
          'data': {...groupJson, 'fecha_fin': null},
        });
      });
      final actual = await repo.updateEndDate(5, null);
      expect(actual.endDate, isNull);
      expect(actual.isActive, isTrue);
    });

    test('GET conserva la consulta de alumnos por grupo', () async {
      final repo = repository((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/teacher/groups/6/students');
        expect(request.headers['Authorization'], 'Bearer token-docente');
        return response({
          'data': [
            {'id': 12, 'nombre': 'Ana López'},
          ],
        });
      });
      final alumnos = await repo.getStudents(6);
      expect(alumnos.single.name, 'Ana López');
    });

    test('PATCH transmite el mensaje de validación del servicio', () async {
      final repo = repository(
        (_) async => response({'message': 'Fecha fuera del periodo.'}, 422),
      );
      await expectLater(
        repo.updateEndDate(5, null),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'tipo', ApiFailureType.validation)
              .having((e) => e.statusCode, 'estado', 422)
              .having((e) => e.message, 'mensaje', 'Fecha fuera del periodo.'),
        ),
      );
    });

    test(
      'PATCH informa de un servicio antiguo que responde sin JSON',
      () async {
        final repo = repository((_) async => http.Response('Not Found', 404));
        await expectLater(
          repo.updateEndDate(5, null),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'estado', 404)
                .having(
                  (e) => e.message,
                  'mensaje',
                  contains('actualizar la vigencia'),
                ),
          ),
        );
      },
    );

    test('PATCH comunica errores de conexión', () async {
      final repo = repository(
        (_) async => throw http.ClientException('Sin red'),
      );
      await expectLater(
        repo.updateEndDate(5, null),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'tipo',
            ApiFailureType.connection,
          ),
        ),
      );
    });

    test(
      'PATCH rechaza otro grupo, fechas imposibles y marcas de tiempo',
      () async {
        for (final data in [
          {...groupJson, 'id': 6},
          {...groupJson, 'fecha_fin': '2027-02-29'},
          {...groupJson, 'fecha_fin': '2028-02-29T00:00:00Z'},
          {...groupJson, 'fecha_fin_minima': '2028-04-31'},
        ]) {
          final repo = repository((_) async => response({'data': data}));
          await expectLater(
            repo.updateEndDate(5, null),
            throwsA(
              isA<ApiException>().having(
                (e) => e.type,
                'tipo',
                ApiFailureType.invalidResponse,
              ),
            ),
          );
        }
      },
    );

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

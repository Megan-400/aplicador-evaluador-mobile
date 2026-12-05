import 'package:aplicador_evaluador_mobile/data/models/teacher/group_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GroupModel', () {
    test('parsea un grupo activo desde JSON', () {
      final model = GroupModel.fromJson({
        'id': 5,
        'materia': 'Programación Orientada a Objetos',
        'folio_codigo': 'K3YUTVREEZEEUJMK',
        'activo': true,
      });

      expect(model.id, 5);
      expect(model.subject, 'Programación Orientada a Objetos');
      expect(model.folio, 'K3YUTVREEZEEUJMK');
      expect(model.isActive, isTrue);
    });

    test('interpreta activo como 1 o string "t"', () {
      expect(
        GroupModel.fromJson({
          'id': 1,
          'materia': 'M',
          'folio_codigo': 'F',
          'activo': 1,
        }).isActive,
        isTrue,
      );

      expect(
        GroupModel.fromJson({
          'id': 1,
          'materia': 'M',
          'folio_codigo': 'F',
          'activo': 't',
        }).isActive,
        isTrue,
      );
    });

    test('interpreta activo como false', () {
      expect(
        GroupModel.fromJson({
          'id': 1,
          'materia': 'M',
          'folio_codigo': 'F',
          'activo': false,
        }).isActive,
        isFalse,
      );
    });
  });
}

import 'package:aplicador_evaluador_mobile/presentation/screens/student/groups/join/join_group_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('JoinGroupCode', () {
    test('normaliza eliminando espacios y aplicando mayúsculas', () {
      expect(JoinGroupCode.normalize(' ab c123 '), 'ABC123');
    });

    test('rechaza cadena vacía', () {
      expect(JoinGroupCode.validate(''), 'Ingresa el código del grupo.');
      expect(JoinGroupCode.isValid(''), isFalse);
    });

    test('acepta códigos de 1 a 16 caracteres', () {
      expect(JoinGroupCode.validate('A'), isNull);
      expect(JoinGroupCode.validate('ABC12'), isNull); // antes fallaba
      expect(JoinGroupCode.validate('ABCDEFGHIJKLMNOP'), isNull);
      expect(JoinGroupCode.isValid('ABC123'), isTrue);
    });

    test('rechaza más de 16 caracteres', () {
      expect(JoinGroupCode.validate('ABCDEFGHIJKLMNOPQ'), isNotNull);
    });

    test('rechaza caracteres no alfanuméricos', () {
      expect(JoinGroupCode.validate('ABC12-'), isNotNull);
      expect(JoinGroupCode.validate('ABC 12!'), isNotNull);
    });
  });
}

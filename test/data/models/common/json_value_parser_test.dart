import 'package:aplicador_evaluador_mobile/data/models/common/json_value_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('JsonValueParser.requiredBool', () {
    test('acepta booleanos reales', () {
      expect(JsonValueParser.requiredBool(true, field: 'campo'), isTrue);

      expect(JsonValueParser.requiredBool(false, field: 'campo'), isFalse);
    });

    test('acepta enteros cero y uno', () {
      expect(JsonValueParser.requiredBool(1, field: 'campo'), isTrue);

      expect(JsonValueParser.requiredBool(0, field: 'campo'), isFalse);
    });

    test('acepta representaciones de texto', () {
      const trueValues = ['true', 'TRUE', '1', 't', 'sí', 'verdadero'];

      const falseValues = ['false', 'FALSE', '0', 'f', 'no', 'falso'];

      for (final value in trueValues) {
        expect(JsonValueParser.requiredBool(value, field: 'campo'), isTrue);
      }

      for (final value in falseValues) {
        expect(JsonValueParser.requiredBool(value, field: 'campo'), isFalse);
      }
    });

    test('el error incluye valor y tipo', () {
      expect(
        () => JsonValueParser.requiredBool(
          'desconocido',
          field: 'control_por_pregunta',
        ),
        throwsA(
          isA<FormatException>()
              .having(
                (error) => error.message,
                'message',
                contains('control_por_pregunta'),
              )
              .having(
                (error) => error.message,
                'message',
                contains('desconocido'),
              )
              .having((error) => error.message, 'message', contains('String')),
        ),
      );
    });

    test('rechaza null', () {
      expect(
        () => JsonValueParser.requiredBool(null, field: 'control_por_pregunta'),
        throwsFormatException,
      );
    });
  });
}

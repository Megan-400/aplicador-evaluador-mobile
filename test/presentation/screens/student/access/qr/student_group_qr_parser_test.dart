import 'package:aplicador_evaluador_mobile/presentation/screens/student/access/qr/student_group_qr_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StudentGroupQrParser', () {
    test('acepta un folio directo', () {
      final result = StudentGroupQrParser.parse('GRUPO1');

      expect(result.groupFolio, 'GRUPO1');
    });

    test('normaliza un folio directo', () {
      final result = StudentGroupQrParser.parse('  grupo1  ');

      expect(result.groupFolio, 'GRUPO1');
    });

    test('extrae el folio desde una URL', () {
      final result = StudentGroupQrParser.parse(
        'https://bigbitbyte-staging-api.'
        'onrender.com/alumno/ingreso'
        '?folio=GRUPO1',
      );

      expect(result.groupFolio, 'GRUPO1');
    });

    test('normaliza el folio extraído de una URL', () {
      final result = StudentGroupQrParser.parse(
        'https://bigbitbyte-staging-api.'
        'onrender.com/alumno/ingreso'
        '?folio=grupo1',
      );

      expect(result.groupFolio, 'GRUPO1');
    });

    test('acepta parámetros adicionales', () {
      final result = StudentGroupQrParser.parse(
        'https://bigbitbyte-staging-api.'
        'onrender.com/alumno/ingreso'
        '?origen=qr&folio=GRUPO1',
      );

      expect(result.groupFolio, 'GRUPO1');
    });

    test('rechaza un QR vacío', () {
      expect(
        () => StudentGroupQrParser.parse('   '),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('vacío'),
          ),
        ),
      );
    });

    test('rechaza una URL sin folio', () {
      expect(
        () => StudentGroupQrParser.parse(
          'https://bigbitbyte-staging-api.'
          'onrender.com/alumno/ingreso',
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('folio'),
          ),
        ),
      );
    });

    test('rechaza un protocolo no compatible', () {
      expect(
        () => StudentGroupQrParser.parse('javascript:alert(1)'),
        throwsA(isA<FormatException>()),
      );
    });

    test('rechaza caracteres inválidos', () {
      expect(
        () => StudentGroupQrParser.parse('GRUPO-1'),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('folio válido'),
          ),
        ),
      );
    });

    test('rechaza un folio demasiado corto', () {
      expect(
        () => StudentGroupQrParser.parse('ABC'),
        throwsA(isA<FormatException>()),
      );
    });

    test('rechaza un folio mayor a 20 caracteres', () {
      expect(
        () => StudentGroupQrParser.parse('A' * 21),
        throwsA(isA<FormatException>()),
      );
    });

    test('rechaza una URL cuyo folio es inválido', () {
      expect(
        () => StudentGroupQrParser.parse(
          'https://bigbitbyte-staging-api.'
          'onrender.com/alumno/ingreso'
          '?folio=GRUPO-1',
        ),
        throwsA(isA<FormatException>()),
      );
    });
  });
}

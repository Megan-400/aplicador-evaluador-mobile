import '../../../domain/entities/questions/student_question_time.dart';
import '../common/json_value_parser.dart';

abstract final class StudentQuestionTimeModel {
  static StudentQuestionTime fromJson(Map<String, dynamic> json) {
    final data = json['data'];

    final source = data is Map ? Map<String, dynamic>.from(data) : json;

    return StudentQuestionTime(
      attemptId: _requiredPositiveInt(
        source['intento_id'],
        field: 'intento_id',
      ),
      attemptStatus: _requiredString(
        source['estado'],
        field: 'estado',
      ).toLowerCase(),
      controlledPerQuestion: JsonValueParser.requiredBool(
        source['control_por_pregunta'],
        field: 'control_por_pregunta',
      ),
      serverNow: _requiredDateTime(
        source['servidor_ahora'],
        field: 'servidor_ahora',
      ),
      attemptDeadline: _requiredDateTime(
        source['fecha_limite'],
        field: 'fecha_limite',
      ),
      questionId: _nullablePositiveInt(
        source['examen_pregunta_id'],
        field: 'examen_pregunta_id',
      ),
      firstAccessAt: _nullableDateTime(
        source['primer_acceso'],
        field: 'primer_acceso',
      ),
      questionDeadline: _nullableDateTime(
        source['pregunta_fecha_limite'],
        field: 'pregunta_fecha_limite',
      ),
      canAnswer: JsonValueParser.requiredBool(
        source['puede_responder'],
        field: 'puede_responder',
      ),
    );
  }

  static int _requiredPositiveInt(Object? value, {required String field}) {
    final result = _parseInt(value);

    if (result == null || result <= 0) {
      throw FormatException('El campo $field no es válido.');
    }

    return result;
  }

  static int? _nullablePositiveInt(Object? value, {required String field}) {
    if (value == null) {
      return null;
    }

    return _requiredPositiveInt(value, field: field);
  }

  static int? _parseInt(Object? value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value?.toString() ?? '');
  }

  static String _requiredString(Object? value, {required String field}) {
    final result = value?.toString().trim() ?? '';

    if (result.isEmpty) {
      throw FormatException('El campo $field está vacío.');
    }

    return result;
  }

  static DateTime _requiredDateTime(Object? value, {required String field}) {
    final text = value?.toString().trim() ?? '';
    final result = DateTime.tryParse(text);

    if (result == null) {
      throw FormatException('El campo $field contiene una fecha inválida.');
    }

    return result;
  }

  static DateTime? _nullableDateTime(Object? value, {required String field}) {
    if (value == null) {
      return null;
    }

    return _requiredDateTime(value, field: field);
  }
}

import '../../../domain/entities/questions/student_exam_question_descriptors.dart';
import '../../../domain/entities/questions/student_question_descriptor.dart';
import '../../../domain/entities/questions/student_question_type.dart';
import '../common/json_value_parser.dart';

abstract final class StudentExamQuestionDescriptorsModel {
  static StudentExamQuestionDescriptors fromJson(Map<String, dynamic> json) {
    final data = json['data'];

    if (data is! Map) {
      throw const FormatException(
        'La respuesta no contiene los datos '
        'de las preguntas.',
      );
    }

    final source = Map<String, dynamic>.from(data);

    final timeValue = source['tiempo'];

    if (timeValue is! Map) {
      throw const FormatException(
        'La respuesta no contiene el estado '
        'temporal del intento.',
      );
    }

    final time = Map<String, dynamic>.from(timeValue);

    final questionsValue = source['preguntas'];

    if (questionsValue is! List) {
      throw const FormatException(
        'La respuesta no contiene una lista '
        'de preguntas válida.',
      );
    }

    final descriptors = <StudentQuestionDescriptor>[];

    for (var index = 0; index < questionsValue.length; index++) {
      final value = questionsValue[index];

      if (value is! Map) {
        throw const FormatException(
          'Una pregunta no tiene un formato '
          'válido.',
        );
      }

      descriptors.add(
        _descriptor(
          Map<String, dynamic>.from(value),
          fallbackPosition: index + 1,
        ),
      );
    }

    return StudentExamQuestionDescriptors(
      examName: _requiredString(source['nombre'], field: 'nombre'),
      controlledPerQuestion: JsonValueParser.requiredBool(
        time['control_por_pregunta'],
        field: 'tiempo.control_por_pregunta',
      ),
      requiresOpeningQuestion: JsonValueParser.requiredBool(
        source['requiere_abrir_pregunta'],
        field: 'requiere_abrir_pregunta',
      ),
      contractVersion: _requiredPositiveInt(
        source['version_contrato'],
        field: 'version_contrato',
      ),
      questions: List<StudentQuestionDescriptor>.unmodifiable(descriptors),
      savedAnswers: _savedAnswers(source['respuestas']),
    );
  }

  static StudentQuestionDescriptor _descriptor(
    Map<String, dynamic> json, {
    required int fallbackPosition,
  }) {
    return StudentQuestionDescriptor(
      id: _requiredPositiveInt(
        json['examen_pregunta_id'],
        field: 'examen_pregunta_id',
      ),
      sectionId: _requiredPositiveInt(
        json['apartado_id'],
        field: 'apartado_id',
      ),
      position: fallbackPosition,
      type: _questionType(_requiredString(json['tipo'], field: 'tipo')),
      timeSeconds: _requiredNonNegativeInt(
        json['tiempo_segundos'],
        field: 'tiempo_segundos',
      ),
      hasSavedAnswer: false,
    );
  }

  static StudentQuestionType _questionType(String value) {
    return switch (value.trim().toLowerCase()) {
      'abierta' => StudentQuestionType.open,
      'opcion_multiple' ||
      'opción_múltiple' ||
      'opcion multiple' => StudentQuestionType.multipleChoice,
      'relacion_columnas' ||
      'relación_columnas' ||
      'relacion de columnas' => StudentQuestionType.matching,
      'programacion' || 'programación' => StudentQuestionType.programming,
      _ => throw FormatException('Tipo de pregunta desconocido: $value'),
    };
  }

  static int _requiredPositiveInt(Object? value, {required String field}) {
    final result = int.tryParse(value?.toString() ?? '');

    if (result == null || result <= 0) {
      throw FormatException('El campo $field no es válido.');
    }

    return result;
  }

  static int _requiredNonNegativeInt(Object? value, {required String field}) {
    final result = int.tryParse(value?.toString() ?? '');

    if (result == null || result < 0) {
      throw FormatException('El campo $field no es válido.');
    }

    return result;
  }

  static String _requiredString(Object? value, {required String field}) {
    final result = value?.toString().trim() ?? '';

    if (result.isEmpty) {
      throw FormatException('El campo $field está vacío.');
    }

    return result;
  }

  static Map<int, String> _savedAnswers(Object? value) {
    if (value == null) {
      return const <int, String>{};
    }

    if (value is! Map) {
      throw const FormatException(
        'Las respuestas guardadas no tienen '
        'un formato válido.',
      );
    }

    final result = <int, String>{};

    for (final entry in value.entries) {
      final questionId = int.tryParse(entry.key.toString());

      if (questionId == null || questionId <= 0) {
        throw const FormatException(
          'Una respuesta guardada tiene un '
          'identificador inválido.',
        );
      }

      final answer = entry.value?.toString();

      if (answer != null) {
        result[questionId] = answer;
      }
    }

    return Map<int, String>.unmodifiable(result);
  }
}

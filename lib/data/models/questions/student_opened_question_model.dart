import '../../../domain/entities/questions/student_exam_question.dart';
import '../../../domain/entities/questions/student_matching_pair.dart';
import '../../../domain/entities/questions/student_opened_question.dart';
import '../../../domain/entities/questions/student_question_option.dart';
import '../../../domain/entities/questions/student_question_type.dart';
import '../../../domain/entities/questions/student_matching_columns.dart';
import 'student_question_time_model.dart';

abstract final class StudentOpenedQuestionModel {
  static StudentOpenedQuestion fromJson(Map<String, dynamic> json) {
    final data = json['data'];

    final source = data is Map ? Map<String, dynamic>.from(data) : json;

    final questionValue = source['pregunta'];

    if (questionValue is! Map) {
      throw const FormatException(
        'La respuesta no contiene la pregunta abierta.',
      );
    }

    final questionMap = Map<String, dynamic>.from(questionValue);

    final time = StudentQuestionTimeModel.fromJson(source);

    final question = _question(questionMap);

    if (time.questionId != question.id) {
      throw const FormatException(
        'El estado temporal no corresponde a la pregunta.',
      );
    }

    final savedAnswerValue =
        source['respuesta_guardada'] ?? questionMap['respuesta_guardada'];

    final savedAnswer = savedAnswerValue?.toString();

    return StudentOpenedQuestion(
      question: question,
      time: time,
      savedAnswer: savedAnswer == null || savedAnswer.isEmpty
          ? null
          : savedAnswer,
    );
  }

  static StudentExamQuestion _question(Map<String, dynamic> json) {
    final type = _questionType(
      _requiredString(json['tipo'], field: 'pregunta.tipo'),
    );

    return StudentExamQuestion(
      id: _requiredPositiveInt(
        json['examen_pregunta_id'],
        field: 'pregunta.examen_pregunta_id',
      ),
      sectionId: _requiredPositiveInt(
        json['apartado_id'] ?? json['examen_apartado_id'] ?? json['seccion_id'],
        field: 'pregunta.apartado_id',
      ),
      type: type,
      prompt: _requiredString(json['enunciado'], field: 'pregunta.enunciado'),
      timeSeconds: _requiredNonNegativeInt(
        json['tiempo_segundos'],
        field: 'pregunta.tiempo_segundos',
      ),
      options: type == StudentQuestionType.multipleChoice
          ? _options(json['opciones'])
          : const [],
      matchingPairs: type == StudentQuestionType.matching
          ? _legacyMatchingPairs(json['pares'] ?? json['relaciones'])
          : const [],
      matchingColumns: type == StudentQuestionType.matching
          ? _matchingColumns(json['opciones'])
          : null,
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

  static List<StudentQuestionOption> _options(Object? value) {
    if (value is Map) {
      return List<StudentQuestionOption>.unmodifiable(
        value.entries.map((entry) {
          return StudentQuestionOption(
            value: entry.key.toString(),
            label: _requiredString(entry.value, field: 'etiqueta de opción'),
          );
        }),
      );
    }

    if (value is List && value.isNotEmpty) {
      return List<StudentQuestionOption>.unmodifiable(
        value.asMap().entries.map((entry) {
          final option = entry.value;

          if (option is Map) {
            final map = Map<String, dynamic>.from(option);

            return StudentQuestionOption(
              value: _requiredString(
                map['valor'] ??
                    map['value'] ??
                    String.fromCharCode(65 + entry.key),
                field: 'valor de opción',
              ),
              label: _requiredString(
                map['etiqueta'] ?? map['label'] ?? map['texto'],
                field: 'etiqueta de opción',
              ),
            );
          }

          return StudentQuestionOption(
            value: String.fromCharCode(65 + entry.key),
            label: _requiredString(option, field: 'etiqueta de opción'),
          );
        }),
      );
    }

    throw const FormatException('La pregunta no contiene opciones válidas.');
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

  static List<StudentMatchingPair> _legacyMatchingPairs(Object? value) {
    if (value == null) {
      return const <StudentMatchingPair>[];
    }

    if (value is! List || value.isEmpty) {
      throw const FormatException(
        'La relación de columnas contiene '
        'pares heredados inválidos.',
      );
    }

    return List<StudentMatchingPair>.unmodifiable(
      value.map((item) {
        if (item is! Map) {
          throw const FormatException('Un par de relación no es válido.');
        }

        final map = Map<String, dynamic>.from(item);

        return StudentMatchingPair(
          left: _requiredString(map['izquierda'], field: 'izquierda'),
          right: _requiredString(map['derecha'], field: 'derecha'),
        );
      }),
    );
  }

  static StudentMatchingColumns _matchingColumns(Object? value) {
    if (value is! Map) {
      throw const FormatException(
        'La relación de columnas no contiene '
        'opciones válidas.',
      );
    }

    final map = Map<String, dynamic>.from(value);

    final leftValue = map['izquierda'];
    final rightValue = map['derecha'];

    if (leftValue is! List ||
        rightValue is! List ||
        leftValue.isEmpty ||
        rightValue.isEmpty) {
      throw const FormatException(
        'La relación de columnas debe contener '
        'elementos en ambas columnas.',
      );
    }

    final leftItems = leftValue
        .map(
          (item) =>
              _requiredString(item, field: 'elemento de la columna izquierda'),
        )
        .toList(growable: false);

    final rightOptions = rightValue
        .map(
          (item) =>
              _requiredString(item, field: 'opción de la columna derecha'),
        )
        .toList(growable: false);

    if (leftItems.toSet().length != leftItems.length) {
      throw const FormatException(
        'La columna izquierda contiene '
        'elementos duplicados.',
      );
    }

    if (rightOptions.toSet().length != rightOptions.length) {
      throw const FormatException(
        'La columna derecha contiene '
        'opciones duplicadas.',
      );
    }

    return StudentMatchingColumns(
      leftItems: List<String>.unmodifiable(leftItems),
      rightOptions: List<String>.unmodifiable(rightOptions),
    );
  }
}

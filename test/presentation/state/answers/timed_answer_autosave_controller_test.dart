import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:aplicador_evaluador_mobile/presentation/state/answers/timed_answer_autosave_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TimedAnswerAutosaveController', () {
    test('guarda una respuesta objetiva inmediatamente', () {
      fakeAsync((async) {
        final calls = <int>[];

        final controller = TimedAnswerAutosaveController(
          saveAnswer: ({required sessionToken, required questionId}) async {
            calls.add(questionId);
            return true;
          },
        );

        controller.schedule(
          sessionToken: 'token-sintetico',
          questionId: 25,
          immediate: true,
        );

        expect(calls, isEmpty);

        async.flushMicrotasks();
        async.elapse(Duration.zero);
        async.flushMicrotasks();

        expect(calls, [25]);

        controller.dispose();
      });
    });

    test('aplica debounce a una respuesta de texto', () {
      fakeAsync((async) {
        final calls = <int>[];

        final controller = TimedAnswerAutosaveController(
          debounceDuration: const Duration(milliseconds: 500),
          saveAnswer: ({required sessionToken, required questionId}) async {
            calls.add(questionId);
            return true;
          },
        );

        controller.schedule(sessionToken: 'token-sintetico', questionId: 25);

        async.elapse(const Duration(milliseconds: 400));

        expect(calls, isEmpty);

        controller.schedule(sessionToken: 'token-sintetico', questionId: 25);

        async.elapse(const Duration(milliseconds: 400));

        expect(calls, isEmpty);

        async.elapse(const Duration(milliseconds: 100));

        async.flushMicrotasks();

        expect(calls, [25]);

        controller.dispose();
      });
    });

    test('flush guarda sin esperar el debounce', () async {
      var callCount = 0;

      final controller = TimedAnswerAutosaveController(
        debounceDuration: const Duration(seconds: 10),
        saveAnswer: ({required sessionToken, required questionId}) async {
          callCount++;
          return true;
        },
      );

      controller.schedule(sessionToken: 'token-sintetico', questionId: 25);

      final result = await controller.flush(
        sessionToken: 'token-sintetico',
        questionId: 25,
      );

      expect(result, isTrue);
      expect(callCount, 1);

      controller.dispose();
    });

    test('expire cancela el guardado pendiente', () {
      fakeAsync((async) {
        var callCount = 0;

        final controller = TimedAnswerAutosaveController(
          debounceDuration: const Duration(milliseconds: 500),
          saveAnswer: ({required sessionToken, required questionId}) async {
            callCount++;
            return true;
          },
        );

        controller.schedule(sessionToken: 'token-sintetico', questionId: 25);

        controller.expire(25);

        async.elapse(const Duration(seconds: 1));

        async.flushMicrotasks();

        expect(callCount, 0);
        expect(controller.isBlocked(25), isTrue);

        controller.dispose();
      });
    });

    test('una pregunta vencida no programa guardados', () {
      fakeAsync((async) {
        var callCount = 0;

        final controller = TimedAnswerAutosaveController(
          saveAnswer: ({required sessionToken, required questionId}) async {
            callCount++;
            return true;
          },
        );

        controller.expire(25);

        controller.schedule(
          sessionToken: 'token-sintetico',
          questionId: 25,
          immediate: true,
        );

        async.elapse(const Duration(seconds: 1));

        async.flushMicrotasks();

        expect(callCount, 0);

        controller.dispose();
      });
    });

    test('activate permite volver a guardar con un plazo válido', () {
      fakeAsync((async) {
        var callCount = 0;

        final controller = TimedAnswerAutosaveController(
          saveAnswer: ({required sessionToken, required questionId}) async {
            callCount++;
            return true;
          },
        );

        controller.expire(25);
        controller.activate(25);

        controller.schedule(
          sessionToken: 'token-sintetico',
          questionId: 25,
          immediate: true,
        );

        async.flushMicrotasks();
        async.elapse(Duration.zero);
        async.flushMicrotasks();

        expect(callCount, 1);

        controller.dispose();
      });
    });

    test('evita dos solicitudes simultáneas', () async {
      final completer = Completer<bool>();
      var callCount = 0;

      final controller = TimedAnswerAutosaveController(
        retryDelay: Duration.zero,
        saveAnswer: ({required sessionToken, required questionId}) {
          callCount++;
          return completer.future;
        },
      );

      final firstSave = controller.flush(
        sessionToken: 'token-sintetico',
        questionId: 25,
      );

      final secondResult = await controller.flush(
        sessionToken: 'token-sintetico',
        questionId: 25,
      );

      expect(secondResult, isFalse);
      expect(callCount, 1);

      completer.complete(true);

      expect(await firstSave, isTrue);

      controller.dispose();
    });

    test('ignora tokens vacíos e identificadores inválidos', () {
      fakeAsync((async) {
        var callCount = 0;

        final controller = TimedAnswerAutosaveController(
          saveAnswer: ({required sessionToken, required questionId}) async {
            callCount++;
            return true;
          },
        );

        controller.schedule(sessionToken: '', questionId: 25, immediate: true);

        controller.schedule(
          sessionToken: 'token',
          questionId: 0,
          immediate: true,
        );

        async.elapse(const Duration(seconds: 1));

        async.flushMicrotasks();

        expect(callCount, 0);

        controller.dispose();
      });
    });

    test('reset cancela todos los guardados pendientes', () {
      fakeAsync((async) {
        var callCount = 0;

        final controller = TimedAnswerAutosaveController(
          saveAnswer: ({required sessionToken, required questionId}) async {
            callCount++;
            return true;
          },
        );

        controller.schedule(sessionToken: 'token', questionId: 25);

        controller.schedule(sessionToken: 'token', questionId: 26);

        controller.reset();

        async.elapse(const Duration(seconds: 1));

        async.flushMicrotasks();

        expect(callCount, 0);
        expect(controller.isPending(25), isFalse);
        expect(controller.isPending(26), isFalse);

        controller.dispose();
      });
    });
  });
}

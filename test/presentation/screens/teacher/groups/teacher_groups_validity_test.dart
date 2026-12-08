import 'dart:async';

import 'package:aplicador_evaluador_mobile/core/network/api_exception.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/group.dart';
import 'package:aplicador_evaluador_mobile/domain/entities/teacher/student.dart';
import 'package:aplicador_evaluador_mobile/domain/repositories/teacher/groups_repository.dart';
import 'package:aplicador_evaluador_mobile/presentation/screens/teacher/groups/teacher_groups_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Group _fisica({
  DateTime? fecha,
  DateTime? minima,
  bool activo = true,
  String folio = 'FIS-5',
}) => Group(
  id: 5,
  subject: 'Física',
  folio: folio,
  isActive: activo,
  endDate: fecha,
  minimumEndDate: minima,
);

class _Grupos implements GroupsRepository {
  _Grupos(this.grupos);

  final List<Group> grupos;
  final cambios = <(int, DateTime?)>[];
  final consultasAlumnos = <int>[];
  Future<List<Group>>? recarga;
  Future<Group>? respuesta;

  @override
  Future<List<Group>> getGroups() => recarga ?? Future.value(grupos);

  @override
  Future<List<Student>> getStudents(int groupId) async {
    consultasAlumnos.add(groupId);
    return const [Student(id: 1, name: 'Ana López', joinedAt: null)];
  }

  @override
  Future<Group> updateEndDate(int groupId, DateTime? endDate) {
    cambios.add((groupId, endDate));
    final grupo = grupos.singleWhere((g) => g.id == groupId);
    return respuesta ??
        Future.value(_fisica(fecha: endDate, minima: grupo.minimumEndDate));
  }
}

Future<void> _mostrarLista(WidgetTester tester, _Grupos repo) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    MaterialApp(home: TeacherGroupsScreen(repository: repo)),
  );
  await tester.pumpAndSettle();
}

Future<void> _tocar(WidgetTester tester, String texto) async {
  await tester.tap(find.text(texto));
  await tester.pumpAndSettle();
}

Future<void> _volver(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
}

Future<void> _escribirFecha(WidgetTester tester) async {
  final calendario = tester.element(find.byType(CalendarDatePicker));
  final textos = MaterialLocalizations.of(calendario);
  await tester.tap(find.byTooltip(textos.inputDateModeButtonLabel));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('permite consultar el histórico y copiar solo el folio activo', (
    tester,
  ) async {
    final repo = _Grupos([
      _fisica(),
      Group(
        id: 9,
        subject: 'Álgebra',
        folio: 'ALG-9',
        isActive: false,
        endDate: DateTime.utc(2024, 2, 29),
      ),
    ]);
    final copiados = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copiados.add(call.arguments['text'] as String);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await _mostrarLista(tester, repo);
    expect(find.text('Sin fecha de fin'), findsOneWidget);
    expect(find.text('Activo'), findsOneWidget);
    expect(find.text('Histórico'), findsOneWidget);
    expect(find.text('Último día de vigencia: 29/02/2024'), findsOneWidget);
    expect(find.byTooltip('Copiar folio'), findsOneWidget);
    await tester.tap(find.byTooltip('Copiar folio'));
    await tester.pump();
    expect(copiados, ['FIS-5']);

    await _tocar(tester, 'Álgebra');
    expect(repo.consultasAlumnos, [9]);
    expect(find.text('Histórico'), findsOneWidget);
    expect(find.text('ALG-9'), findsOneWidget);
    expect(find.text('Último día de vigencia: 29/02/2024'), findsOneWidget);
    expect(find.text('Ana López'), findsOneWidget);
    expect(find.byTooltip('Copiar folio'), findsNothing);
    expect(find.textContaining('fecha de fin'), findsNothing);
  });

  testWidgets(
    'fija, cancela, cambia y quita la fecha desde el detalle y actualiza la lista',
    (tester) async {
      final repo = _Grupos([_fisica(minima: DateTime.utc(2028, 2, 1))]);
      await _mostrarLista(tester, repo);
      await _tocar(tester, 'Física');
      expect(find.text('Quitar fecha de fin'), findsNothing);
      await _tocar(tester, 'Fijar fecha de fin');
      final calendario = tester.element(find.byType(CalendarDatePicker));
      expect(Localizations.localeOf(calendario).languageCode, 'es');
      expect(
        tester
            .widget<CalendarDatePicker>(find.byType(CalendarDatePicker))
            .initialDate,
        DateTime(2028, 2, 1),
      );
      await _escribirFecha(tester);
      await tester.enterText(find.byType(TextField), '29/02/2028');
      await _tocar(tester, 'Guardar');
      expect(repo.cambios, [(5, DateTime(2028, 2, 29))]);
      expect(find.text('Último día de vigencia: 29/02/2028'), findsOneWidget);
      await _volver(tester);
      expect(find.text('Último día de vigencia: 29/02/2028'), findsOneWidget);

      await _tocar(tester, 'Física');
      await _tocar(tester, 'Cambiar fecha de fin');
      final selector = tester.widget<CalendarDatePicker>(
        find.byType(CalendarDatePicker),
      );
      expect(selector.initialDate, DateTime(2028, 2, 29));
      await _tocar(tester, '14');
      await _tocar(tester, 'Cancelar');
      expect(repo.cambios, hasLength(1));
      expect(find.text('Último día de vigencia: 29/02/2028'), findsOneWidget);

      await _tocar(tester, 'Cambiar fecha de fin');
      await _tocar(tester, '12');
      await _tocar(tester, 'Guardar');
      expect(repo.cambios.last, (5, DateTime(2028, 2, 12)));
      await _volver(tester);
      expect(find.text('Último día de vigencia: 12/02/2028'), findsOneWidget);

      await _tocar(tester, 'Física');
      repo.respuesta = Future.value(_fisica(minima: DateTime.utc(2028, 3, 1)));
      await _tocar(tester, 'Quitar fecha de fin');
      expect(repo.cambios, [
        (5, DateTime(2028, 2, 29)),
        (5, DateTime(2028, 2, 12)),
        (5, null),
      ]);
      expect(find.text('Sin fecha de fin'), findsOneWidget);
      expect(find.text('Fijar fecha de fin'), findsOneWidget);
      await _volver(tester);
      expect(find.text('Sin fecha de fin'), findsOneWidget);
      expect(find.byTooltip('Copiar folio'), findsOneWidget);
      await _tocar(tester, 'Física');
      await _tocar(tester, 'Fijar fecha de fin');
      final actualizado = tester.widget<CalendarDatePicker>(
        find.byType(CalendarDatePicker),
      );
      expect(actualizado.firstDate, DateTime(2028, 3, 1));
      expect(actualizado.initialDate, actualizado.firstDate);
      await _tocar(tester, 'Cancelar');
      expect(repo.cambios, hasLength(3));
    },
  );

  testWidgets(
    'usa hoy del docente, rechaza el día anterior y permite el mínimo inclusivo',
    (tester) async {
      final repo = _Grupos([
        _fisica(
          fecha: DateTime.utc(2040, 2, 28),
          minima: DateTime.utc(2040, 3, 1),
        ),
      ]);
      await _mostrarLista(tester, repo);
      await _tocar(tester, 'Física');
      await _tocar(tester, 'Cambiar fecha de fin');
      final selector = tester.widget<CalendarDatePicker>(
        find.byType(CalendarDatePicker),
      );
      expect(selector.firstDate, DateTime(2040, 3, 1));
      expect(selector.currentDate, selector.firstDate);
      expect(selector.initialDate, selector.firstDate);

      await _escribirFecha(tester);
      await tester.enterText(find.byType(TextField), '29/02/2040');
      await _tocar(tester, 'Guardar');
      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(repo.cambios, isEmpty);
      await tester.enterText(find.byType(TextField), '01/03/2040');
      await _tocar(tester, 'Guardar');
      expect(repo.cambios, [(5, DateTime(2040, 3, 1))]);
      expect(find.text('Último día de vigencia: 01/03/2040'), findsOneWidget);
    },
  );

  testWidgets(
    'usa el día del dispositivo cuando la API omite la fecha mínima',
    (tester) async {
      final repo = _Grupos([_fisica()]);
      await _mostrarLista(tester, repo);
      await _tocar(tester, 'Física');
      final antesDeAbrir = DateUtils.dateOnly(DateTime.now());
      await _tocar(tester, 'Fijar fecha de fin');
      final selector = tester.widget<CalendarDatePicker>(
        find.byType(CalendarDatePicker),
      );
      expect(
        selector.firstDate,
        isIn([antesDeAbrir, DateUtils.dateOnly(DateTime.now())]),
      );
      expect(selector.initialDate, selector.firstDate);
      expect(selector.currentDate, selector.firstDate);
      await _tocar(tester, 'Cancelar');
      expect(repo.cambios, isEmpty);
      expect(find.text('Sin fecha de fin'), findsOneWidget);
    },
  );

  testWidgets(
    'bloquea la interacción durante el envío y permite reintentar tras un error',
    (tester) async {
      final pendiente = Completer<Group>();
      final repo = _Grupos([_fisica(fecha: DateTime.utc(2028, 2, 29))])
        ..respuesta = pendiente.future;
      await _mostrarLista(tester, repo);
      await _tocar(tester, 'Física');
      await tester.tap(find.text('Quitar fecha de fin'));
      await tester.tap(find.text('Quitar fecha de fin'));
      await tester.tap(find.text('Cambiar fecha de fin'));
      await tester.pump();
      expect(repo.cambios, [(5, null)]);
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.copy_outlined),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Cambiar fecha de fin'),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<TextButton>(
              find.widgetWithText(TextButton, 'Quitar fecha de fin'),
            )
            .onPressed,
        isNull,
      );
      await tester.binding.handlePopRoute();
      await tester.drag(
        find.byType(ListView),
        const Offset(0, 400),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(find.text('Folio del grupo'), findsOneWidget);
      expect(repo.consultasAlumnos, [5]);

      pendiente.completeError(
        const ApiException(
          type: ApiFailureType.validation,
          message: 'Error al quitar la fecha.',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Error al quitar la fecha.'), findsOneWidget);
      expect(find.text('Último día de vigencia: 29/02/2028'), findsOneWidget);
      expect(find.text('Ana López'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      repo.respuesta = null;
      await _tocar(tester, 'Quitar fecha de fin');
      expect(find.text('Error al quitar la fecha.'), findsNothing);
      expect(repo.cambios, [(5, null), (5, null)]);
      await _volver(tester);
      expect(find.text('Sin fecha de fin'), findsOneWidget);
    },
  );

  testWidgets(
    'aplica el estado devuelto aun si termina después una recarga anterior',
    (tester) async {
      final anterior = _fisica(
        fecha: DateTime.utc(2024, 2, 29),
        minima: DateTime.utc(2024, 2, 12),
      );
      final repo = _Grupos([anterior]);
      await _mostrarLista(tester, repo);
      final recarga = Completer<List<Group>>();
      repo.recarga = recarga.future;
      final refresco = tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await _tocar(tester, 'Física');
      await _tocar(tester, 'Cambiar fecha de fin');
      await _tocar(tester, '12');
      repo.respuesta = Future.value(
        _fisica(
          fecha: DateTime.utc(2024, 2, 12),
          activo: false,
          folio: 'FIS-2024',
        ),
      );
      await _tocar(tester, 'Guardar');
      expect(find.text('Histórico'), findsOneWidget);
      expect(find.text('FIS-2024'), findsOneWidget);
      expect(find.text('Ana López'), findsOneWidget);
      expect(find.byTooltip('Copiar folio'), findsNothing);
      expect(find.textContaining('fecha de fin'), findsNothing);

      recarga.complete([anterior]);
      await refresco;
      await _volver(tester);
      expect(find.text('Histórico'), findsOneWidget);
      expect(find.text('Último día de vigencia: 12/02/2024'), findsOneWidget);
      expect(find.text('Folio: FIS-2024'), findsOneWidget);
      expect(find.byTooltip('Copiar folio'), findsNothing);
    },
  );
}

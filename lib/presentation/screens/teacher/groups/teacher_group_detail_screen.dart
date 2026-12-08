import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../domain/entities/teacher/group.dart';
import '../../../../domain/entities/teacher/student.dart';
import '../../../../domain/repositories/teacher/groups_repository.dart';
import '../../../widgets/message_with_action.dart';
import 'group_validity.dart';

class TeacherGroupDetailScreen extends StatefulWidget {
  const TeacherGroupDetailScreen({
    required this.group,
    required this.repository,
    this.onGroupUpdated,
    super.key,
  });

  final Group group;
  final GroupsRepository repository;
  final ValueChanged<Group>? onGroupUpdated;

  @override
  State<TeacherGroupDetailScreen> createState() =>
      _TeacherGroupDetailScreenState();
}

class _TeacherGroupDetailScreenState extends State<TeacherGroupDetailScreen> {
  late Group _grupo;
  bool _guardando = false;
  String? _errorVigencia;
  List<Student> _alumnos = const [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _grupo = widget.group;
    _cargar();
  }

  Future<void> _cargar({bool silencioso = false}) async {
    if (_guardando) return;
    setState(() {
      if (!silencioso) _cargando = true;
      _error = null;
    });

    try {
      final alumnos = await widget.repository.getStudents(_grupo.id);
      if (!mounted) return;
      setState(() {
        _alumnos = alumnos;
        _cargando = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _cargando = false;
      });
    }
  }

  Future<void> _copiarFolio() async {
    if (_guardando || !_grupo.isActive) return;
    await Clipboard.setData(ClipboardData(text: _grupo.folio));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Folio copiado.')));
  }

  Future<void> _elegirFecha() async {
    if (_guardando || !_grupo.isActive) return;
    final minima = DateUtils.dateOnly(_grupo.minimumEndDate ?? DateTime.now());
    final fin = DateUtils.dateOnly(_grupo.endDate ?? minima);
    final fecha = await showDatePicker(
      context: context,
      firstDate: minima,
      initialDate: fin.isBefore(minima) ? minima : fin,
      currentDate: minima,
      lastDate: DateTime(9999, 12, 31),
      helpText: 'Último día de vigencia',
      confirmText: 'Guardar',
      cancelText: 'Cancelar',
      builder: (context, child) => Localizations.override(
        context: context,
        locale: const Locale('es', 'MX'),
        delegates: GlobalMaterialLocalizations.delegates,
        child: child!,
      ),
    );
    if (fecha != null && mounted) await _guardarVigencia(fecha);
  }

  Future<void> _guardarVigencia(DateTime? fecha) async {
    if (_guardando || !_grupo.isActive) return;
    setState(() {
      _guardando = true;
      _errorVigencia = null;
    });

    try {
      final actualizado = await widget.repository.updateEndDate(
        _grupo.id,
        fecha,
      );
      if (!mounted) return;
      setState(() => _grupo = actualizado);
      widget.onGroupUpdated?.call(actualizado);
    } on ApiException catch (e) {
      if (mounted) setState(() => _errorVigencia = e.message);
    } on Exception {
      if (mounted) {
        setState(
          () => _errorVigencia =
              'No se pudo actualizar la vigencia. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: !_guardando,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !_guardando,
          title: Text(_grupo.subject),
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: _guardando,
            child: _construirContenido(),
          ),
        ),
      ),
    );
  }

  Widget _construirContenido() {
    final error = _error;
    final textos = Theme.of(context).textTheme;

    return RefreshIndicator(
      onRefresh: () => _cargar(silencioso: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.mobileHorizontal),
        children: [
          _encabezado(),
          const SizedBox(height: AppSpacing.lg),
          Text(
            _cargando || error != null
                ? 'Alumnos'
                : 'Alumnos (${_alumnos.length})',
            style: textos.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_cargando)
            const Center(child: CircularProgressIndicator())
          else if (error != null)
            MessageWithAction(
              message: error,
              actionLabel: 'Reintentar',
              onPressed: _cargar,
            )
          else if (_alumnos.isEmpty)
            Text(
              'Aún no hay alumnos inscritos en este grupo.',
              style: textos.bodyMedium,
            )
          else
            for (final alumno in _alumnos)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _AlumnoCard(alumno: alumno),
              ),
        ],
      ),
    );
  }

  Widget _encabezado() {
    final textos = Theme.of(context).textTheme;
    final error = _errorVigencia;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Folio del grupo', style: textos.bodySmall),
            const SizedBox(height: AppSpacing.xxs),
            Row(
              children: [
                Expanded(child: Text(_grupo.folio, style: textos.titleMedium)),
                if (_grupo.isActive)
                  IconButton(
                    tooltip: 'Copiar folio',
                    icon: const Icon(Icons.copy_outlined),
                    onPressed: _guardando ? null : _copiarFolio,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            GroupValidity(group: _grupo),
            if (_grupo.isActive) ...[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      _grupo.endDate == null
                          ? 'Fijar fecha de fin'
                          : 'Cambiar fecha de fin',
                    ),
                    onPressed: _guardando ? null : _elegirFecha,
                  ),
                  if (_grupo.endDate != null)
                    TextButton(
                      onPressed: _guardando
                          ? null
                          : () => _guardarVigencia(null),
                      child: const Text('Quitar fecha de fin'),
                    ),
                ],
              ),
            ],
            if (_guardando) ...[
              const SizedBox(height: AppSpacing.sm),
              const LinearProgressIndicator(
                semanticsLabel: 'Guardando vigencia',
              ),
            ],
            if (error != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AlumnoCard extends StatelessWidget {
  const _AlumnoCard({required this.alumno});

  final Student alumno;

  @override
  Widget build(BuildContext context) {
    final union = alumno.joinedAt;
    final inicial = alumno.name.isEmpty ? '?' : alumno.name[0].toUpperCase();

    return Card(
      child: ListTile(
        leading: CircleAvatar(child: Text(inicial)),
        title: Text(alumno.name.isEmpty ? 'Sin nombre' : alumno.name),
        subtitle: union == null
            ? null
            : Text('Se unió el ${formatDate(union)}'),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../domain/entities/teacher/teacher.dart';
import '../../domain/usecases/teacher/get_teacher_summary.dart';
import '../screens/teacher/common/teacher_tab_placeholder.dart';
import '../screens/teacher/home/teacher_home_screen.dart';

/// Contenedor principal de navegación del docente.
class TeacherAppShell extends StatefulWidget {
  const TeacherAppShell({
    required this.teacher,
    required this.getTeacherSummary,
    required this.onLogout,
    super.key,
  });

  final Teacher teacher;
  final GetTeacherSummary getTeacherSummary;
  final Future<void> Function() onLogout;

  @override
  State<TeacherAppShell> createState() => _TeacherAppShellState();
}

class _TeacherAppShellState extends State<TeacherAppShell> {
  int _selectedIndex = 0;

  void _selectDestination(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final destinations = <Widget>[
      TeacherHomeScreen(
        teacher: widget.teacher,
        getSummary: widget.getTeacherSummary,
        onOpenTab: _selectDestination,
        onLogout: widget.onLogout,
      ),
      const TeacherTabPlaceholder(title: 'Grupos'),
      const TeacherTabPlaceholder(title: 'Exámenes'),
      const TeacherTabPlaceholder(title: 'Resultados'),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: destinations),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectDestination,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Grupos',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Exámenes',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Resultados',
          ),
        ],
      ),
    );
  }
}

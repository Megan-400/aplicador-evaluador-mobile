/// Resultado validado de un código QR de grupo.
class StudentGroupQrPayload {
  const StudentGroupQrPayload({required this.groupFolio});

  /// Folio alfanumérico normalizado.
  final String groupFolio;
}

class TursoException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic details;

  TursoException(this.message, {this.statusCode, this.details});

  @override
  String toString() => 'TursoException: $message ${statusCode != null ? '(Status: $statusCode)' : ''}';
}

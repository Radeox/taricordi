class DomainValidationException implements Exception {
  const DomainValidationException({
    required this.code,
    required this.field,
    required this.message,
  });

  final String code;
  final String field;
  final String message;

  @override
  String toString() => 'DomainValidationException($code, field: $field): $message';
}

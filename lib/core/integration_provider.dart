abstract class IntegrationProvider<T> {
  String get id;
  Duration get refreshInterval;
  Future<T> fetch();
}

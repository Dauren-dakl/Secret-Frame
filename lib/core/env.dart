abstract final class Env {
  static const fake = bool.fromEnvironment('USE_FAKES', defaultValue: true);
  static const backend = String.fromEnvironment('COLLECTION_URL',
      defaultValue: 'http://10.0.2.2:3000');
  static const name = String.fromEnvironment('ENV', defaultValue: 'demo');
}

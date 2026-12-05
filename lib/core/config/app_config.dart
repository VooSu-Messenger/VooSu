class AppConfig {
  const AppConfig({
    required this.host,
    required this.apiKey,
    required this.secure,
    required this.envName,
  });

  final String host;

  final String apiKey;

  final bool secure;

  final String envName;

  factory AppConfig.dev() => const AppConfig(
    host: '127.0.0.1:8000',
    apiKey: '11111111111111111111',
    secure: false,
    envName: 'dev',
  );

  factory AppConfig.prod() => const AppConfig(
    host: 'api.voo.su',
    apiKey: 'REPLACE_ME',
    secure: true,
    envName: 'prod',
  );
}

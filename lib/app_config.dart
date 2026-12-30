/// Constantes partagées par l'application.
abstract final class AppConfig {
  static const String appName = 'Hors-Carte';
  static const String appVersion = '1.0.0';

  /// Style vectoriel OpenFreeMap, sans clé d'API.
  /// Conditions : https://openfreemap.org/tos
  static const String mapStyleUrl =
      'https://tiles.openfreemap.org/styles/liberty';

  /// Identifie l'application auprès du serveur de tuiles.
  static const String tileUserAgent =
      'HorsCarte/1.0 (app.horscarte.hors_carte)';

  /// Point de départ de la carte, avant la première position GPS.
  static const double initialLatitude = 48.8566;
  static const double initialLongitude = 2.3522;
  static const double initialZoom = 12.8;

  static const int minDownloadZoom = 12;
  static const int maxDownloadZoom = 17;
  static const double defaultLocationZoom = 15.5;

  /// Taille du cache de navigation (hors zones téléchargées).
  static const int ambientCacheBytes = 80 * 1024 * 1024;
}

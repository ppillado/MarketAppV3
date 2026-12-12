import type { ConfigContext, ExpoConfig } from 'expo/config';

/**
 * Configuración dinámica de Expo: toma todo lo de app.json y le agrega los valores que
 * vienen de variables de entorno, para no guardar claves dentro del repositorio.
 *
 * GOOGLE_MAPS_API_KEY (sin prefijo EXPO_PUBLIC_, porque solo la usa la configuración nativa
 * de Android y no el código JavaScript):
 *  - En local: se lee de .env.local (ignorado por Git). Ver .env.example.
 *  - En EAS Build: se define como variable de entorno de EAS (npx eas-cli@latest env:set, ver README).
 */
export default ({ config }: ConfigContext): ExpoConfig => {
  const googleMapsApiKey = process.env.GOOGLE_MAPS_API_KEY;

  if (!googleMapsApiKey) {
    console.warn(
      '[app.config] Falta GOOGLE_MAPS_API_KEY: el mapa de Android no cargará en builds nativos. Ver .env.example.',
    );
  }

  return {
    ...config,
    name: config.name ?? 'MarketAppV3',
    slug: config.slug ?? 'MarketAppV3',
    android: {
      ...config.android,
      config: {
        ...config.android?.config,
        googleMaps: { apiKey: googleMapsApiKey },
      },
    },
  };
};

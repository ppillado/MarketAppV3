import { useSyncExternalStore } from 'react';
import { useColorScheme as useRNColorScheme } from 'react-native';

// No hay nada a qué suscribirse: solo interesa distinguir el render del servidor del render del cliente.
const subscribe = () => () => {};

/**
 * Para soportar el renderizado estático, este valor debe recalcularse en el lado del cliente en web.
 * useSyncExternalStore devuelve `false` al generar el HTML estático y durante la hidratación,
 * y `true` después en el navegador, sin llamar a setState dentro de un efecto.
 */
export function useColorScheme() {
  const hasHydrated = useSyncExternalStore(
    subscribe,
    () => true,
    () => false,
  );

  const colorScheme = useRNColorScheme();

  if (hasHydrated) {
    return colorScheme;
  }

  return 'light';
}

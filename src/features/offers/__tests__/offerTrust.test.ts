/// <reference types="jest" />
/**
 * Pruebas de las reglas de confianza comunitaria (src/features/offers/offerTrust.ts).
 * shouldHideOffer replica public.offer_should_hide del servidor
 * (supabase/migrations/20261008000000_offer_moderation.sql): ambas deben dar el mismo resultado.
 * Los IDs (CP-xx) corresponden a la matriz de pruebas en docs/entrega-final/06_matriz_de_pruebas.md.
 */
import { isOfferUnderReview, isOfferVerified, shouldHideOffer } from '../offerTrust';

describe('shouldHideOffer (auto-ocultamiento por reportes)', () => {
  // [confirmaciones, reportes, ¿se oculta?] — misma tabla de decisión que el documento de flujos.
  it.each([
    [0, 0, false],
    [0, 2, false], // menos de 3 reportes: nunca se oculta
    [0, 3, true], // CP-20: 3 reportes sin confirmaciones
    [1, 3, true], // diferencia de 2
    [2, 3, false], // CP-21: una oferta confirmada resiste a pocos trolls
    [2, 4, true],
    [5, 6, false],
    [10, 12, true],
  ])('%i confirmaciones y %i reportes → %s', (confirmations, reports, expected) => {
    expect(shouldHideOffer(confirmations, reports)).toBe(expected);
  });
});

describe('isOfferVerified (sello "verificada")', () => {
  it('requiere al menos 2 confirmaciones y más confirmaciones que reportes', () => {
    expect(isOfferVerified({ confirmations: 2, reports: 0 })).toBe(true);
    expect(isOfferVerified({ confirmations: 3, reports: 2 })).toBe(true);
    expect(isOfferVerified({ confirmations: 1, reports: 0 })).toBe(false);
    expect(isOfferVerified({ confirmations: 2, reports: 2 })).toBe(false);
  });
});

describe('isOfferUnderReview (aviso "en revisión")', () => {
  it('avisa cuando hay más reportes que confirmaciones, pero aún no se oculta', () => {
    expect(isOfferUnderReview({ confirmations: 0, reports: 1 })).toBe(true);
    expect(isOfferUnderReview({ confirmations: 2, reports: 3 })).toBe(true);
  });

  it('no avisa si no hay reportes, si gana la comunidad o si la oferta ya está oculta', () => {
    expect(isOfferUnderReview({ confirmations: 0, reports: 0 })).toBe(false);
    expect(isOfferUnderReview({ confirmations: 2, reports: 1 })).toBe(false);
    expect(isOfferUnderReview({ confirmations: 0, reports: 3 })).toBe(false); // ya oculta
  });
});

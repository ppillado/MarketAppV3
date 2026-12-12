/// <reference types="jest" />
/**
 * Pruebas de las validaciones del formulario "Reportar" (src/features/reports/offerValidation.ts).
 * Estas reglas son copia de las de submit_offer en el servidor: si cambian allá, deben cambiar acá.
 * Los IDs (CP-xx) corresponden a la matriz de pruebas en docs/entrega-final/06_matriz_de_pruebas.md.
 */
import {
  normalizeProductName,
  PRICE_MAX,
  PRICE_MIN,
  PRODUCT_MAX_LENGTH,
  validatePrice,
  validateProduct,
} from '../offerValidation';

describe('normalizeProductName', () => {
  it('recorta los extremos y junta espacios repetidos', () => {
    expect(normalizeProductName('   Leche    Colun   1 L  ')).toBe('Leche Colun 1 L');
  });

  it('trata tabulaciones y saltos de línea como espacios', () => {
    expect(normalizeProductName('Pan\t\tamasado\n')).toBe('Pan amasado');
  });
});

describe('validateProduct', () => {
  describe('acepta nombres reales', () => {
    it.each([
      ['Leche Colun 1 L'],
      ['Pan'],
      ['Té'], // 2 letras con tilde: justo el mínimo
      ['Pack 10000 servilletas'], // los números repetidos no cuentan como spam
      ['Ñoquis'],
      ['Arroz grado 2 de 1 kg'],
    ])('"%s"', (name) => {
      expect(validateProduct(name)).toBeNull();
    });

    it('acepta exactamente el largo máximo (80 caracteres)', () => {
      const name = 'Arroz '.repeat(13) + 'kg'; // 13 × 6 + 2 = 80
      expect(name).toHaveLength(PRODUCT_MAX_LENGTH);
      expect(validateProduct(name)).toBeNull();
    });
  });

  it('CP-01: rechaza un nombre vacío o solo con espacios', () => {
    expect(validateProduct('')).toBe('Escribe el nombre del producto.');
    expect(validateProduct('     ')).toBe('Escribe el nombre del producto.');
  });

  it('CP-02: rechaza un nombre de 1 carácter', () => {
    expect(validateProduct('a')).toMatch(/entre 2 y 80 caracteres/);
  });

  it('CP-03: rechaza un nombre de más de 80 caracteres', () => {
    expect(validateProduct('Leche '.repeat(14))).toMatch(/entre 2 y 80 caracteres/); // 83 caracteres
  });

  it('cuenta el largo después de normalizar los espacios', () => {
    // 2 letras rodeadas de muchos espacios: tras normalizar queda "ab", que es válido.
    expect(validateProduct('   ab    ')).toBeNull();
  });

  it('CP-04: rechaza nombres sin al menos 2 letras', () => {
    expect(validateProduct('12345')).toMatch(/al menos 2 letras/);
    expect(validateProduct('$$$ !!!')).toMatch(/al menos 2 letras/);
    expect(validateProduct('1 L')).toMatch(/al menos 2 letras/);
  });

  it('CP-05: rechaza 4 o más letras iguales seguidas (spam)', () => {
    expect(validateProduct('Lecheeee')).toMatch(/letras repetidas/);
    expect(validateProduct('AAAA')).toMatch(/letras repetidas/);
    expect(validateProduct('aaAA leche')).toMatch(/letras repetidas/); // sin importar mayúsculas
  });

  it('acepta hasta 3 letras iguales seguidas', () => {
    expect(validateProduct('Café Zzz')).toBeNull();
  });
});

describe('validatePrice', () => {
  it('acepta los límites exactos del rango', () => {
    expect(validatePrice(PRICE_MIN)).toBeNull();
    expect(validatePrice(PRICE_MAX)).toBeNull();
    expect(validatePrice(1990)).toBeNull();
  });

  it('CP-06: rechaza un precio vacío, cero, negativo o no numérico', () => {
    for (const value of [0, -100, Number.NaN, Number.POSITIVE_INFINITY]) {
      expect(validatePrice(value)).toBe('Escribe el precio.');
    }
  });

  it('CP-07: rechaza precios bajo $50', () => {
    expect(validatePrice(PRICE_MIN - 1)).toBe('El precio debe estar entre $50 y $500.000.');
  });

  it('CP-08: rechaza precios sobre $500.000', () => {
    expect(validatePrice(PRICE_MAX + 1)).toBe('El precio debe estar entre $50 y $500.000.');
  });
});

export interface PasswordGeneratorOptions {
    uppercase: boolean,
    lowercase: boolean,
    numbers: boolean,
    symbols: boolean,
}

const UPPERCASE_CHARS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
const LOWERCASE_CHARS = 'abcdefghijklmnopqrstuvwxyz';
const NUMBER_CHARS = '0123456789';
const SYMBOL_CHARS = '!@#$%^&*()_+-=[]{}|;:,.<>?';

/**
 * Generate a random password from the given character sets.
 *
 * Uses crypto.getRandomValues rather than Math.random, since this
 * generates passwords for a password manager.
 *
 * @param length Password length.
 * @param options Which character sets to include.
 * @returns Generated password, or an empty string if no character set is selected.
 */
export function generatePassword(length: number, options: PasswordGeneratorOptions): string {
    let charPool = '';
    if (options.uppercase) charPool += UPPERCASE_CHARS;
    if (options.lowercase) charPool += LOWERCASE_CHARS;
    if (options.numbers) charPool += NUMBER_CHARS;
    if (options.symbols) charPool += SYMBOL_CHARS;

    if (!charPool) {
        return '';
    }

    const randomValues = new Uint32Array(length);
    crypto.getRandomValues(randomValues);

    let password = '';
    for (let i = 0; i < length; i++) {
        password += charPool[randomValues[i] % charPool.length];
    }
    return password;
}

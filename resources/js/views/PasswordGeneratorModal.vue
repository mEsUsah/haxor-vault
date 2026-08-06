<template>
    <div v-if="show" class="modal__backdrop" @click.self="close">
        <div class="modal__dialog">
            <div class="modal__header">
                <h2 class="modal__title">Generate password</h2>
                <button type="button" class="modal__close" aria-label="Close" @click="close">&times;</button>
            </div>

            <div class="modal__body">
                <div class="modal__generated-password-wrapper">
                    <input class="modal__generated-password" type="text" readonly :value="generatedPassword">
                    <button type="button" class="button button--icon modal__copy-button" title="Copy to clipboard" :disabled="!generatedPassword" @click="copyGeneratedPassword">
                        <span id="passwordGeneratorCopyTarget">
                            <svg class="button__logo" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
                                <rect x="9" y="9" width="11" height="11" rx="2" stroke="currentColor" stroke-width="2"/>
                                <path d="M5 15V5a2 2 0 0 1 2-2h10" stroke="currentColor" stroke-width="2"/>
                            </svg>
                        </span>
                    </button>
                </div>

                <div class="modal__field">
                    <label>Length: {{ length }}</label>
                    <input type="range" min="6" max="50" v-model.number="length">
                </div>

                <div class="modal__checkboxes">
                    <label class="modal__checkbox">
                        <input type="checkbox" v-model="includeUppercase">
                        Uppercase letters (A-Z)
                    </label>
                    <label class="modal__checkbox">
                        <input type="checkbox" v-model="includeLowercase">
                        Lowercase letters (a-z)
                    </label>
                    <label class="modal__checkbox">
                        <input type="checkbox" v-model="includeNumbers">
                        Numbers (0-9)
                    </label>
                    <label class="modal__checkbox">
                        <input type="checkbox" v-model="includeSymbols">
                        Symbols (!@#$...)
                    </label>
                </div>

                <p v-if="!generatedPassword" class="modal__warning">Select at least one character type.</p>
            </div>

            <div class="form__buttons">
                <button type="button" class="button button--icon" title="Refresh" @click="regenerate">
                    <svg class="button__logo" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
                        <path d="M21 4v6h-6" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
                        <path d="M3 20v-6h6" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
                        <path d="M20.49 9A9 9 0 0 0 5.6 5.6L3 8" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
                        <path d="M3.51 15a9 9 0 0 0 14.85 3.36L21 16" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
                    </svg>
                </button>
                <button v-if="!standalone" type="button" class="button button--nautral" :disabled="!generatedPassword" @click="usePassword">Use</button>
                <a class="button button--danger" @click="close">Cancel</a>
            </div>
        </div>
    </div>
</template>

<script lang="ts">
import { defineComponent, ref, watch } from 'vue';
import { generatePassword } from '../components/passwordGenerator.ts';
import { copyToClipboard } from '../components/utils.ts';

export default defineComponent({
    props: {
        show: {
            type: Boolean,
            required: true
        },
        standalone: {
            type: Boolean,
            required: false,
            default: false
        }
    },
    emits: [
        'close',
        'use'
    ],
    setup(props, ctx) {
        const length = ref<number>(16);
        const includeUppercase = ref<boolean>(true);
        const includeLowercase = ref<boolean>(true);
        const includeNumbers = ref<boolean>(true);
        const includeSymbols = ref<boolean>(false);
        const generatedPassword = ref<string>('');

        /**
         * Generate a new password from the current settings.
         *
         * @returns {void}
         */
        function regenerate(): void {
            generatedPassword.value = generatePassword(length.value, {
                uppercase: includeUppercase.value,
                lowercase: includeLowercase.value,
                numbers: includeNumbers.value,
                symbols: includeSymbols.value,
            });
        }

        watch([length, includeUppercase, includeLowercase, includeNumbers, includeSymbols], regenerate);
        watch(() => props.show, (show) => {
            if (show) {
                regenerate();
            }
        });

        /**
         * Emit the generated password to the parent, and close the modal.
         *
         * @returns {void}
         */
        function usePassword(): void {
            if (!generatedPassword.value) {
                return;
            }
            ctx.emit('use', generatedPassword.value);
            ctx.emit('close');
        }

        /**
         * Copy the generated password to the clipboard.
         *
         * @returns {void}
         */
        function copyGeneratedPassword(): void {
            if (!generatedPassword.value) {
                return;
            }
            copyToClipboard(generatedPassword.value, 'passwordGeneratorCopyTarget');
        }

        /**
         * Close the modal without using the generated password.
         *
         * @returns {void}
         */
        function close(): void {
            ctx.emit('close');
        }

        return {
            length,
            includeUppercase,
            includeLowercase,
            includeNumbers,
            includeSymbols,
            generatedPassword,
            regenerate,
            usePassword,
            copyGeneratedPassword,
            close,
        }
    }
});
</script>

<template>
    <form class="form__wrapper">
        <div class="form__field">
            <div class="form__input-wrapper">
                <img v-if="selectedApp?.apptype.name == 'Website'" class="form__input-icon form__input-icon--web" :src="assets.webLogo" alt="app">
                <img v-if="selectedApp?.apptype.name == 'Game'" class="form__input-icon" :src="assets.gameLogo" alt="app">
                <img v-if="selectedApp?.apptype.name == 'Mobile app'" class="form__input-icon" :src="assets.mobileLogo" alt="app">
                <select name="apptype" v-model="credential.app">
                    <option value="" disabled>Select app:</option>
                    <option v-for="app in apps" :value="app.id">
                        {{ app.name }}
                    </option>
                </select>
            </div>
        </div>
        <div class="form__field">
            <div class="form__input-wrapper">
                <img class="form__input-icon" :src="assets.userLogo" alt="user">
                <input v-model="credential.username" type="text" name="username" placeholder="Username" maxlength="100">
            </div>
        </div>
        <div class="form__field form__field--password">
            <div class="form__input-wrapper">
                <img class="form__input-icon" :src="assets.passwordLogo" alt="password">
                <input v-model="credential.password" :type="showPassword ? 'text' : 'password'" name="password" placeholder="Password" maxlength="100">
            </div>
            <button type="button" class="button button--merged" :title="showPassword ? 'Hide password' : 'Show password'" @click="showPassword = !showPassword">
                <svg v-if="showPassword" class="button__logo" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
                    <path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7-10-7-10-7Z" stroke="currentColor" stroke-width="2" stroke-linejoin="round"/>
                    <circle cx="12" cy="12" r="3" stroke="currentColor" stroke-width="2"/>
                </svg>
                <svg v-else class="button__logo" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
                    <path d="M3 3l18 18" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>
                    <path d="M10.6 5.2A10.6 10.6 0 0 1 12 5c6.5 0 10 7 10 7a15.8 15.8 0 0 1-3.2 4.1M6.7 6.7C4 8.5 2 12 2 12s3.5 7 10 7a9.6 9.6 0 0 0 3.4-.6" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
                    <path d="M9.9 10a3 3 0 0 0 4.2 4.2" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
                </svg>
            </button>
            <button type="button" class="button button--merged" title="Generate password" @click="showPasswordGenerator = true">
                <svg class="button__logo" viewBox="0 0 24 24" fill="white" xmlns="http://www.w3.org/2000/svg">
                    <path d="M9 6C9 8.38 11.38 13 16 13C11.38 13 9 17.62 9 20C9 17.62 6.62 13 2 13C6.62 13 9 8.38 9 6Z"/>
                    <path d="M18 2.5C18 3.69 19.19 6 21.5 6C19.19 6 18 8.31 18 9.5C18 8.31 16.81 6 14.5 6C16.81 6 18 3.69 18 2.5Z"/>
                    <path d="M20 11.2C20 11.81 20.61 13 21.8 13C20.61 13 20 14.19 20 14.8C20 14.19 19.39 13 18.2 13C19.39 13 20 11.81 20 11.2Z"/>
                </svg>
            </button>
        </div>

        <PasswordGeneratorModal
            :show="showPasswordGenerator"
            @close="showPasswordGenerator = false"
            @use="credential.password = $event"
        ></PasswordGeneratorModal>

        <div class="form__buttons">
            <button
                :disabled="disableSubmit"
                @click="saveCredential"
                type="submit" class="button">Save</button>
            <a href="/dashboard" class="button button--nautral">Back</a>
            <a class="button button--danger"
                v-if="!newCredential"
                @click="destroyCredential"
            >Delete</a>
        </div>
    </form>
</template>

<script lang="ts">
import { defineComponent, PropType, onMounted, onUnmounted, ref, reactive, computed, watch } from 'vue';
import { App, CredentialSchema } from '../components/interfaces.ts';
import { validateCredentialSchema } from '../components/validateCredentialSchema.ts';
import { staticPath } from '../config.ts';
import PasswordGeneratorModal from './PasswordGeneratorModal.vue';
const csrfToken = document.querySelector('meta[name="csrf-token"]')?.getAttribute('content');

export default defineComponent({
    components: {
        PasswordGeneratorModal
    },
    props: {
        apps: {
            type: Array as PropType<App[]>,
            required: false
        },
        credential: {
            type: Object as PropType<Credential>,
            required: false
        },
        newCredential: {
            type: Boolean,
            required: false,
            default: false
        }
    },
    emits: [
        'saveCredential',
        'destroyCredential'
    ],
    setup(props, ctx) {
        // View setup
        const credential: CredentialSchema = reactive({
            username: "",
            password: "",
            app: "",
            csrfmiddlewaretoken: csrfToken?csrfToken:""
        });
        const showPassword = ref<boolean>(false);
        const showPasswordGenerator = ref<boolean>(false);
        const originalCredential = reactive({
            username: "",
            password: "",
            app: "",
        });

        // Asset setup
        const assets: object = reactive({
            userLogo: <string>staticPath + 'icons/user--white.png',
            passwordLogo: <string>staticPath + 'icons/key--white-v3.png',
            webLogo: <string>staticPath + 'icons/globe--black.svg',
            gameLogo: <string>staticPath + 'icons/game--black.png',
            mobileLogo: <string>staticPath + 'icons/mobile--black.png',
        });

        const selectedApp = computed(() => {
            return props.apps?.find(app => app.id === credential.app);
        });

        watch(props, ()=>{
            if(props.credential){
                credential.username = props.credential.username;
                credential.password = props.credential.password;
                credential.app = props.credential.app.id;
                originalCredential.username = props.credential.username;
                originalCredential.password = props.credential.password;
                originalCredential.app = props.credential.app.id;
            }
            // Get app id from url param, if the app is not set.
            if(props.apps && !credential.app){
                credential.app = getAppFromUrl();
            }
        });

        const hasChanges = computed(()=>{
            return credential.username !== originalCredential.username
                || credential.password !== originalCredential.password
                || credential.app !== originalCredential.app;
        });

        const disableSubmit = computed(()=>{
            if(!props.newCredential && !hasChanges.value){
                return true;
            }
            return !validateCredentialSchema(credential);
        });

        /**
         * Handle the "beforeunload" event, warning the user about unsaved
         * changes when they try to leave the page (close the tab, refresh,
         * navigate to a typed-in URL, or click any link on the page).
         *
         * @param {BeforeUnloadEvent} event
         * @returns {void}
         */
        function warnBeforeUnload(event: BeforeUnloadEvent): void {
            if (hasChanges.value) {
                event.preventDefault();
                event.returnValue = '';
            }
        }

        onMounted(() => {
            window.addEventListener('beforeunload', warnBeforeUnload);
        });

        onUnmounted(() => {
            window.removeEventListener('beforeunload', warnBeforeUnload);
        });

        /**
         * Save credential.
         * 
         * @param {Event} event 
         * @returns {void}
         */
        function saveCredential(event: Event): void{
            event.preventDefault();
            if(validateCredentialSchema(credential)){
                ctx.emit("saveCredential", credential);
            }
        }

        /**
         * Delete credential.
         * 
         * @returns {void}
         */
        function destroyCredential(): void{
            ctx.emit("destroyCredential", credential)
        }

        /**
         * Get app-id from current page url.
         * 
         * @returns {string}
         */
        function getAppFromUrl(): string {
            const queryString = window.location.search;
            const urlParams = new URLSearchParams(queryString);
            const app = urlParams.get('app')
            if(app){
                return app;
            } else {
                return ""
            }
        }

        return {
            credential,
            showPassword,
            showPasswordGenerator,
            assets,
            selectedApp,
            disableSubmit,
            saveCredential,
            destroyCredential
        }
    }
});
</script>
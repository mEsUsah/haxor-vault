<template>
    <div>
        <div class="section__hedline">
            <div class="section__hedline-text">
                <button type="button" class="button button--icon button--icon-labeled" @click="showPasswordGenerator = true">
                    <svg class="button__logo" viewBox="0 0 24 24" fill="white" xmlns="http://www.w3.org/2000/svg">
                        <path d="M9 6C9 8.38 11.38 13 16 13C11.38 13 9 17.62 9 20C9 17.62 6.62 13 2 13C6.62 13 9 8.38 9 6Z"/>
                        <path d="M18 2.5C18 3.69 19.19 6 21.5 6C19.19 6 18 8.31 18 9.5C18 8.31 16.81 6 14.5 6C16.81 6 18 3.69 18 2.5Z"/>
                        <path d="M20 11.2C20 11.81 20.61 13 21.8 13C20.61 13 20 14.19 20 14.8C20 14.19 19.39 13 18.2 13C19.39 13 20 11.81 20 11.2Z"/>
                    </svg>
                    Generate password
                </button>
            </div>
            <a href="/app/create" class="button button--danger">&plus; Add app</a>
        </div>
        <hr>

        <div class="search__wrapper">
            <div class="form__field">
                <input ref="searchInput" v-model="search" type="text" name="name" placeholder="Search">
            </div>
        </div>

        <PasswordGeneratorModal
            :show="showPasswordGenerator"
            standalone
            @close="showPasswordGenerator = false"
        ></PasswordGeneratorModal>
        <div v-for="app in filteredApps">
            <div class="app-item__wrapper">
                <div class="app-item__headline">
                    <div class="app-item__headline-text">
                        <div class="app-item__icon">
                            <img v-if="app.apptype.name == 'Website'" class="app-item__icon-img--web" 
                                :src="assets.webLogo" 
                                alt="user">
                            <img v-if="app.apptype.name == 'Game'" class="app-item__icon-img--game" 
                                :src="assets.gameLogo" 
                                alt="user">
                            <img v-if="app.apptype.name == 'Mobile app'" class="app-item__icon-img--mobile" 
                                :src="assets.mobileLogo" 
                                alt="user">
                        </div>
                        <span class="app-item__title">{{ app.name }}</span>
                    </div>
                    <a :href="getAppUrl(app)" class="button button--danger">Edit</a>
                </div>

                <CredentialList
                    :credentials="app.credentials"
                ></CredentialList>
                
                <AppItemFooter
                    :app="app"
                ></AppItemFooter>
            </div>
        </div>
    </div>
</template>
<script lang="ts">
import { defineComponent, onMounted, ref, reactive, computed } from 'vue';
import { staticPath } from './config.ts';
import { App } from './components/interfaces.ts';
import { getApps } from './components/appCRUD.ts'
import CredentialList from './views/CredentialList.vue';
import AppItemFooter from './views/AppItemFooter.vue'
import PasswordGeneratorModal from './views/PasswordGeneratorModal.vue';

export default defineComponent({
    components: {
        CredentialList,
        AppItemFooter,
        PasswordGeneratorModal
    },
    setup() {
        // View setup
        const apps = ref<App[]>([]);
        const search = ref<string>('');
        const showPasswordGenerator = ref<boolean>(false);
        const searchInput = ref<HTMLInputElement | null>(null);
        
        // Asset setup
        const assets: object = reactive({
            webLogo: <string>staticPath + 'icons/globe--black.svg',
            gameLogo: <string>staticPath + 'icons/game--black.png',
            mobileLogo: <string>staticPath + 'icons/mobile--black.png',
        });

        /**
         * Get app URL.
         * 
         * Used for navigating to app details.
         * @param app 
         */
        function getAppUrl(app: App): string{
            return `/app/${app.id}`;
        }

        /**
         * Filter displayed apps based on search input.
         */
        const filteredApps = computed(() => {
            return apps.value
                .filter(app => app.name.toLowerCase().includes(search.value.toLowerCase()))
                .sort((a, b) => a.name.localeCompare(b.name));
        });

        /**
         * Get data needed by view.
         * 
         * @returns {Promise<void>}
         */
        async function getData(): Promise<void>{
            apps.value = await getApps();
        }

        onMounted(() => {
            getData();
            searchInput.value?.focus();
        });

        return {
            apps,
            assets,
            search,
            searchInput,
            showPasswordGenerator,
            filteredApps,
            getAppUrl,
        }
    },
});
</script>
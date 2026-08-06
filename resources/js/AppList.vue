<template>
    <div>
        <div class="section__hedline headline__buttons--single-row">
            <div class="section__hedline-text">
                <button type="button" class="button button--icon button--icon-labeled" @click="showPasswordGenerator = true">
                    <img class="button__logo" :src="assets.sparkleIcon" alt="">
                    Generate 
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
            sparkleIcon: <string>staticPath + 'icons/sparkle--white.svg',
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
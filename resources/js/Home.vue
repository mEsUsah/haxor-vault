<template>
    <div class="headline__buttons">
        <button type="button" class="button button--icon button--icon-labeled" @click="showPasswordGenerator = true">
            <img class="button__logo" :src="assets.sparkleIcon" alt="">
            Generate password
        </button>
    </div>

    <PasswordGeneratorModal
        :show="showPasswordGenerator"
        standalone
        @close="showPasswordGenerator = false"
    ></PasswordGeneratorModal>
</template>

<script lang="ts">
import { defineComponent, ref, reactive } from 'vue';
import { staticPath } from './config.ts';
import PasswordGeneratorModal from './views/PasswordGeneratorModal.vue';

export default defineComponent({
    components: {
        PasswordGeneratorModal
    },
    setup() {
        const showPasswordGenerator = ref<boolean>(false);

        // Asset setup
        const assets: object = reactive({
            sparkleIcon: <string>staticPath + 'icons/sparkle--white.svg',
        });

        return {
            showPasswordGenerator,
            assets,
        }
    }
});
</script>

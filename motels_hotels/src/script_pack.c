/* Paquet de scripts Luau pour VISE : inscrit le dossier scripts/ de ce mod auprès de VISE.
 * Générique : le même code sert à tous les paquets. mod.toml doit contenir requires = ["vise"],
 * pour que VISE soit chargé avant et reçoive le message.
 *
 * Compiler : cc -shared -fPIC -O2 -Wall -Wextra -fvisibility=hidden script_pack.c -o ../lib<id>.so
 */
#include "pengvin_mod.h"
#include <stdio.h>

#define LOG(h, niveau, texte) (h)->log((h)->ctx, (niveau), PENGVIN_UTF8_LIT(texte))

__attribute__((visibility("default")))
bool pengvin_mod_entry(const pengvin_host_api_t *h, pengvin_mod_callbacks_t *cb) {
    if (!h || !cb || h->abi_version != PENGVIN_MOD_ABI_VERSION ||
        h->size < offsetof(pengvin_host_api_t, actions_ext)) {
        return false;
    }
    /* Le chemin est placé tel quel dans du JSON : on refuse ce qu'il faudrait échapper. */
    for (size_t i = 0; i < h->mod_dir.len; i++) {
        const uint8_t c = h->mod_dir.data[i];
        if (c < 0x20 || c == '"' || c == '\\') {
            LOG(h, PENGVIN_LOG_ERROR, "chemin du mod non pris en charge");
            return false;
        }
    }
    char json[4096];
    const int n = h->mod_dir.len == 0 || h->mod_dir.len > 4000 ? -1
        : snprintf(json, sizeof json, "{\"dir\":\"%.*s/scripts\"}", (int)h->mod_dir.len,
                   (const char *)h->mod_dir.data);
    if (n <= 0 || (size_t)n >= sizeof json) {
        LOG(h, PENGVIN_LOG_ERROR, "chemin du mod vide ou trop long");
        return false;
    }
    const pengvin_utf8_t message = {(const uint8_t *)json, (size_t)n};
    if (!h->events.emit(h->events.ctx, PENGVIN_UTF8_LIT("vise:register_scripts"), message, 0)) {
        LOG(h, PENGVIN_LOG_ERROR, "VISE n'a pas pu être prévenu : scripts non chargés");
        return false;
    }
    LOG(h, PENGVIN_LOG_INFO, "scripts confiés à VISE");
    return true;
}

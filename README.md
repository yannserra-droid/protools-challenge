# Music Creative Factory — Pro Tools Challenge

Jeu d'entraînement et de concours aux raccourcis clavier de Pro Tools (Mac et PC) :
entraînement, carrière, chrono, mode inversé, parcours métiers et test de préparation du clavier.

Tout le jeu tient dans `index.html` (aucun serveur, aucune base de données).

## Mettre à jour le jeu
1. Remplacer `index.html` par la nouvelle version (bouton **Add file › Upload files** sur GitHub, ou `git push`).
2. GitHub Pages republie le site automatiquement en une à deux minutes.

## Hébergement
- GitHub Pages, branche `main`, dossier racine.
- Sous-domaine : https://challenge.music-creative-factory.com (fichier `CNAME` et **Settings › Pages**).
- Côté IONOS : enregistrement DNS de type CNAME qui pointe le sous-domaine vers `yannserra-droid.github.io`.

Raccourcis d'après le guide officiel Avid Pro Tools Shortcuts 2025.10.

## Comptes joueurs et classement en ligne (Supabase)

1. Crée un projet gratuit sur supabase.com (région Europe, ex. Paris ou Francfort).
2. SQL Editor › New query : colle `supabase/schema.sql` puis Run.
3. Authentication › URL Configuration : Site URL = `https://challenge.music-creative-factory.com`.
4. Project Settings › API : copie l'URL du projet et la clé publique `anon`, puis renseigne-les dans `index.html` :
   `const SB={url:'https://xxxx.supabase.co',key:'eyJ...'};`
   La clé `anon` est faite pour être publique ; ne mets jamais la clé `service_role` dans le site.

Tant que `SB` est vide, le jeu fonctionne comme avant (progression enregistrée dans le navigateur) et le bouton « Se connecter » reste masqué.

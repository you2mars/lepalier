# Changelog

## [Non publié] — lot 0 bis « Espaces » (branche `lot/0bis-dependances`, tâche 0)

### Sécurité
- Images et outils en versions exactes (étape 0.2) : nginx 1.27.5 → 1.30.8 (branche 1.27 en fin de vie, dont CVE-2026-132779), postgres 16.15 → 16.16 (43 CVE), nats 2.15.0 → 2.15.3 (CVE-2026-111943), mailpit 1.31.4 → 1.34.1 (GHSA-v887-64wg-qqc9), Python 3.12.15 (bookworm) → 3.12.16 (trixie), Node 22.23.3 → 22.23.5, uv 0.12.23 → 0.13.13 imposé partout (`required-version`, CI) ; `make installer` ; `make images` construit les services sur l'app-base locale et non plus sur celle de GHCR.
- GitHub Actions à leur dernière version majeure, épinglées par empreinte de commit (étape 0.3) : actions/checkout v4 → v7.0.1, astral-sh/setup-uv v3 → v10.4.2, actions/setup-node v4 → v7.2.0, docker/login-action v3 → v4.8.0, docker/build-push-action v6 → v7.4.0, actions/upload-artifact v4 → v7.0.2 ; plus aucune action sur Node 20.
- Front, correctifs et mineures (étape 0.5a) : typescript-eslint 8.71.1 → 8.74.0, d'où minimatch 10.2.6 → 11.0.10 (GHSA-g3hv-75wg-m249, GHSA-c859-jr93-m5j4, GHSA-hqmv-qgp3-jx75, GHSA-cf2h-pxjq-68xw, GHSA-3924-r96c-gp9w) ; react et react-dom 19.3.1, vitest 5.1.2, @playwright/test 1.65.2 (image Playwright de l'essai de plateforme alignée), @axe-core/playwright 4.14.1, @vitejs/plugin-react 6.3.1, @testing-library/user-event 14.6.14, @types/react 19.3.3, @types/node 22.20.7, jsdom 30.1.3 ; `npm audit` à 0.
- eslint 10 non adopté (étape 0.5b) : eslint-plugin-jsx-a11y 6.10.2 n'accepte pas encore eslint 10 ; dette inscrite au journal du lot 0 bis.

### Modifié
- Dépendances Python, correctifs et mineures (étape 0.4a, aucune faille connue) : alembic 1.20.1, anyio 4.16.0, argon2-cffi-bindings 26.2.0, coverage 7.18.0, hypothesis 6.170.29, mypy 2.4.1, nats-py 2.17.0, psycopg 3.3.9, pydantic 2.14.4 (pydantic-core 2.50.5), pydantic-settings 2.16.4, pytest 9.2.0, pytest-asyncio 1.5.0, pyyaml 6.0.4, sqlalchemy 2.1.10, uuid-utils 1.3.0, websockets 17.4 et dépendances indirectes.
- FastAPI 0.142.2 → 0.165.2 et Starlette 1.7.0 → 1.10.0 (étape 0.4b) : plus d'avertissement de dépréciation d'`opentelemetry._logs` ; aucun changement cassant de ces versions ne touche notre code.
- cryptography 50.0.2 → 51.0.1 dans identity (étape 0.4c) : notre usage (AES-GCM `encrypt`/`decrypt`) n'est pas touché ; les HMAC viennent de la bibliothèque standard.
- uvicorn 0.54.0 → 0.55.0 (identity), httpx 0.28.1 → 0.29.0 et ruff 0.16.10 → 0.17.6 (étape 0.4d) : abandon de Python 3.10 seulement, aucune nouvelle remarque de ruff.

## [Non publié] — lot 0 « Plateforme » (branche `lot/0-front`, PR n° 8)

### Ajouté
- Nom de l'application : LePalier (ADR 0005).
- Squelette du dépôt : instructions Claude Code, plan de développement, charte UX, recettes, contrats de base, gabarit de service, Compose dev, CI.
- Bibliothèque commune (`libs/commun`) : enveloppe d'événement, montants décimaux, outbox et inbox, identité signée (HMAC), format d'erreur commun, contrôle de l'origine des écritures, idempotence des écritures (TEC-API-02), journal d'audit, jobs et planificateur quotidien à 04:00 Europe/Paris, client HTTP interne, dates en toutes lettres à l'heure de Paris, libellé d'indisponibilité temporaire.
- Gabarit de service (`make new-service`) : socle câblé (middlewares, secrets lus dans `/run/secrets`, santé, worker, migrations avec le rôle propriétaire), `make test-gabarit`.
- Contrats : `utilisateur.cree`, `utilisateur.role_change`, `utilisateur.suspendu`, `utilisateur.reactive` (v1) ; libellés des refus de mot de passe partagés avec le front.
- Service identity : connexion en deux étapes (mot de passe puis code TOTP ou code de secours), sessions, nouvel appareil et alertes au gérant, invitation et activation, mot de passe oublié, administration des utilisateurs (invitation, rôle, suspension, réactivation, réinitialisation de l'accès), commande d'administration locale, purges, e-mails de compte ; moteurs purs (mot de passe, jetons, chiffrement, TOTP, codes de secours, verrouillage, durées).
- nginx en frontal : vérification d'identité (`auth_request`, cache de 10 s), limite de débit sur `/api/identity/auth/`, en-têtes de sécurité, réponses d'erreur au format commun (401, 404, 429, 503), page de maintenance quand le front est absent, écoute interne en lecture seule pour le BFF.
- Front (Next.js 15, BFF) : cadre commun, Se connecter, Code de vérification, Activer mon compte (trois étapes), Codes de secours, accueil « À faire », Administration › Utilisateurs (liste, fiche, inviter, gérer l'accès, changer le rôle), Mot de passe oublié, Choisir un nouveau mot de passe, page introuvable, page réservée au gérant.
- Outillage : `make dev-secrets`, `make dev-certs`, `make images`, `make test-plateforme` (essai réel des images, de Compose, de nginx et de Playwright), `make recette LOT=0`, `make recette-essais-echoues`, `make dev-reinitialiser`, `make tick`, hook `pre-push`.
- Chorégraphies d'identity sur la plateforme Compose : outbox → NATS JetStream, NATS, identity, PostgreSQL ou toute la plateforme arrêtés puis redémarrés, aucun événement perdu ni en double.
- CI : contrats, bibliothèque commune, services (couverture 80 % par service, 95 % sur les moteurs, bloquantes), front, essai réel de la plateforme ; traces Playwright gardées 7 jours en cas d'échec.

### Modifié
- Livraison des événements : chaque événement relayé est marqué dès sa publication confirmée ; fenêtre de dédoublonnage des flux d'une heure. Garantie : au moins une fois dans le flux, exactement une fois en effet chez le consommateur grâce à son inbox.
- E-mails de compte revus (16 octobre 2026) : fin du lien en date et heure de Paris, intervalle des essais de connexion, conseil « Mot de passe oublié » selon le rôle, rôle indiqué dans l'invitation ; rôles en mots partagés dans `contracts/libelles`.
- Navigations du front toujours complètes, par le navigateur (le routeur de Next perdait parfois une navigation sous charge).

### Corrigé
- Revue UX des écrans (8 octobre 2026) : bloquant B1, majeurs M1 à M6 ; constats (4) bouton désactivé sous le contraste AA, (5) page introuvable hors du cadre connecté, (14) « Retour à la connexion » absent de Choisir un nouveau mot de passe, (18) formulaire envoyé avant la prise en main de la page (téléphone lent).
- Vérification d'identité en échec (base arrêtée) : réponse JSON au format commun au lieu de la page HTML 500 de nginx.
- Les échecs de lint, de typage et de recette ne sont plus masqués par une commande en bout de chaîne.

### Sécurité
- Dépendances Python (`libs/commun`, `services/identity`) : certifi 2026.7.22 → 2026.11.20 (PYSEC-2026-4320) ; opentelemetry-api et opentelemetry-sdk 1.45.0 → 1.46.1, opentelemetry-semantic-conventions 0.66b0 → 0.67b1, montés ensemble (CVE-2026-114603, CVE-2026-126360).
- Dépendances du front : next 15.5.27 → 15.5.29 (GHSA-2464-fhr4-w9xw, GHSA-p3m5-59mp-jv5r, GHSA-7qx7-33qx-rqx2, GHSA-f3mh-rxg3-f5g2, GHSA-pc58-hwjq-p385) ; cross-spawn 7.0.6 → 7.1.2 (GHSA-ghv9-86vm-4v8m, GHSA-m6qr-m48x-3xhh, GHSA-w3gc-668g-rf8f) ; undici 8.11.2 → 8.14.1 (GHSA-4qv8-2p9j-2685, GHSA-f72v-6w45-q472, GHSA-xjj6-f33q-929c, GHSA-4w7w-5xrc-9h26, GHSA-2m5v-pch6-74hx, GHSA-qrxm-fqhp-jwvm, GHSA-9fm3-97px-rjf6, GHSA-55wc-3pg8-jfw6) ; zod 4.6.5 → 4.6.7 (GHSA-mrhx-c7xc-m3w5).

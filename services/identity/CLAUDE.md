# Service identity

## Responsabilité
État à la fin du lot 0 (6 décembre 2026) ; à mettre à jour au lot 0 bis (espaces, ADR 0008).
- Possède : comptes (`utilisateur`), sessions, appareils connus, secret TOTP (chiffré, ADR 0007), codes de secours, invitations, liens de réinitialisation, tentatives de connexion ; rôles `gerant`, `associe`, `operateur` (`contracts/enums.json`).
- Publie : `utilisateur.cree`, `utilisateur.role_change`, `utilisateur.suspendu`, `utilisateur.reactive` (v1, `contracts/events/utilisateur/`), jamais d'adresse e-mail ni de secret dans le payload.
- Consomme : rien (aucun consommateur NATS, pas de dossier `app/consumers/`).
- Vérifie l'identité pour nginx (`GET /auth/verify`, `auth_request`, cache de 10 s par session) et signe les en-têtes `X-User-Id`, `X-Role`, `X-Auth-Exp`, `X-Auth-Sig`.
- Envoie les 7 e-mails de compte par SMTP (`app/courriels/`, textes validés mot pour mot par `tests/test_courriels.py`).
- Textes affichés : `contracts/libelles/identity.json`, partagés avec le front, lus par `message("groupe.nom")` (`app/libelles.py`).

## Arborescence
- `app/api/` routes FastAPI (`/api/identity/…` côté nginx, `/internal/…` réseau interne)
- `app/engines/` fonctions pures (mypy strict, hypothesis)
- `app/services/` services applicatifs transactionnels (journal + outbox)
- `app/consumers/` consommateurs NATS (inbox)
- `app/jobs/` jobs planifiés (table `job`, clé d'idempotence)
- `app/models/` SQLAlchemy ; `migrations/` Alembic ; `tests/`

## Socle fourni par le gabarit (ne pas réécrire)
- `app/main.py` : `creer_app` câble, du plus externe au plus interne, `TraceMiddleware`, `OrigineMiddleware`, `ServiceInterneMiddleware`, `IdentiteMiddleware`, puis le format d'erreur commun. Une route s'ajoute sur l'app retournée ; droits par `exiger_role(...)`, appels internes par `exiger_service(...)`.
- Secrets (ADR 0007) : lus dans `/run/secrets` par `application()` ; un secret absent ou accessible au groupe ou aux autres arrête le démarrage. Ce service reçoit `cle_hmac_identite`, `mdp_base`, ses `empreinte_<appelant>_vers_identity` et ses `jeton_identity_vers_<appelé>` (couples déclarés dans `deploy/appels-internes.txt`).
- `app/models/socle.py` : `OUTBOX_SVC`, `INBOX_SVC`, `JOURNAL_SVC`, `JOBS` ; toute écriture métier fait donnée + `JOURNAL_SVC.ecrire` + `OUTBOX_SVC.ajouter` dans la même transaction.
- `app/worker.py` : relais outbox, jobs dus, planificateur (04:00 Europe/Paris), battement lu par `/internal/healthz`. Les jobs du service s'ajoutent dans `GESTIONNAIRES` et `planifier_jour`.

## Migrations
Exécutées avec le rôle propriétaire (`APP_MIGRATION_DATABASE_URL`, `make migrate SVC=identity`), jamais avec le rôle applicatif. Toute nouvelle table reçoit ses droits dans la migration qui la crée : `accorder([...], "lecture_ecriture")` ou `accorder([...], "ajout_seul")` pour une table immuable. Le DDL est écrit à la main ; `tests/test_migrations.py` vérifie qu'il correspond aux tables déclarées.

## Tables maîtres / copies locales
- Tables maîtres (`app/models/identity.py`, migration 0003 et suivantes) : `utilisateur`, `appareil`, `session`, `code_secours`, `invitation`, `reinitialisation`, `tentative_connexion` ; tables du socle : `outbox`, `inbox`, `journal`, `job`, `idempotence`, `etat_worker`. Aucune copie locale `ref_*`.
- Journal : actions `utilisateur.*` (invitation, activation, rôle, suspension, réactivation, réinitialisations) ; seuls les 4 faits ci-dessus partent sur le bus.

## Jobs
- E-mails (`app/jobs/courriels.py`) : `courriel.invitation`, `courriel.acces_reinitialise`, `courriel.reinitialisation`, `courriel.mot_de_passe_change`, `courriel.nouvel_appareil`, `courriel.alerte_echecs`, `courriel.alerte_compte_suspendu`. Payload limité à des identifiants et des instants ; le jeton d'un lien est créé dans le job, dans la transaction qui l'envoie.
- Purges quotidiennes (`app/jobs/purges.py`, planifiées à 04:00 Europe/Paris, `make tick`) : `purge.sessions`, `purge.tentatives`, `purge.idempotence`, `purge.jobs`, `purge.outbox`.

## Routes
- `/auth` (public, limite de débit nginx sur `/api/identity/auth/`) : `POST connexion`, `POST code`, `POST deconnexion`, `GET verify` (nginx seul), `GET etat-session`, `POST activation/debut`, `POST activation/fin`, `POST reinitialisation/demande`, `POST reinitialisation/fin`.
- `/moi` (`GET`) : la personne connectée, lue par le BFF.
- `/utilisateurs` (gérant seul, `exiger_role("gerant")`) : `GET` liste, `GET /{id}`, `PATCH /{id}` (rôle, suspension, réactivation), `POST inviter`, `POST /{id}/renvoyer-invitation`, `POST /{id}/annuler-invitation`, `POST /{id}/reinitialiser-acces`.
- Commande locale sur le serveur (`python -m app.admin`) : `creer-gerant`, `reinitialiser-acces` ; le lien s'affiche une seule fois dans le terminal.

## Commandes
`make test SVC=identity` · `make migrate SVC=identity` · `make logs SVC=identity`

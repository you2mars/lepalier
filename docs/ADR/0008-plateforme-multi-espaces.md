# ADR 0008 — Plateforme ouverte au public : espaces, rôles par espace et isolement des données (6 décembre 2026)

Statut : accepté le 6 décembre 2026 (points a à e validés par Youssef, voir la fin du document). Remplace, dans SPEC_TECHNIQUE, la mention « application auto-hébergée, mono-tenant (une SCI, un immeuble, environ 20 lots) » et, dans SPEC_FONCTIONNELLE § 1, les lignes « Utilisateurs » (« toujours pas d'espace locataire ») et « Interconnexions » pour ce qui concerne la signature électronique et le paiement en ligne. ADR suivants annoncés : 0009 abonnements et paiement, 0010 signature électronique, 0011 exploitation publique.

Contexte : décision du 6 décembre 2026, LePalier devient une plateforme ouverte au public. Tout bailleur, en nom propre ou en SCI, crée son accès et gère autant de logements qu'il le souhaite. L'abonnement est payant : 1,99 € par logement et par mois, dégressif selon le nombre de logements. L'espace locataire et la signature électronique font partie de la version publique. État du code dans `main` (9813946, 6 décembre 2026, lot 0 fusionné) : seul le lot 0 existe. `identity` porte un rôle global par utilisateur (`ck_utilisateur_role` : `gerant`, `associe`, `operateur`). Un compte ne naît que d'une invitation ou d'une commande locale (`ck_utilisateur_origine`). L'enveloppe d'événements (`contracts/enveloppe.schema.json`) n'a aucun champ désignant le client. Aucun service métier n'a encore de table. C'est le moment le moins coûteux pour poser l'isolement : après le lot 1, chaque table métier et chaque copie `ref_*` serait à migrer.

Vocabulaire (à reporter dans LEXIQUE) :
- **Compte** garde son sens actuel : la personne qui se connecte (`utilisateur`).
- **Espace** : unité d'abonnement, de facturation de la plateforme et d'isolement des données. Il a au moins un gérant et contient un ou plusieurs bailleurs. Ce que Youssef appelle « compte client » dans la décision tarifaire correspond à l'espace.
- **Bailleur** : la personne juridique qui loue, personne physique (en nom propre) ou SCI. Remplace la table `sci` du referentiel. Les associés au sens juridique restent rattachés à un bailleur SCI.
- **Membre** : lien entre un compte et un espace, porteur d'un rôle.

Décisions :
1. **Modèle.** Espace ⊃ bailleurs ⊃ biens et lots. Un compte peut être membre de plusieurs espaces et passe de l'un à l'autre ; la session porte l'espace actif. Tous les membres d'un espace voient tous ses bailleurs : pas de restriction par bailleur en v1. Pour séparer (par exemple une SCI avec ses associés et un logement en nom propre), on crée deux espaces. La dégressivité se calcule par espace.
2. **Rôles par espace.** Nouvelle table `membre(compte_id, espace_id, role, statut, …)` ; la colonne `utilisateur.role` disparaît au profit de `membre.role`. Rôles : `gerant` et `associe`, qui ont les mêmes droits (tout : référentiel, baux, documents, paiements, envois, membres, abonnement, fermeture de l'espace) ; un espace garde toujours au moins un gérant. `operateur` (droits actuels, désormais relatifs à l'espace). `lecteur`, nouveau, qui reprend les anciens droits de l'associé : lecture de tout, exports, commentaires internes, aucune écriture. `locataire`, rattaché à une ou plusieurs locations de l'espace. Un locataire ne lit que ses propres documents (bail, avis, quittances, régularisations) et ne voit ni les autres locataires ni les finances du bailleur. Un même compte peut être gérant dans un espace et locataire dans un autre.
3. **Inscription libre.** Nouvelle origine `inscription`. L'adresse est vérifiée avant tout accès. Une inscription crée un espace dont le compte devient gérant. Les autres membres, locataires compris, n'arrivent que par invitation. `/auth/inscription` reçoit des limites de débit strictes ; le mécanisme anti-abus suit la décision ouverte sur le bannissement et le WAF. La contrainte `ck_utilisateur_invitant` est revue pour admettre l'origine `inscription`. La commande locale, renommée, n'attribue plus que le rôle `exploitant` et ne crée aucun espace ; un espace naît uniquement d'une inscription, y compris dans les jeux de recette, qui passent par la même API.
4. **Second facteur.** Le TOTP reste obligatoire pour tout compte qui a au moins une appartenance autre que `locataire`, car ces comptes détiennent des données de tiers. Cette règle se vérifie à l'activation de l'appartenance, et `ck_utilisateur_actif_complet` est revue en conséquence. Un compte uniquement locataire n'a pas de TOTP : mot de passe, plus un code à usage unique envoyé par e-mail à chaque nouvel appareil (table `appareil` existante).
5. **Identité transmise aux services (TEC-SEC-03).** En-têtes `X-User-Id`, `X-Espace-Id`, `X-Role` (rôle dans l'espace actif), `X-Auth-Exp`, et `X-Auth-Sig` qui couvre l'ensemble. nginx écrase `X-Espace-Id` comme les autres en-têtes d'identité (TEC-WEB-04). Changer d'espace passe par `identity`, qui vérifie l'appartenance ; aucun service n'accepte un identifiant d'espace venant de l'URL ou du corps de la requête. Le contexte actif d'une session est soit un espace, soit l'exploitation, jamais les deux. En contexte d'exploitation, `X-Espace-Id` est vide et `X-Role` vaut `exploitant` ; ce contexte n'est accepté que sur `/exploitation` et `/api/exploitation/*`, que nginx refuse hors WireGuard, et les services métier le refusent. La signature v2 couvre la version, le compte, l'espace (ou son absence), le rôle et l'expiration. Les autorisations se vérifient par droit (gestion, saisie, lecture…) et non par nom de rôle : `gerant` et `associe` ont exactement le même jeu de droits.
6. **Isolement en base, deux barrières.**
   - Applicative : chaque table métier et chaque copie locale `ref_*` porte `espace_id NOT NULL`, en première colonne des index et des contraintes d'unicité. La lib `commun` fournit le contexte d'espace et refuse toute requête métier qui n'en a pas.
   - PostgreSQL : sécurité au niveau des lignes activée et forcée (`ENABLE` et `FORCE ROW LEVEL SECURITY`) sur chaque table métier, avec la politique `espace_id = current_setting('app.espace_id')::uuid`. Le contexte est posé par `SET LOCAL` en début de transaction. Le rôle d'exécution des services n'est ni propriétaire des tables ni `BYPASSRLS` ; les migrations tournent sous un rôle distinct.
   - Workers : un consommateur d'événements ou un job pose l'espace de l'événement ou du job avant tout accès. Les jobs planifiés (avis d'échéance, rappels, révisions) s'exécutent espace par espace.
   - Tables techniques : `outbox`, `inbox`, `job` et `journal` portent aussi `espace_id` et sont aussi sous RLS. Seul un rôle PostgreSQL dédié au relais de l'outbox et à la prise des jobs, qui n'a de droits que sur `outbox`, `inbox` et `job`, contourne la RLS ; le traitement d'un job ou d'un événement repasse sous le rôle d'exécution normal, dans le contexte de son espace. Les lignes sans espace (actions et événements de plateforme) ne sont lisibles qu'en contexte d'exploitation.
7. **Contrats.** L'enveloppe passe en version 2. Chaque type d'événement déclare sa portée dans `contracts/`. Portée `espace` (événements métier) : `espace_id` obligatoire dans l'enveloppe ; le consommateur pose ce contexte avant tout accès et rejette un événement sans espace. Portée `plateforme` (comptes, abonnements, actions de l'exploitant) : pas d'`espace_id` dans l'enveloppe ; si l'événement concerne un espace, celui-ci figure comme donnée dans la charge utile. Le producteur `abonnements` sera ajouté à la création du service (ADR 0009).
8. **Accès de l'exploitant.** L'exploitant n'a aucun accès implicite aux données d'un espace. Le support n'y entre qu'avec une autorisation donnée par un gérant de cet espace : limitée à 72 h, journalisée et visible du gérant. C'est la traduction du rôle de sous-traitant RGPD, qui ne traite les données que sur instruction.
9. **Cycle de vie.** Un gérant peut fermer son espace : export complet, puis suppression différée, dont le délai sera fixé avec l'ADR 0009 et la politique de conservation (référentiel CNIL gestion locative, délibération n° 2021-057). Un compte sans appartenance active peut être supprimé par son titulaire.
10. **Actions de gestion.** Les gérants et associés d'un espace agissent sur l'appartenance, jamais sur le compte : suspendre, réactiver ou retirer un membre ne change que son statut dans leur espace ; le compte et ses autres appartenances ne sont pas touchés. Les actions sur le compte relèvent de son titulaire (mot de passe oublié, codes de secours) ou de l'exploitant (second facteur perdu sans codes de secours, après vérification ; suspension du compte pour abus ou compromission), et sont journalisées. « Réinitialiser l'accès » devient une action de l'exploitant.
11. **Destinataires des e-mails.** Une alerte de sécurité sur un compte (échecs de connexion, nouvelle connexion) ne part qu'à son titulaire ; un avis sur un membre ne part qu'aux gérants et associés de son espace. Aucune liste de destinataires n'est calculée sur toute la plateforme. Les e-mails d'identity sont revus au lot 0 bis : nom de l'espace dans l'invitation au lieu de « l'immeuble de la SCI », plus de renvoi vers le gérant dans l'alerte de nouvelle connexion.
12. **Lien avec un associé de SCI (APP-USR-02).** Il est porté par l'appartenance (`membre`), vers un associé d'un bailleur SCI du même espace ; il sort d'`utilisateur` et des événements `utilisateur.*`.

Conséquences :
- **Nouveau lot « 0 bis — espaces », avant le lot 1.**
  - `identity` : tables `espace` et `membre`, migration de `utilisateur.role`, inscription, changement d'espace, invitation à un espace.
  - `commun` : contexte d'espace, RLS, en-têtes.
  - `contracts/` : enveloppe v2.
  - nginx : `X-Espace-Id`.
  - Front : inscription, choix de l'espace actif.
  - Tests d'isolement.
  - Estimation par Claude Code après lecture du code.
- **Tests exigés dans chaque service.**
  - Une requête de l'espace A ne lit, ne modifie et ne compte aucune ligne de l'espace B, y compris avec l'identifiant d'un objet de B en paramètre. La réponse est alors 404 et non 403, pour ne pas révéler son existence.
  - Le rôle d'exécution ne contourne pas la RLS.
  - Un `X-Espace-Id` forgé est rejeté.
  - Un job planifié n'agit que dans son espace.
- **referentiel (lot 1).** `sci` devient `bailleur` (type `personne_physique` ou `sci`). Les règles propres aux SCI (garde-fou meublé APP-SCI-05, export 2072) dépendent du type de bailleur. Le compteur d'eau général unique devient un cas parmi d'autres (APP-EAU-05).
- **Documents à mettre à jour.**
  - SPEC_FONCTIONNELLE : § 1 (utilisateurs, interconnexions, hors périmètre) et APP-NF-10.
  - SPEC_TECHNIQUE : introduction, TEC-SEC-03, TEC-WEB-04, tables par service.
  - LEXIQUE.
  - CLAUDE.md (décisions figées).
- **Décisions touchées, à traiter avant l'ouverture au public (pas avant le lot 1).**
  - 0009 abonnements et paiement : nouveau service `abonnements`, distinct de `facturation`, qui gère les loyers.
  - 0010 signature électronique : prestataire ou solution auto-hébergée.
  - 0011 exploitation publique : le déverrouillage manuel du volume LUKS (ADR 0002) rend la plateforme indisponible après chaque redémarrage ; s'y ajoutent supervision, sauvegardes testées et procédure d'incident.
  - Visibilité du dépôt : l'ADR 0004 dit « privé ».
- **Usage de Youssef.** Deux espaces : la SCI avec ses associés, et le logement en nom propre.

Alternatives écartées :
- Une base ou un schéma PostgreSQL par client : isolement plus fort, mais migrations à répéter pour chaque client, incompatibles avec un hôte unique et un tarif de 1,99 € ; à reconsidérer seulement pour un très gros client.
- Espace limité à un seul bailleur, avec une dégressivité calculée sur la personne qui paie : séparation naturelle, mais la facture serait rattachée à une personne plutôt qu'au bailleur, et la remise devrait se calculer sur plusieurs espaces.
- Filtre applicatif sans RLS : une seule requête oubliée suffit à exposer les données d'un client à un autre.
- Rôle global conservé avec une liste d'espaces : ne permet pas d'être gérant dans un espace et locataire dans un autre.

Points validés par Youssef le 6 décembre 2026 :
- a. Dégressivité calculée par espace, et non par personne (décision 1).
- b. Pas de restriction par bailleur à l'intérieur d'un espace en v1 (décision 1).
- c. Comptes uniquement locataires : mot de passe et code par e-mail à chaque nouvel appareil, sans TOTP (décision 4).
- d. Accès du support limité à 72 h (décision 8).
- e. Le rôle `associe` garde son libellé « Associé » et reçoit les mêmes droits que le gérant ; ses anciens droits en lecture seule passent au nouveau rôle `lecteur` (« Lecteur »).

Complément du 6 décembre 2026 — exploitant de la plateforme et accès offert :
- Rôle de plateforme `exploitant`, distinct des rôles d'espace et porté par le compte. Il ne s'attribue que par commande locale sur le serveur ; TOTP obligatoire. L'interface Exploitation (`/exploitation`) n'est joignable que par WireGuard ; nginx la refuse depuis Internet.
- L'exploitant ne voit, pour chaque espace, que les données nécessaires à la gestion des abonnements : nom de l'espace, adresses e-mail des gérants et des associés, nombre de logements, état et dates de l'abonnement. Il ne voit aucune donnée métier : la décision 8 s'applique aussi à lui.
- Accès offert : l'exploitant peut l'attribuer à un espace, sous deux formes. Un mois, de date à date, renouvelable par lui à chaque échéance, sans reconduction automatique. Permanent, jusqu'à révocation. Pendant un accès offert, l'espace a toutes les fonctions, sans limite de logements et sans prélèvement ; si un abonnement payant existe, son prélèvement est suspendu, puis reprend à la fin.
- Un motif est obligatoire. Chaque attribution, renouvellement, révocation et expiration est journalisé (qui, quand, motif) et émet un événement de plateforme (`acces_offert.accorde`, `acces_offert.renouvele`, `acces_offert.revoque`, `acces_offert.expire`) ; l'espace concerné figure dans sa charge utile (décision 7). Les gérants et les associés voient dans leur espace l'accès offert et sa date de fin.
- Fin : pour un accès d'un mois, e-mail aux gérants et aux associés 7 jours avant l'échéance ; la révocation d'un accès permanent prend effet après un préavis de 30 jours. À la fin, l'espace repasse au régime payant ; sans moyen de paiement, il passe en lecture seule avec export possible, selon la règle commune de défaut de paiement à fixer dans l'ADR 0009.
- Mise en œuvre : rôle `exploitant` dans identity au lot 0 bis ; accès offert dans le service `abonnements` (ADR 0009).

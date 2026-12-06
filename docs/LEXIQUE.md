# Lexique métier et libellés d'interface

Nom de l'application : **LePalier** (un seul mot, majuscules à L et P, à l'écran, dans les e-mails et sur les PDF ; identifiant technique `lepalier` pour les noms de dépôt, de projet Compose et de domaine ; jamais « Palier » seul ni « LP »). Slogan interdit : l'app n'en a pas.

Règle : un seul mot par concept, le même partout (écran, PDF, e-mail, code). Le terme « interface » est celui que voient les utilisateurs ; le terme « code » est celui des tables, événements et routes.

À l'écran, le contenu vient de la spec, les mots viennent du lexique.

| Interface (ce que l'utilisateur lit) | Code | Ne pas utiliser |
| --- | --- | --- |
| Appartement | `lot` | lot (à l'écran), unité, bien |
| Locataire | `locataire` ; aussi rôle `locataire` dans un espace, rattaché à une ou plusieurs locations : ne lit que ses propres documents | tenant, occupant |
| Bail | `location` (le contrat en cours) | contrat de location (sauf titre du PDF), lease |
| Loyer du mois | `echeance` | échéance (à l'écran), facture, appel |
| Avis de loyer | `avis_echeance` | avis d'échéance (à l'écran), appel de loyer |
| Paiement reçu | `paiement` | règlement, encaissement |
| Quittance | `quittance` | reçu (réservé au paiement partiel) |
| Reçu de paiement partiel | `recu` | acompte |
| Reste à payer | `reste_du` | solde, impayé (sauf statut « En retard ») |
| Charges (provision mensuelle) | `charges_mensuelles` / `provision` | avance, acompte de charges |
| Régularisation des charges | `regularisation` | décompte (réservé au PDF), apurement |
| Relevé d'eau | `releve_eau` | index (le chiffre lu s'appelle « index du compteur ») |
| Dépôt de garantie | `depot_garantie` | caution (réservé au garant) |
| Garant | `garant` | caution solidaire (titre de l'acte seulement) |
| Révision du loyer | `revision` | indexation, augmentation |
| Attestation d'assurance | `attestation_assurance` | justificatif |
| À faire | `tache` | todo, action, alerte (réservé à la veille et à la conso d'eau) |
| Alerte | `alerte` | notification, warning |
| Envoi | `envoi` | courrier (réservé au canal papier), mail |
| Courrier papier | canal `papier` | lettre |
| Lettre recommandée avec accusé de réception | niveau `lrar` | LRAR (à l'écran, écrire en toutes lettres la première fois) |
| Espace | `espace` : unité d'abonnement, de facturation de la plateforme et d'isolement des données ; au moins un gérant, un ou plusieurs bailleurs | compte client, tenant |
| Bailleur | `bailleur` : la personne juridique qui loue, personne physique (en nom propre) ou SCI | propriétaire, loueur |
| Membre | `membre` : lien entre un compte et un espace, porteur d'un rôle | adhérent, appartenance |
| Associé | rôle `associe` : mêmes droits que Gérant dans l'espace | actionnaire, partenaire |
| Gérant | rôle `gerant` | administrateur, admin |
| Opérateur | rôle `operateur` | saisisseur, assistant |
| Lecteur | rôle `lecteur` : lecture de tout, exports, commentaires internes, aucune écriture | observateur, consultant, invité |
| Exploitant | rôle de plateforme `exploitant`, porté par le compte et distinct des rôles d'espace ; à ne pas confondre avec Gérant | administrateur, admin, superadmin |
| Exploitation | interface de l'exploitant (`/exploitation`), distincte de l'Administration du gérant | Administration (réservé au gérant), admin |
| Accès offert | `acces_offert` : accès attribué par l'exploitant à un espace, d'un mois ou permanent | gratuité, compte gratuit, abonnement offert |
| Compte | `utilisateur` (la personne enregistrée : adresse, nom affiché, éventuel rôle de plateforme `exploitant` ; ses rôles d'espace sont portés par ses appartenances, voir Membre) | profil |
| Accès | statut d'un compte (`actif`, `suspendu`) et ses réinitialisations : le droit de se connecter | autorisation, droits (à l'écran) |
| Membres | liste des membres de l'espace, page de l'Administration (`/administration/membres`) | utilisateurs, comptes |
| Nom affiché | `nom_affiche` | pseudo, identifiant |
| Invitation | `invitation` (lien envoyé par e-mail, 7 jours) | enrôlement, convocation |
| Application d'authentification | second facteur TOTP | authentificateur, appli 2FA, TOTP (à l'écran) |
| Code de vérification | code TOTP à 6 chiffres | OTP, code 2FA, jeton |
| Code de secours | `code_secours` | code de récupération, code de sauvegarde |
| Clé | clé de l'application d'authentification, saisie à la main si le code ne se scanne pas | secret, seed, code (réservé au code de vérification) |
| Mot de passe | `mot_de_passe` (12 caractères au moins, phrase conseillée) | mdp, code secret, password |
| Mot de passe oublié | lien et écran `/mot-de-passe-oublie` | Réinitialiser le mot de passe (à l'écran : « réinitialiser » est réservé à l'action de l'exploitant « Réinitialiser l'accès »), Récupérer son compte |
| Se connecter | bouton et écran `/connexion` | Connexion (sur un bouton), S'identifier, Login |
| Administration | menu des gérants et associés de l'espace (`/administration`) | admin, paramètres, réglages |
| Se déconnecter | bouton (`/auth/deconnexion`) | Déconnexion (sur un bouton), Quitter, Logout |
| Page réservée aux gérants et associés | page montrée à un opérateur, un lecteur ou un locataire de l'espace quand son rôle n'a pas le droit demandé (refus 403) ; si le droit est celui de saisie : « Page réservée aux gérants, associés et opérateurs » | Accès refusé, Interdit, Erreur 403 |
| Gérer l'accès | lien vers la fiche d'une personne | Éditer, Modifier l'utilisateur |
| Enregistrer | bouton principal des formulaires | Valider, Soumettre, OK, Submit |
| Annuler (ne rien changer) | bouton secondaire | Retour, Fermer |
| Marquer comme payé | action sur un loyer du mois | Valider le paiement |

Statuts affichés d'un loyer du mois : « À venir », « Avis envoyé », « Payé en partie », « Payé », « En retard », « Quittance envoyée », « Annulé ».

Compte ou accès : on active un compte ; les gérants et associés suspendent ou réactivent l'accès d'un membre à leur espace ; l'exploitant réinitialise un accès (second facteur perdu) ; on invite une personne et on annule une invitation.

Rôles affichés (`contracts/libelles/identity.json`, groupe `role`) : « Gérant », « Associé », « Opérateur », repris tels quels à l'écran et dans l'e-mail d'invitation.

Statuts affichés d'un compte utilisateur (`contracts/libelles/identity.json`, groupe `statut`) : « Invitation envoyée » (statut `invite`, lien valable ou e-mail d'invitation en attente d'envoi), « Invitation expirée » (statut `invite` sans lien valable), « Accès actif » (`actif`), « Accès suspendu » (`suspendu`). Une invitation annulée (`annule`) n'est jamais affichée : la personne disparaît de la liste.

Formats : montants `1 234,56 €` (espace insécable, virgule) ; dates longues « lundi 3 novembre 2026 » dans les textes, `03/11/2026` dans les tableaux ; périodes « novembre 2026 ».

Messages partagés : les textes affichés qui viennent d'un service (par exemple les refus de mot de passe) sont écrits une seule fois dans `contracts/libelles/<service>.json`, sous une clé stable (`mot_de_passe.trop_court`) ; le service et le front les lisent là, sans les recopier.

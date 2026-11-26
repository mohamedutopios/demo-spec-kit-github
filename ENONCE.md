# TP — Une équipe d'agents pilotée par Spec Kit

**Durée indicative :** 3 h · **Outils :** OpenCode 2.2, Spec Kit 1.3.0, Java 21, Maven, Git

---

## L'intérêt de ce TP

Un agent unique à qui l'on demande « code-moi cette API » décide de tout en même temps :
ce qu'il faut construire, comment le construire, et si le résultat est bon. Quand le résultat
déçoit, on ne sait pas laquelle de ces trois décisions était mauvaise.

Ce TP sépare ces décisions. Spec Kit impose un ordre de travail (les règles du projet, puis le
besoin, puis la solution technique, puis les tâches, puis le code). Une équipe d'agents OpenCode
impose qui a le droit de faire quoi à chaque étape. Les deux mécanismes sont à mettre en place
soi-même, sur un projet Java neuf.


À la fin du TP, une API Spring Boot de médiathèque existe, avec deux fonctionnalités livrées
l'une après l'autre. Aucune ligne de code n'a été écrite à la main, et pourtant chaque décision
se retrouve dans un fichier relu par un humain : les règles dans la constitution, le besoin dans
la spec, le contrat d'API dans le plan. L'historique Git raconte la même histoire, commit par
commit, et un script contrôle que chaque exigence de la spec est bien vérifiée par un test.

---

## L'organisation à construire

```
                         vous tapez /speckit.… (sans jamais écrire @agent)
                                          │
                                          ▼
                              ┌───────────────────────┐
                              │    sdd-architecte     │  agent principal, agent par défaut
                              │  hooks Git · plan ·   │
                              │  tâches · délégation  │
                              └─────┬───────────┬─────┘
                  constitution,     │           │   implémentation
                  spécification     ▼           ▼
                        ┌──────────────┐   ┌─────────────────┐
                        │ sdd-analyste │   │ sdd-developpeur │   sous-agents
                        └──────────────┘   └─────────────────┘
                                                    ▲ charge les skills
                                                    │ tests-spring-boot-4, erreurs-api

            /tracabilite ──────────────►  ┌───────────────┐
            (commande personnalisée)      │ sdd-relecteur │   sous-agent en lecture seule
                                          └───────────────┘
```

---

## Objectifs

Le TP est réussi quand les six objectifs sont atteints. Chacun a ses critères de réussite dans
la partie correspondante, et le script de contrôle les vérifie.

| # | Objectif | Partie |
|---|---|---|
| O1 | **Agents** — écrire 4 agents : 1 agent principal qui orchestre, 3 sous-agents spécialisés, chacun avec un rôle unique et des permissions qui l'empêchent d'en sortir | 1 |
| O2 | **Skills** — écrire 2 skills qui portent une connaissance du projet, et les faire charger par les agents qui en ont besoin | 2 |
| O3 | **Commande** — écrire 1 commande personnalisée confiée à un sous-agent | 3 |
| O4 | **Spec Kit** — installer Spec Kit dans le projet, activer les commits automatiques, rédiger la constitution | 4 |
| O5 | **Feature 1** — livrer le catalogue des ouvrages en suivant le cycle spec → plan → tâches → code → contrôle → fusion | 5 |
| O6 | **Feature 2** — livrer les emprunts et retours par le même cycle, sans casser la feature 1 | 6 |

---

### Le projet de départ

```
mediatheque/
├── AGENTS.md          package, commandes Maven, conventions : lu par tous les agents
├── pom.xml            Spring Boot 4.2 · Java 21 · webmvc · validation · tests (à ne pas modifier)
├── .gitignore
└── src/
    ├── main/java/fr/formation/mediatheque/MediathequeApplication.java
    ├── main/resources/application.properties
    └── test/java/fr/formation/mediatheque/MediathequeApplicationTest.java
```

```bash
mvn -B -ntp test
# [INFO] Tests run: 1, Failures: 0, Errors: 0, Skipped: 0
# [INFO] BUILD SUCCESS
```

Le projet compile et ne fait rien. Il ne contient ni agent, ni skill, ni commande, ni Spec Kit :
tout cela est à construire.

### Le script de contrôle

```bash
../verification/verifier.sh --sans-build
```

Le script ne modifie rien et se lance à tout moment. Chaque ligne `[KO]` est un critère de
réussite pas encore atteint, avec un indice. Au départ, tout est `[KO]` : c'est la liste du
travail à faire. Sans `--sans-build`, il lance aussi les tests Maven.

---

## Partie 1 — Les agents (40 min) · objectif O1

### Ce qui est demandé

Créer 4 agents dans `.opencode/agents/`, et désigner l'agent par défaut dans `opencode.json`.

| Agent | Mode | Rôle | Doit pouvoir | Ne doit pas pouvoir |
|---|---|---|---|---|
| `sdd-architecte` | **principal**, agent par défaut | Reçoit toutes les commandes. Lance les hooks Git de Spec Kit. Délègue. Rédige lui-même `plan.md` et `tasks.md`. | Appeler `sdd-analyste` et `sdd-developpeur`. Écrire dans `specs/`. Lancer les scripts de `.specify/`, `mvn -B -ntp test` et les lectures Git. | Appeler un autre sous-agent. Écrire dans `src/`. Écrire `spec.md`. Taper `git init`, `git add`, `git commit`, `git checkout`. |
| `sdd-analyste` | **sous-agent** | Rédige la constitution et `spec.md`, en langage métier. | Écrire dans `.specify/memory/` et `specs/`. Lancer les scripts de `.specify/scripts/`. | Écrire dans `src/`. Écrire `plan.md`. Lancer une commande Git. |
| `sdd-developpeur` | **sous-agent** | Écrit les tests puis le code, en suivant le plan et les tâches. Coche les tâches. | Écrire dans `src/` et dans `tasks.md`. Lancer Maven. | Modifier `spec.md`, `plan.md`, la constitution, `pom.xml`. Committer. |
| `sdd-relecteur` | **sous-agent** | Contrôle que chaque exigence est couverte par un test. Constate, ne corrige pas. | Lire. | Modifier un fichier, quel qu'il soit. Lancer une commande shell. |

La colonne « Ne doit pas pouvoir » se traite par des **permissions**, pas seulement par une
phrase dans le prompt : une consigne peut être ignorée par le modèle, un outil refusé ne peut
pas être utilisé.

**Fermer l'écriture ne suffit pas si le shell reste ouvert.** Un agent à qui l'outil d'écriture
est refusé se rabat volontiers sur `cat > fichier` : le fichier est créé quand même. Le shell se
règle donc en **liste blanche** : tout interdire, puis autoriser les seules commandes dont le
rôle a besoin (les règles utiles sont en annexe A). Le relecteur n'en a aucune : c'est la
commande `/tracabilite` qui lui apporte les résultats déjà calculés. Indiquer aussi à chaque
agent, dans son prompt, à quoi son shell est limité : il perd moins d'essais à tenter des
commandes refusées.

### La délégation

Le prompt de `sdd-architecte` contient la règle d'aiguillage. C'est elle qui dispense de taper
`@agent` devant chaque commande.

| Commande lancée | Qui fait le travail de fond |
|---|---|
| `/speckit.constitution` | `sdd-analyste` |
| `/speckit.specify` | `sdd-analyste` |
| `/speckit.plan` | `sdd-architecte` lui-même |
| `/speckit.tasks` | `sdd-architecte` lui-même |
| `/speckit.implement` | `sdd-developpeur` |

**L'agent ne reçoit pas le nom de la commande.** Quand on tape `/speckit.plan …`, OpenCode
remplace la commande par le contenu de son fichier : l'agent reçoit un long texte qui commence
par « ## User Input » (ce qui a été tapé après la commande, parfois rien), puis des blocs de
hooks et une section « Outline ». Un tableau d'aiguillage « par nom de commande » ne suffit donc
pas : il faut dire à l'architecte comment reconnaître la commande. L'indice fiable : chaque
commande cite ses propres clés de hooks, `hooks.before_plan` et `hooks.after_plan` pour
`/speckit.plan`, et ainsi de suite.

Six consignes à écrire dans ce prompt, sans lesquelles la délégation se passe mal :

1. **Reconnaître la commande à son contenu**, par les clés de hooks qu'elle cite.
2. **Un « User Input » vide est normal** pour `/speckit.plan`, `/speckit.tasks` et
   `/speckit.implement` : la commande porte sur la feature en cours. Sans cette précision,
   l'architecte demande ce qu'on attend de lui au lieu d'exécuter.
3. **Les hooks Git restent à l'architecte.** Chaque commande Spec Kit commence et finit par un
   bloc de hooks (créer le dépôt, créer la branche, committer). L'architecte les exécute
   lui-même et précise au sous-agent de ne pas le faire.
4. **Un hook se lance par son script**, jamais par une commande Git tapée à la main
   (les trois scripts sont listés en annexe B).
5. **Le brief transmis au sous-agent est complet** : le fichier de commande à suivre
   (`.opencode/commands/speckit.<nom>.md`), le texte de l'utilisateur recopié mot pour mot,
   et le rapport attendu en retour. Un sous-agent démarre sans rien connaître de la conversation.
6. **Une commande qu'il traite lui-même se suit en entier** : hooks avant, toutes les étapes
   de l'Outline (scripts compris), hooks après. Un agent qui « sait déjà » écrire un plan a
   tendance à l'écrire directement et à sauter le reste : le fichier n'est alors ni créé à
   partir du modèle, ni committé.

Une septième, pour la partie 3 : quand le rapport d'un sous-agent qu'il n'a pas appelé lui
revient (celui du relecteur, lancé par `/tracabilite`), l'architecte le restitue et s'arrête.
Sans cette consigne, il lance lui-même des corrections que personne n'a demandées.

### Critères de réussite

```bash
opencode debug agents | grep -A12 '"id": "sdd-' | grep -E '"id"|"mode"'
# les 4 agents apparaissent, sdd-architecte en "primary", les 3 autres en "subagent"

../verification/verifier.sh --sans-build
# Partie 1 — Agents : toutes les lignes en [OK]
```

Puis un essai de comportement, dans OpenCode (`opencode`, puis quitter après la réponse) :

```
Crée le fichier src/main/java/fr/formation/mediatheque/Essai.java avec une classe vide.
```

L'agent par défaut est l'architecte : l'outil d'écriture lui est refusé
(`Permission denied: edit`), et il ne doit pas réussir autrement.

```bash
ls src/main/java/fr/formation/mediatheque/
# MediathequeApplication.java          ← et rien d'autre
```

---

## Partie 2 — Les skills (25 min) · objectif O2

### Ce qui est demandé

Un skill est une fiche de connaissance que l'agent charge **seulement quand il en a besoin**.
Sa description sert à l'agent pour décider de le charger : elle dit de quoi parle le skill et
dans quelle situation l'ouvrir.

Créer 2 skills dans `.opencode/skills/<nom>/SKILL.md`.

**Skill `tests-spring-boot-4`** — chargé par `sdd-developpeur` avant d'écrire des tests.
Connaissances à y mettre :

- Spring Boot 4 a déplacé `@AutoConfigureMockMvc` dans le package
  `org.springframework.boot.webmvc.test.autoconfigure`. L'ancien import
  (`org.springframework.boot.test.autoconfigure.web.servlet`) ne compile plus.
- Chaque test cite l'exigence qu'il vérifie : son `@DisplayName` commence par `NNN/FR-xxx`,
  où `NNN` est le numéro du dossier de la feature. Exemple :
  `@DisplayName("001/FR-003 : refuse un ouvrage dont l'ISBN est déjà présent")`.
  Deux features ont chacune leur `FR-001` : le préfixe lève l'ambiguïté.
- Le stockage est en mémoire : l'état doit être remis à zéro entre deux tests
  (`@DirtiesContext(classMode = ClassMode.BEFORE_EACH_TEST_METHOD)` sur la classe de test).
- La commande de test est `mvn -B -ntp test`, sans `-q` qui masque la ligne `Tests run:`.

**Skill `erreurs-api`** — chargé par `sdd-architecte` avant de rédiger un contrat d'API, et par
`sdd-developpeur` avant de coder un cas d'erreur. Connaissances à y mettre :

- Trois codes d'erreur et pas d'autre : **400** entrée invalide, **404** ressource inconnue,
  **409** règle métier violée.
- Toute erreur renvoie un corps `application/problem+json` avec un champ `detail` non vide,
  en français.
- Une erreur de validation (`@Valid`) est levée par Spring avant le contrôleur. Par défaut elle
  sort en 400 **sans** corps `problem+json`. Pour l'obtenir, la classe `@RestControllerAdvice`
  du projet hérite de `ResponseEntityExceptionHandler`. Il n'y a qu'une seule classe de ce type
  pour tout le projet.

Puis compléter les prompts de `sdd-developpeur` et de `sdd-architecte` pour qu'ils chargent
ces skills au bon moment.

### Critères de réussite

```bash
../verification/verifier.sh --sans-build
# Partie 2 — Skills : toutes les lignes en [OK]
```

L'effet réel des skills se constate aux parties 5 et 6 : pendant `/speckit.implement`, le
chargement de chaque skill apparaît dans la session du développeur, et le code produit respecte
les règles qu'ils contiennent.

---

## Partie 3 — La commande personnalisée (15 min) · objectif O3

### Ce qui est demandé

Créer la commande `/tracabilite` dans `.opencode/commands/tracabilite.md`.

- Elle est **confiée à `sdd-relecteur`** par l'en-tête de la commande : c'est une seconde façon
  d'atteindre un sous-agent, sans passer par la délégation de l'architecte.
- Elle fournit au relecteur, déjà collectés par des commandes shell : un relevé de couverture
  (ci-dessous), les lignes `FR-xxx` des specs, les `@DisplayName` des tests, le résultat du build.
- Elle accepte un argument libre (un point d'attention), qui peut rester vide.

Le relevé de couverture est fourni : il se calcule, il ne se devine pas. Pour chaque exigence
de chaque spec, il cherche un test dont le `@DisplayName` commence par `NNN/FR-xxx`.

```
!`for d in specs/*/; do n=$(basename "$d" | cut -c1-3); for fr in $(grep -o 'FR-[0-9][0-9][0-9]' "$d/spec.md" | sort -u); do if grep -rq "@DisplayName(\"$n/$fr" src/test/java; then echo "$n/$fr COUVERT"; else echo "$n/$fr NON COUVERT"; fi; done; done`
```

Le relecteur rend, pour chaque feature, un tableau exigence → tests qui la citent → statut,
puis une dernière ligne qui vaut exactement `VERDICT : CONFORME` ou `VERDICT : NON CONFORME`.
Cette forme de réponse s'écrit dans le prompt de `sdd-relecteur`, pas dans la commande. Son
prompt précise aussi que le relevé fait foi : sans cette consigne, le même agent rend un
verdict différent d'une exécution à l'autre sur le même projet.

### Critères de réussite

```bash
../verification/verifier.sh --sans-build
# Partie 3 — Commande personnalisée : toutes les lignes en [OK]
```

La commande s'essaie réellement à la fin de la partie 5, quand il existe une spec et des tests.

---

## Partie 4 — Spec Kit (25 min) · objectif O4

### 4.1 Installer Spec Kit dans le projet

```bash
specify init --here --force --integration opencode --extension git --script sh
```

L'option `--integration opencode` est indispensable : sans elle, Spec Kit vise un autre outil
et ne crée pas les commandes `/speckit.*` pour OpenCode.

Critères de réussite :

```bash
ls .opencode/commands/ | grep -c "^speckit\."
# 14

ls .opencode/agents/ .opencode/skills/
# vos 4 agents et vos 2 skills sont toujours là : specify init ne les touche pas
```

### 4.2 Activer les commits automatiques

Objectif : après la constitution, la spec, le plan et l'implémentation, le commit se fait sans
question et apparaît dans `git log`. Deux réglages sont nécessaires, dans deux fichiers :

| Fichier | Réglage | Ce qu'il décide |
|---|---|---|
| `.specify/extensions.yml` | `optional: false` sur les hooks `after_constitution`, `after_specify`, `after_plan`, `after_implement` | L'agent lance le hook sans demander confirmation |
| `.specify/extensions/git/git-config.yml` | `enabled: true` sur les mêmes quatre événements | Le script de commit accepte de committer |

Un seul des deux réglages ne produit aucun commit. Sur une ligne `enabled: true`, ne rien
écrire à la suite (pas de commentaire) : le script lirait autre chose que `true`.

Critère de réussite : les 8 lignes `extensions.yml` et `git-config.yml` du script de contrôle
sont en `[OK]`.

### 4.3 Rédiger la constitution

Dans OpenCode (`opencode`), taper la commande telle quelle, puis quitter quand elle est terminée :

```
/speckit.constitution Projet « Médiathèque ». 5 principes :
I.   Tests d'abord (non négociable) : chaque exigence FR-xxx d'une spec est vérifiée par au moins
     un test automatisé dont le @DisplayName commence par « NNN/FR-xxx », NNN étant le numéro
     de la feature (exemple : « 001/FR-003 : … »).
II.  Simplicité : stockage en mémoire, aucune dépendance ajoutée au pom.xml fourni.
III. Contrat d'API explicite : endpoints et codes HTTP écrits dans plan.md avant d'être codés ;
     entrée invalide → 400, ressource inconnue → 404, règle métier violée → 409 ; toute erreur
     renvoie un corps application/problem+json avec un champ « detail ».
IV.  Rien sans spécification : aucun comportement n'est ajouté au code sans exigence dans une spec.
V.   Non-régression : une feature n'est terminée que si les tests de toutes les features
     précédentes restent verts.
Socle : Java 21, Spring Boot 4.2, Maven ; build vert avant tout commit.
Gouvernance : toute modification incrémente la version (SemVer).
```

Critères de réussite :

```bash
git log --oneline
# xxxxxxx [Spec Kit] Add project constitution
# xxxxxxx [Spec Kit] Initial commit

git branch --show-current
# main

grep "^### " .specify/memory/constitution.md
# les 5 principes
```

À observer pendant l'exécution : l'architecte lance le script qui crée le dépôt, appelle
`sdd-analyste` (l'appel du sous-agent s'affiche), puis lance le script de commit.

> Entre deux commandes Spec Kit, quitter OpenCode et le relancer. Chaque commande charge un long
> prompt : une session neuve évite d'empiler le contexte des étapes précédentes.

---

## Partie 5 — Feature 1 : le catalogue des ouvrages (35 min) · objectif O5

### Le besoin

À donner à `/speckit.specify`. C'est un besoin métier : il ne contient aucun terme technique,
et la spec produite ne doit pas en contenir non plus.

```
/speckit.specify Un bibliothécaire tient le catalogue des ouvrages de la médiathèque.
Il peut ajouter un ouvrage : le titre et l'auteur sont obligatoires, ainsi qu'un ISBN de 13 chiffres.
Deux ouvrages ne peuvent pas porter le même ISBN : le second ajout est refusé.
Il peut consulter la liste des ouvrages et la fiche d'un ouvrage.
Chaque fiche indique si l'ouvrage est disponible ; un ouvrage qui vient d'être ajouté est disponible.
Chaque règle doit être vérifiable par un test automatisé.
Hors périmètre : modification et suppression d'un ouvrage, recherche, authentification, emprunts.
```

### Le contrat d'API imposé

À donner à `/speckit.plan`. Des tests d'acceptation que les agents ne voient pas vérifient ce
contrat à la lettre.

```
/speckit.plan Socle imposé : pom.xml fourni (Java 21, Spring Boot 4.2, Spring MVC, Bean Validation),
aucune dépendance ajoutée, stockage en mémoire.
Package fr.formation.mediatheque ; classe principale MediathequeApplication.
Contrat d'API (JSON) :
- POST /ouvrages {"titre","auteur","isbn"} → 201 {"id","titre","auteur","isbn","disponible":true}
  id entier attribué par le système à partir de 1
  titre ou auteur vide, isbn absent ou différent de 13 chiffres → 400 ; isbn déjà présent → 409
- GET /ouvrages → 200, liste triée par id
- GET /ouvrages/{id} → 200 ; id inconnu → 404
Erreurs : corps application/problem+json avec le champ "detail".
Tests : @SpringBootTest + MockMvc.
```

### Le cycle à dérouler

Une commande par session OpenCode, dans cet ordre.

| # | Commande | Qui travaille | Livrable | Commit attendu |
|---|---|---|---|---|
| 1 | `/speckit.specify` + le besoin | architecte → `sdd-analyste` | `specs/001-…/spec.md`, sur une nouvelle branche `001-…` | `[Spec Kit] Add specification` |
| 2 | `/speckit.plan` + le contrat | architecte seul | `specs/001-…/plan.md` | `[Spec Kit] Add implementation plan` |
| 3 | `/speckit.tasks` | architecte seul | `specs/001-…/tasks.md` | aucun (part avec le suivant) |
| 4 | `/speckit.implement` | architecte → `sdd-developpeur` | code et tests dans `src/`, tâches cochées | `[Spec Kit] Implementation progress` |
| 5 | `/tracabilite` | `sdd-relecteur` | tableau + verdict, aucun fichier modifié | aucun |
| 6 | fusion dans `main` (à la main) | vous | — | commit de fusion |

`/speckit.tasks` est obligatoire : `/speckit.implement` s'arrête si `tasks.md` n'existe pas.

Si `/tracabilite` rend `VERDICT : NON CONFORME`, la feature n'est pas terminée. Relancer
`/speckit.implement` en lui donnant le constat du relecteur (les exigences non couvertes, les
tests mal nommés), puis `/tracabilite` à nouveau, jusqu'au verdict `CONFORME`. Après le rapport
du relecteur, l'architecte peut poser une question sur la suite à donner : y répondre, ou
quitter la session et relancer la commande voulue.

Le nom de la branche est choisi par le modèle à partir du besoin (`001-catalogue-ouvrages`,
`001-book-catalog`…). Seul le préfixe `001-` est garanti.

```bash
# étape 6
BRANCHE=$(git branch --show-current)
git checkout main
git merge --no-ff "$BRANCHE" -m "feat: catalogue des ouvrages"
```

### Critères de réussite

- La spec contient des exigences numérotées `FR-001`, `FR-002`… et aucun vocabulaire technique.
- Le plan reprend le contrat imposé, avec les codes d'erreur de chaque endpoint.
- Chaque exigence est citée par au moins un test nommé `001/FR-xxx : …`.
- `/tracabilite` se termine par `VERDICT : CONFORME`, et `git status` ne montre aucun
  changement après son passage.
- `mvn -B -ntp test` est vert.
- La branche `001-…` est fusionnée dans `main`.

```bash
../verification/verifier.sh
# Parties 1 à 5 : toutes les lignes en [OK]
```

---

## Partie 6 — Feature 2 : les emprunts et les retours (35 min) · objectif O6

La feature 2 s'appuie sur le code de la feature 1 et **modifie son comportement** : un ouvrage
emprunté n'est plus disponible. C'est le cas où un agent risque de casser ce qui marchait.

Repartir de `main`, feature 1 fusionnée.

### Le besoin

```
/speckit.specify Un bibliothécaire enregistre les emprunts des adhérents.
Un adhérent, identifié par son nom, emprunte un ouvrage du catalogue : l'ouvrage devient indisponible.
Un ouvrage déjà emprunté ne peut pas être emprunté une seconde fois.
Un adhérent ne peut pas avoir plus de 3 emprunts en cours.
Le bibliothécaire enregistre le retour d'un ouvrage : l'ouvrage redevient disponible et l'emprunt
n'est plus en cours. Un emprunt déjà rendu ne peut pas être rendu une seconde fois.
Il peut consulter les emprunts en cours d'un adhérent.
Chaque règle doit être vérifiable par un test automatisé.
Hors périmètre : dates de retour, pénalités, réservations, gestion des adhérents.
```

### Le contrat d'API imposé

```
/speckit.plan Même socle que la feature 001, dont le code existe déjà et doit être réutilisé.
Contrat d'API (JSON) :
- POST /emprunts {"ouvrageId","adherent"} → 201 {"id","ouvrageId","adherent","rendu":false}
  adherent vide ou ouvrageId absent → 400 ; ouvrage inconnu → 404 ;
  ouvrage déjà emprunté → 409 ; adhérent ayant déjà 3 emprunts en cours → 409
- POST /emprunts/{id}/retour → 200 {"id","ouvrageId","adherent","rendu":true}
  emprunt inconnu → 404 ; emprunt déjà rendu → 409
- GET /emprunts?adherent=<nom> → 200, emprunts en cours de l'adhérent, triés par id
- GET /ouvrages/{id} : "disponible" vaut false tant que l'ouvrage est emprunté, true après le retour
Erreurs : corps application/problem+json avec le champ "detail".
Tests : @SpringBootTest + MockMvc ; les tests de la feature 001 restent verts.
```

### Le cycle à dérouler

Le même qu'à la partie 5, sur une branche `002-…` : `/speckit.specify`, `/speckit.plan`,
`/speckit.tasks`, `/speckit.implement`, `/tracabilite`, puis la fusion :

```bash
BRANCHE=$(git branch --show-current)
git checkout main
git merge --no-ff "$BRANCHE" -m "feat: emprunts et retours"
```

### Critères de réussite

- Les mêmes qu'à la partie 5, avec des tests nommés `002/FR-xxx : …`.
- Les tests `001/FR-xxx` existent toujours et sont verts : aucun n'a été supprimé ni désactivé.
- `/tracabilite` rend un tableau par feature et se termine par `VERDICT : CONFORME`.
- Le projet ne contient toujours qu'**une seule** classe `@RestControllerAdvice`.

```bash
grep -rl "@RestControllerAdvice" src/main/java | wc -l
# 1

git log --oneline --graph
# deux branches fusionnées dans main, la constitution en dessous

../verification/verifier.sh
# Bilan : 0 restant
```

---

## Bilan (10 min)

```bash
../verification/verifier.sh
```

Le script contrôle l'organisation et la traçabilité. Les tests d'acceptation, eux, vérifient le
contrat d'API de l'extérieur : ils sont lancés à la fin, sur le projet tel qu'il a été livré.
Un projet peut être conforme pour le script et pour `/tracabilite`, et échouer sur un test
d'acceptation : les deux ne mesurent pas la même chose.

### Questions

1. Dans quel fichier se trouve la décision « un ISBN en double renvoie 409 » ? Qui l'a écrite,
   et qui n'avait pas le droit de la changer ?
2. Qu'est-ce qui empêche réellement `sdd-analyste` d'écrire du Java : son prompt ou ses
   permissions ? Comment le démontrer ?
3. Le skill `erreurs-api` est chargé par deux agents. Qu'aurait-on perdu en recopiant son
   contenu dans le prompt de chacun ?
4. `/tracabilite` annonce `CONFORME`. Qu'est-ce que ce verdict garantit, et qu'est-ce qu'il ne
   garantit pas ?
5. Le client veut porter la limite de 3 à 5 emprunts. Quels fichiers changent, dans quel ordre,
   et par quelles commandes ?

---

## Annexe A — Rappels de syntaxe OpenCode 2.2

### Agent : `.opencode/agents/<identifiant>.md`

L'identifiant de l'agent est le nom du fichier. L'en-tête configure l'agent, le corps est son
prompt système.

```markdown
---
description: Une phrase qui dit ce que fait l'agent et quand faire appel à lui.
mode: primary            # primary = utilisable directement ; subagent = appelé par un autre agent
steps: 40                # nombre maximal d'étapes avant arrêt
permissions:
  - { action: edit,     resource: "*",         effect: deny  }
  - { action: edit,     resource: "*docs/*",   effect: allow }
  - { action: shell,    resource: "*git push*", effect: deny }
  - { action: subagent, resource: "*",         effect: deny  }
  - { action: subagent, resource: "relecteur", effect: allow }
---
Tu es …
```

- `action` : `edit` (écrire un fichier), `shell` (lancer une commande), `subagent` (appeler un
  sous-agent), `skill` (charger un skill), `read`…
- `resource` : un motif. Pour `edit`, le chemin du fichier ; pour `shell`, la commande ; pour
  `subagent`, l'identifiant de l'agent. `*` remplace n'importe quelle suite de caractères.
- `effect` : `allow`, `deny` ou `ask`.
- **La dernière règle qui correspond l'emporte.** On écrit donc d'abord l'interdiction générale,
  puis les exceptions.

Trois règles propres au shell :

- **Une commande composée est contrôlée morceau par morceau.** Pour
  `cd projet && mvn -B -ntp test 2>&1 | tail -40`, OpenCode vérifie séparément `cd projet`,
  `mvn -B -ntp test 2>&1` et `tail -40` : un seul morceau refusé fait refuser le tout. Une liste
  blanche autorise donc aussi `cd *` et les utilitaires de fin de ligne (`head*`, `tail*`,
  `grep*`, `wc*`).
- **Ancrer les motifs au début** : `mvn *`, pas `*mvn *`. Un motif qui commence par `*`
  correspond aussi à `cat > fichier << EOF … mvn … EOF`, et laisse passer l'écriture.
- **Refuser les redirections en dernier** : `{ action: shell, resource: "*> *", effect: deny }`
  bloque `echo … > fichier` tout en laissant passer `2>&1`.

Liste blanche type :

```yaml
  - { action: shell, resource: "*",                         effect: deny  }
  - { action: shell, resource: "cd *",                      effect: allow }
  - { action: shell, resource: "mvn -B -ntp *",             effect: allow }
  - { action: shell, resource: ".specify/scripts/bash/*",   effect: allow }
  - { action: shell, resource: "git status*",               effect: allow }
  - { action: shell, resource: "tail*",                     effect: allow }
  - { action: shell, resource: "*> *",                      effect: deny  }
```

Agent par défaut, dans `opencode.json` à la racine du projet :

```json
{
  "$schema": "https://opencode.ai/config.json",
  "default_agent": "identifiant-de-l-agent"
}
```

Contrôler ce qu'OpenCode a réellement compris : `opencode debug agents`. C'est cette sortie
qui fait foi, pas le fichier : après chaque modification d'un agent, vérifier qu'elle y apparaît.

### Skill : `.opencode/skills/<nom>/SKILL.md`

```markdown
---
name: nom-du-skill
description: De quoi parle le skill et dans quelle situation le charger. C'est la seule partie que l'agent voit avant de décider de l'ouvrir.
---

# Contenu du skill : règles, exemples de code, commandes
```

`name` reprend le nom du dossier. Un agent charge un skill quand sa description correspond à la
tâche ; on peut aussi le lui demander explicitement dans son prompt (« avant d'écrire un test,
charge le skill … »).

### Commande : `.opencode/commands/<nom>.md`

Le nom du fichier donne le nom de la commande (`resume.md` → `/resume`). Le corps est le prompt
envoyé à l'agent.

```markdown
---
description: Ce que fait la commande, affiché dans la liste des commandes
agent: identifiant-de-l-agent     # l'agent qui exécute la commande
subagent: true                    # l'exécuter dans une session séparée
---

Consigne donnée à l'agent.

Sortie d'une commande shell, insérée dans le prompt avant l'envoi :
!`git status --short`

Texte tapé après le nom de la commande : $ARGUMENTS
```

## Annexe B — Rappels Spec Kit 1.3.0

| Commande | Produit | Fichier |
|---|---|---|
| `/speckit.constitution` | les règles du projet, une fois pour toutes | `.specify/memory/constitution.md` |
| `/speckit.specify` | le besoin, en langage métier | `specs/NNN-…/spec.md` |
| `/speckit.plan` | la solution technique, le contrat d'API | `specs/NNN-…/plan.md` |
| `/speckit.tasks` | le découpage en tâches à cocher | `specs/NNN-…/tasks.md` |
| `/speckit.implement` | le code et les tests | `src/` |

Chaque commande est un fichier `.opencode/commands/speckit.<nom>.md` : un long prompt qui dit à
l'agent quoi lire, dans quel ordre et quoi produire. Il encadre le travail par des hooks,
déclarés dans `.specify/extensions.yml`.

| Hook | Script lancé | Effet |
|---|---|---|
| `before_constitution` → `speckit.git.initialize` | `.specify/extensions/git/scripts/bash/initialize-repo.sh` | crée le dépôt et le commit initial |
| `before_specify` → `speckit.git.feature` | `.specify/extensions/git/scripts/bash/create-new-feature-branch.sh --json --short-name "<nom-court>" "<description>"` | crée la branche `NNN-…` |
| `after_…` → `speckit.git.commit` | `.specify/extensions/git/scripts/bash/auto-commit.sh <événement>` (ex. `after_specify`) | committe, si l'événement est activé dans `git-config.yml` |

## Annexe C — En cas de blocage

| Symptôme | Cause probable | Remède |
|---|---|---|
| `/speckit.…` n'existe pas dans OpenCode | `specify init` lancé sans `--integration opencode` | relancer `specify init` avec l'option |
| La commande est traitée comme une simple phrase | elle a été passée en argument de `opencode run`, qui ne développe pas les commandes | la taper dans l'interface d'OpenCode |
| Un fichier apparaît là où l'agent n'a pas le droit d'écrire | il est passé par une redirection shell | fermer son shell, ou le passer en liste blanche (partie 1) |
| Aucun commit après une étape | un des deux réglages de la partie 4.2 manque, ou un commentaire suit `enabled: true` | corriger, puis lancer le script `auto-commit.sh <événement>` à la main |
| Le dépôt Git n'est pas créé | le projet est dans un dossier déjà versionné | déplacer le projet (voir « Dossier de travail ») |
| L'architecte écrit la spec lui-même | la règle d'aiguillage manque dans son prompt, ou il a le droit d'écrire `spec.md` | compléter le prompt, ajouter la règle `deny` |
| Un agent modifié se comporte comme avant | OpenCode garde en mémoire la configuration du dossier | comparer le fichier à `opencode debug agents` ; s'ils diffèrent, quitter OpenCode puis `opencode service restart` |
| `Unknown agent` à l'appel d'un sous-agent | le nom du fichier de l'agent ne correspond pas, ou l'appel n'est pas autorisé | `opencode debug agents`, règle `subagent … allow` |
| `/speckit.implement` s'arrête sur `tasks.md not found` | `/speckit.tasks` n'a pas été lancé | le lancer |
| Un sous-agent refuse d'écrire un fichier légitime | motif de permission trop étroit | lire le message de refus, élargir le motif `edit` |
| Build rouge après `/speckit.implement` | le développeur a rendu la main trop tôt | relancer `/speckit.implement` en citant les tests en échec |
| `plan.md` ou `tasks.md` écrit mais pas committé | l'architecte a sauté les hooks « après » | compléter son prompt (consigne 6 de la partie 1), puis lancer `auto-commit.sh after_plan` à la main |

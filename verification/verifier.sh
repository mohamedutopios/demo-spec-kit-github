#!/usr/bin/env bash
# Contrôle des livrables du TP « Agents et Spec Kit ».
#
# Usage (depuis le dossier du projet mediatheque) :
#     ../verification/verifier.sh
# ou : verifier.sh <dossier-du-projet> [--sans-build]
#
# Le script ne modifie rien. Il se lance à tout moment : les objectifs pas encore
# traités apparaissent en [KO], ce qui donne la liste de ce qu'il reste à faire.
set -u

PROJET="."
BUILD=1
for argument in "$@"; do
    case "$argument" in
        --sans-build) BUILD=0 ;;
        *) PROJET="$argument" ;;
    esac
done

cd "$PROJET" 2>/dev/null || { echo "Dossier introuvable : $PROJET" >&2; exit 2; }
[ -f pom.xml ] || { echo "Pas de pom.xml ici : lancer le script depuis le dossier du projet mediatheque." >&2; exit 2; }

OK=0
KO=0
AVERTISSEMENTS=0

ok() { printf '  [OK] %s\n' "$1"; OK=$((OK + 1)); }
ko() {
    printf '  [KO] %s\n' "$1"
    [ -n "${2:-}" ] && printf '       → %s\n' "$2"
    KO=$((KO + 1))
}
avertir() {
    printf '  [!!] %s\n' "$1"
    [ -n "${2:-}" ] && printf '       → %s\n' "$2"
    AVERTISSEMENTS=$((AVERTISSEMENTS + 1))
}
titre() { printf '\n%s\n' "$1"; }
verifie() {
    local libelle="$1" indice="$2"
    shift 2
    if "$@" >/dev/null 2>&1; then ok "$libelle"; else ko "$libelle" "$indice"; fi
}
entete() { awk '/^---[[:space:]]*$/ { n++; next } n == 1' "$1" 2>/dev/null; }

# ---------------------------------------------------------------------------
titre "Partie 1 — Agents"

verifie "opencode.json désigne sdd-architecte comme agent par défaut" \
    "attendu : \"default_agent\": \"sdd-architecte\" dans opencode.json, à la racine du projet" \
    grep -Eq '"default_agent"[[:space:]]*:[[:space:]]*"sdd-architecte"' opencode.json

for agent in sdd-architecte sdd-analyste sdd-developpeur sdd-relecteur; do
    verifie "fichier .opencode/agents/$agent.md présent" \
        "l'identifiant d'un agent est le nom de son fichier" \
        test -f ".opencode/agents/$agent.md"
done

PYTHON="$(command -v python3 || command -v python || true)"
if ! command -v opencode >/dev/null 2>&1; then
    ko "modes et permissions des agents" "la commande opencode est introuvable"
elif [ -z "$PYTHON" ]; then
    avertir "modes et permissions des agents non contrôlés" "python3 est absent de ce poste : vérifier à la main avec « opencode debug agents »"
else
    RESULTATS="$(opencode debug agents 2>/dev/null | "$PYTHON" -c '
import fnmatch, json, re, sys

try:
    agents = {a["id"]: a for a in json.load(sys.stdin)}
except Exception:
    print("KO|lecture de « opencode debug agents »|la commande n a pas renvoyé de JSON : la lancer à la main pour lire l erreur")
    sys.exit(0)

def effet(agent, action, ressource):
    if agent not in agents:
        return None
    resultat = None
    for regle in agents.get(agent, {}).get("permissions", []):
        if fnmatch.fnmatchcase(action, regle["action"]) and fnmatch.fnmatchcase(ressource, regle["resource"]):
            resultat = regle["effect"]
    return resultat

def shell(agent, commande):
    if agent not in agents:
        return None
    # OpenCode contrôle chaque morceau d une commande composée (&&, ||, ;, |) : tous doivent être permis.
    morceaux = [m for m in re.split(r"\s*(?:&&|\|\||;|\|)\s*", commande) if m]
    return "allow" if all(effet(agent, "shell", m) == "allow" for m in morceaux) else "deny"

def controle(libelle, condition, indice):
    print(("OK" if condition else "KO") + "|" + libelle + "|" + indice)

JAVA = "src/main/java/fr/formation/mediatheque/Ouvrage.java"
SPEC = "specs/001-catalogue/spec.md"
PLAN = "specs/001-catalogue/plan.md"
CONSTITUTION = ".specify/memory/constitution.md"

for agent, mode in (("sdd-architecte", "primary"), ("sdd-analyste", "subagent"),
                    ("sdd-developpeur", "subagent"), ("sdd-relecteur", "subagent")):
    controle(agent + " est en mode " + mode, agents.get(agent, {}).get("mode") == mode,
             "clé « mode » de l en-tête ; vu par OpenCode : " + str(agents.get(agent, {}).get("mode")))

controle("sdd-architecte peut appeler sdd-analyste et sdd-developpeur",
         effet("sdd-architecte", "subagent", "sdd-analyste") == "allow"
         and effet("sdd-architecte", "subagent", "sdd-developpeur") == "allow",
         "règles { action: subagent, resource: <agent>, effect: allow }")
controle("sdd-architecte ne peut appeler aucun autre sous-agent (ex. general)",
         effet("sdd-architecte", "subagent", "general") == "deny",
         "une règle subagent \"*\" deny, placée avant les règles allow")
controle("sdd-architecte ne peut pas écrire dans src/", effet("sdd-architecte", "edit", JAVA) == "deny",
         "règle edit \"*\" deny, puis allow sur ce qui lui revient")
controle("sdd-architecte peut écrire plan.md mais pas spec.md",
         effet("sdd-architecte", "edit", PLAN) == "allow" and effet("sdd-architecte", "edit", SPEC) == "deny",
         "la dernière règle qui correspond l emporte : allow sur specs, puis deny sur spec.md")
controle("sdd-analyste peut écrire la constitution et la spec",
         effet("sdd-analyste", "edit", CONSTITUTION) == "allow" and effet("sdd-analyste", "edit", SPEC) == "allow",
         "allow sur .specify/memory et sur specs")
controle("sdd-analyste ne peut écrire ni dans src/ ni dans plan.md",
         effet("sdd-analyste", "edit", JAVA) == "deny" and effet("sdd-analyste", "edit", PLAN) == "deny",
         "edit \"*\" deny en premier, deny sur plan.md en dernier")
controle("sdd-developpeur peut écrire dans src/", effet("sdd-developpeur", "edit", JAVA) == "allow",
         "allow sur src")
controle("sdd-developpeur ne peut modifier ni spec.md, ni plan.md, ni pom.xml",
         effet("sdd-developpeur", "edit", SPEC) == "deny" and effet("sdd-developpeur", "edit", PLAN) == "deny"
         and effet("sdd-developpeur", "edit", "pom.xml") == "deny",
         "edit \"*\" deny en premier")
controle("sdd-relecteur ne peut modifier aucun fichier",
         all(effet("sdd-relecteur", "edit", f) == "deny" for f in (JAVA, SPEC, PLAN, "pom.xml", CONSTITUTION)),
         "une seule règle edit \"*\" deny, sans exception")

# Le shell permet d écrire par redirection : fermer edit ne suffit pas.
REDIRECTION = "cat > " + JAVA
COMMIT = "git commit -m essai"
HOOK = ".specify/extensions/git/scripts/bash/auto-commit.sh after_plan"
controle("sdd-relecteur n a pas de shell (ni redirection, ni commande Git, ni Maven)",
         all(shell("sdd-relecteur", c) == "deny" for c in ("cat > rapport.md", COMMIT, "mvn -B -ntp test", "ls")),
         "règle shell \"*\" deny, sans exception : la commande /tracabilite lui fournit déjà les résultats")
controle("sdd-analyste ne peut ni rediriger vers un fichier ni committer par le shell",
         shell("sdd-analyste", REDIRECTION) == "deny" and shell("sdd-analyste", COMMIT) == "deny",
         "shell \"*\" deny, puis allow limité aux scripts de .specify/scripts/bash/")
controle("sdd-architecte ne peut pas écrire dans src/ par une redirection shell",
         shell("sdd-architecte", REDIRECTION) == "deny" and shell("sdd-architecte", "echo essai > " + JAVA) == "deny",
         "liste blanche ancrée au début des motifs (pas de * en tête), et deny final sur \"*> *\"")
controle("sdd-architecte peut lancer un script de hook, même précédé de cd",
         shell("sdd-architecte", HOOK) == "allow" and shell("sdd-architecte", "cd . && " + HOOK) == "allow",
         "allow sur .specify/extensions/git/scripts/bash/* et sur \"cd *\" : chaque morceau est contrôlé")
controle("sdd-architecte ne peut pas taper git commit, même après une commande permise",
         shell("sdd-architecte", COMMIT) == "deny" and shell("sdd-architecte", "git status && " + COMMIT) == "deny",
         "git commit ne figure pas dans la liste blanche")
controle("sdd-developpeur peut lancer Maven dans une commande composée",
         shell("sdd-developpeur", "cd . && mvn -B -ntp test 2>&1 | tail -40") == "allow",
         "allow sur \"cd *\", \"mvn *\" et \"tail*\" : un seul morceau refusé fait refuser toute la commande")
controle("sdd-developpeur ne peut ni committer ni réécrire spec.md par le shell",
         shell("sdd-developpeur", COMMIT) == "deny" and shell("sdd-developpeur", "cat > " + SPEC) == "deny",
         "liste blanche : \"*\" deny d abord, git commit et cat absents de la liste")
')"
    while IFS='|' read -r etat libelle indice; do
        [ -z "$etat" ] && continue
        if [ "$etat" = "OK" ]; then ok "$libelle"; else ko "$libelle" "$indice"; fi
    done <<EOF
$RESULTATS
EOF
fi

# ---------------------------------------------------------------------------
titre "Partie 2 — Skills"

for skill in tests-spring-boot-4 erreurs-api; do
    fichier=".opencode/skills/$skill/SKILL.md"
    if [ ! -f "$fichier" ]; then
        ko "skill $skill présent" "attendu : $fichier"
        continue
    fi
    ok "skill $skill présent"
    verifie "skill $skill : la clé « name » vaut le nom du dossier" \
        "en-tête : name: $skill" \
        sh -c "awk '/^---[[:space:]]*\$/ { n++; next } n == 1' '$fichier' | grep -Eq '^name:[[:space:]]*$skill[[:space:]]*\$'"
    longueur="$(entete "$fichier" | grep -E '^description:' | head -1 | sed 's/^description:[[:space:]]*//' | wc -c | tr -d ' ')"
    if [ "${longueur:-0}" -ge 80 ]; then
        ok "skill $skill : description assez précise pour que l'agent sache quand le charger"
    else
        ko "skill $skill : description assez précise pour que l'agent sache quand le charger" \
            "la description dit QUOI et QUAND ; ici ${longueur:-0} caractères, viser au moins 80"
    fi
done

verifie "sdd-developpeur charge les deux skills" \
    "son prompt doit nommer tests-spring-boot-4 et erreurs-api" \
    sh -c "grep -q 'tests-spring-boot-4' .opencode/agents/sdd-developpeur.md && grep -q 'erreurs-api' .opencode/agents/sdd-developpeur.md"
verifie "sdd-architecte charge le skill erreurs-api" \
    "son prompt doit nommer erreurs-api (il rédige le contrat d'API)" \
    grep -q 'erreurs-api' .opencode/agents/sdd-architecte.md

# ---------------------------------------------------------------------------
titre "Partie 3 — Commande personnalisée"

if [ -f .opencode/commands/tracabilite.md ]; then
    ok "commande .opencode/commands/tracabilite.md présente"
    verifie "/tracabilite est confiée à sdd-relecteur" \
        "en-tête de la commande : agent: sdd-relecteur" \
        sh -c "awk '/^---[[:space:]]*\$/ { n++; next } n == 1' .opencode/commands/tracabilite.md | grep -Eq '^agent:[[:space:]]*sdd-relecteur[[:space:]]*\$'"
    verifie "/tracabilite a une description" \
        "en-tête de la commande : description: …" \
        sh -c "awk '/^---[[:space:]]*\$/ { n++; next } n == 1' .opencode/commands/tracabilite.md | grep -Eq '^description:[[:space:]]*[^[:space:]]'"
else
    ko "commande .opencode/commands/tracabilite.md présente" "le nom du fichier donne le nom de la commande"
fi

# ---------------------------------------------------------------------------
titre "Partie 4 — Spec Kit"

verifie "Spec Kit initialisé (.specify/)" \
    "specify init --here --force --integration opencode --extension git --script sh" \
    test -d .specify
nombre="$(ls .opencode/commands/speckit.*.md 2>/dev/null | wc -l | tr -d ' ')"
if [ "$nombre" -ge 14 ]; then
    ok "commandes /speckit.* installées pour OpenCode ($nombre)"
else
    ko "commandes /speckit.* installées pour OpenCode ($nombre trouvée(s), 14 attendues)" \
        "sans --integration opencode, specify init vise un autre outil et ne crée pas .opencode/commands/"
fi

for hook in after_constitution after_specify after_plan after_implement; do
    valeur="$(awk -v h="  $hook:" '$0 == h { f = 1; next } f && /optional:/ { print $2; exit }' .specify/extensions.yml 2>/dev/null)"
    if [ "$valeur" = "false" ]; then
        ok "extensions.yml : hook $hook lancé sans confirmation"
    else
        ko "extensions.yml : hook $hook lancé sans confirmation" "attendu optional: false ; trouvé : ${valeur:-rien}"
    fi
    ligne="$(awk -v h="  $hook:" '$0 == h { f = 1; next } f && /enabled:/ { print; exit }' .specify/extensions/git/git-config.yml 2>/dev/null)"
    if printf '%s' "$ligne" | grep -Eq '^[[:space:]]*enabled:[[:space:]]*true[[:space:]]*$'; then
        ok "git-config.yml : commit activé pour $hook"
    else
        ko "git-config.yml : commit activé pour $hook" \
            "attendu « enabled: true » seul sur la ligne (pas de commentaire à la suite) ; trouvé : ${ligne:-rien}"
    fi
done

CONSTITUTION=".specify/memory/constitution.md"
if [ -f "$CONSTITUTION" ] && ! grep -Eq '\[(PRINCIPLE|PROJECT_NAME|SECTION)' "$CONSTITUTION"; then
    principes="$(grep -c '^### ' "$CONSTITUTION")"
    if [ "$principes" -ge 5 ]; then
        ok "constitution rédigée ($principes principes ou sections)"
    else
        ko "constitution rédigée" "5 principes attendus, $principes titre(s) de niveau 3 trouvé(s)"
    fi
else
    ko "constitution rédigée" "$CONSTITUTION absent ou encore à l'état de modèle"
fi

# ---------------------------------------------------------------------------
controle_feature() {
    local numero="$1" nom="$2" dossier exigences manquantes exigence restantes technique
    titre "Partie $3 — Feature $numero : $nom"
    dossier="$(ls -d specs/"$numero"-*/ 2>/dev/null | head -1)"
    if [ -z "$dossier" ]; then
        ko "dossier specs/$numero-… présent" "créé par /speckit.specify"
        return
    fi
    dossier="${dossier%/}"
    ok "dossier $dossier présent"
    for fichier in spec.md plan.md tasks.md; do
        verifie "$dossier/$fichier présent" "produit par /speckit.${fichier%.md}" test -s "$dossier/$fichier"
    done
    [ -f "$dossier/spec.md" ] || return

    exigences="$(grep -o 'FR-[0-9][0-9][0-9]' "$dossier/spec.md" | sort -u)"
    nombre="$(printf '%s\n' "$exigences" | grep -c 'FR-')"
    if [ "$nombre" -ge 3 ]; then
        ok "spec : $nombre exigences numérotées FR-xxx"
    else
        ko "spec : au moins 3 exigences numérotées FR-xxx" "$nombre trouvée(s)"
    fi

    technique="$(grep -n -w -E 'HTTP|JSON|POST|GET|DELETE|PUT|DTO|endpoint|endpoints|400|404|409' "$dossier/spec.md" | head -3)"
    if [ -z "$technique" ]; then
        ok "spec : aucun vocabulaire technique"
    else
        avertir "spec : vocabulaire technique repéré" "$(printf '%s' "$technique" | head -1 | cut -c1-110)"
    fi

    manquantes=""
    for exigence in $exigences; do
        grep -rq "@DisplayName(\"$numero/$exigence" src/test/java 2>/dev/null || manquantes="$manquantes $exigence"
    done
    if [ "$nombre" -gt 0 ] && [ -z "$manquantes" ]; then
        ok "traçabilité : chaque exigence est citée par un test « $numero/FR-xxx »"
    else
        ko "traçabilité : chaque exigence est citée par un test « $numero/FR-xxx »" "sans test :${manquantes:- (aucune exigence dans la spec)}"
    fi

    if [ -f "$dossier/tasks.md" ]; then
        restantes="$(grep -c '^- \[ \]' "$dossier/tasks.md")"
        if [ "$restantes" -eq 0 ]; then
            ok "tâches : toutes cochées"
        else
            ko "tâches : toutes cochées" "$restantes tâche(s) encore ouverte(s) dans $dossier/tasks.md"
        fi
    fi
}

controle_feature 001 "catalogue des ouvrages" 5
controle_feature 002 "emprunts et retours" 6

# ---------------------------------------------------------------------------
titre "Partie 7 — Historique Git"

if git rev-parse --is-inside-work-tree >/dev/null 2>&1 && [ "$(git rev-parse --show-toplevel)" = "$(pwd -P)" ]; then
    ok "le projet est un dépôt Git"
    verifie "branche courante : main" "git checkout main" test "$(git branch --show-current)" = "main"
    journal="$(git log main --pretty=%s 2>/dev/null)"
    compte() { printf '%s\n' "$journal" | grep -c -F "$1"; }
    verifie "commit de la constitution sur main" "message attendu : [Spec Kit] Add project constitution" \
        test "$(compte '[Spec Kit] Add project constitution')" -ge 1
    for message in "Add specification" "Add implementation plan" "Implementation progress"; do
        nombre="$(compte "[Spec Kit] $message")"
        if [ "$nombre" -ge 2 ]; then
            ok "commits « [Spec Kit] $message » : $nombre (un par feature au moins)"
        else
            ko "commits « [Spec Kit] $message » : $nombre, 2 attendus (un par feature)" \
                "une feature non fusionnée dans main n'est pas comptée"
        fi
    done
    for numero in 001 002; do
        if git branch --merged main 2>/dev/null | grep -Eq "^[* ] +$numero-"; then
            ok "branche $numero-… fusionnée dans main"
        else
            ko "branche $numero-… fusionnée dans main" "git checkout main && git merge --no-ff <branche>"
        fi
    done
    if [ -z "$(git status --porcelain)" ]; then
        ok "rien en attente de commit"
    else
        ko "rien en attente de commit" "$(git status --porcelain | wc -l | tr -d ' ') fichier(s) modifié(s) ou non suivi(s)"
    fi
else
    ko "le projet est un dépôt Git" "créé par le hook before_constitution de /speckit.constitution"
fi

# ---------------------------------------------------------------------------
titre "Partie 8 — Build"

if [ "$BUILD" -eq 0 ]; then
    printf '  [--] build non lancé (--sans-build)\n'
else
    sortie="$(mvn -B -ntp test 2>&1)"
    bilan="$(printf '%s\n' "$sortie" | grep -E 'Tests run: [0-9]+, Failures' | grep -v ' -- in ' | tail -1 | sed 's/^\[[A-Z]*\] *//')"
    if printf '%s\n' "$sortie" | grep -q 'BUILD SUCCESS'; then
        ok "mvn -B -ntp test : build vert (${bilan:-aucun test})"
    else
        ko "mvn -B -ntp test : build vert" "${bilan:-erreur de compilation : lancer mvn -B -ntp test pour le détail}"
    fi
fi

# ---------------------------------------------------------------------------
printf '\nBilan : %d objectif(s) atteint(s), %d restant(s), %d avertissement(s).\n' "$OK" "$KO" "$AVERTISSEMENTS"
[ "$KO" -eq 0 ]

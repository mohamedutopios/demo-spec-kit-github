# Projet mediatheque

API REST d'une médiathèque (catalogue d'ouvrages, emprunts) — Java 21, Spring Boot 4.2, Maven.

## Structure imposée
- Package racine : `fr.formation.mediatheque`
- Classe principale : `fr.formation.mediatheque.MediathequeApplication`
- Code : `src/main/java/fr/formation/mediatheque/`
- Tests : `src/test/java/fr/formation/mediatheque/`
- Règles du projet : `.specify/memory/constitution.md`
- Spécifications, plans et tâches : `specs/<NNN-nom-de-la-feature>/`

## Commandes
- Compiler : `mvn -B -ntp compile`
- Tests : `mvn -B -ntp test`
- Lancer : `mvn -q spring-boot:run` (port 8080)

## Conventions
- Stockage en mémoire (pas de base de données).
- Aucune dépendance ajoutée au `pom.xml` fourni.
- Documents, messages d'erreur et noms de tests en français.

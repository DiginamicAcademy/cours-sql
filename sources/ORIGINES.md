# Origine des sources

Deux matières SQL ont été versées ici le 11 décembre 2026, en vrac, sans
transformation. Elles ne sont pas encore des supports au format maison.

## cours-SQL/

Dépôt `robinhotton/cours-SQL`, versé le 11 décembre 2026.

- `cours/` : trois decks PDF et PPTX, modélisation et types de bases, MySQL et
  MariaDB, SQL après création de la base.
- `exercices/` : six TP en DOCX, PDF et SQL, de l'installation de XAMPP à la
  suppression de données.
- `corrections/` : sept corrections SQL.
- `tp-qcm/` : un TP complet, un QCM déjà exporté (numéro Moodle 177216).
- `medias/` : une trentaine d'images de cours.
- `feuille de route 1J.md` et `feuille de route 2J.md` : deux découpages écrits
  par Robin, à lire avant toute conception.
- `robin/` : la matière la plus avancée, déjà en markdown. Six chapitres
  (introduction et installation, DDL et insertions, Select, jointures et
  agrégats, Update et Delete, index et Explain), leurs exercices, un dossier
  template et un docker-compose MariaDB et phpMyAdmin.

## Cours-SQL-for-Data-IA/

Dépôt `JeffDiginamic/Cours-SQL-for-Data-IA`, versé le 11 décembre 2026. Dernier
commit du dépôt source : 25 juillet 2026.

- `Readme.md` : le cours lui-même, 47 Ko. Objectifs rattachés à RNCP40573BC05,
  quinze notions, chacune en trois temps (théorie, on fait ensemble, vous
  faites), fil rouge sur une base `boutique`.
- `readme-activites-mysql.md`, `readme-activites-postgresql.md`,
  `readme-activites-sqlite.md` : les mêmes activités déclinées et testées pour
  trois moteurs, avec une solution par exercice.
- `readme-infra-docker.md` et `docker-compose.yml` : MariaDB, PostgreSQL,
  SQLite, phpMyAdmin, pgAdmin et sqlite-web, chacun sur son port.
- Le cours pousse jusqu'aux sous-requêtes, CTE, vues, index, EXPLAIN,
  transactions, puis une ouverture aux agents IA par MCP avec Tabularis.

Exclu volontairement : le fichier `.env` du dépôt source. Un fichier
d'environnement n'est jamais recopié dans un dépôt, même quand la source le
publie.

Défaut constaté à la copie : `sqlite-data/DB_Cours.db` fait zéro octet. La base
SQLite annoncée par le Readme n'est pas dans le dépôt ; les activités SQLite ne
sont pas rejouables en l'état.

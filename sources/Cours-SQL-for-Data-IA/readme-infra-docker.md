# Infrastructure Docker — Accès aux serveurs

Ce document liste tous les services lancés par [docker-compose.yml](./docker-compose.yml), leurs ports, leurs identifiants et la façon de s'y connecter (client web ou client lourd type Tabularis/DBeaver).

Les valeurs ci-dessous proviennent du fichier [.env](./.env) à la racine du dépôt. Si vous modifiez ce fichier, adaptez les valeurs en conséquence.

## Démarrer / arrêter la stack

```bash
docker compose up -d       # démarre tous les services en arrière-plan
docker compose ps          # état des conteneurs (Up / healthy)
docker compose logs -f <service>   # logs d'un service : mariadb, postgres, pgadmin, phpmyadmin, sqlite-web
docker compose down        # arrête et supprime les conteneurs (les volumes/données sont conservés)
```

## Nettoyer les volumes (repartir sur des bases saines)

⚠️ Ces commandes **suppriment définitivement les données** (bases MariaDB/PostgreSQL, config pgAdmin). À utiliser uniquement si vous voulez repartir de zéro (ex. après avoir changé les identifiants dans `.env`).

```bash
# Arrête les conteneurs et supprime les volumes nommés (mariadb_data, postgres_data, pgadmin_data)
docker compose down -v

# Relancer ensuite la stack : les volumes sont recréés vides et réinitialisés
# à partir des variables du .env (nouvel utilisateur/mot de passe, base, etc.)
docker compose up -d
```

Pour ne nettoyer qu'un seul service (ex. repartir uniquement sur une base PostgreSQL saine, sans toucher à MariaDB) :

```bash
docker compose stop postgres
docker compose rm -f postgres          # supprime le conteneur
docker volume ls | grep postgres_data  # identifie le nom exact du volume (préfixé par le nom du projet)
docker volume rm <nom_du_volume>       # ex. cours-sql-1_postgres_data
docker compose up -d postgres
```

Autres commandes utiles :

```bash
docker volume ls                 # liste tous les volumes Docker de la machine
docker volume rm <nom_du_volume>  # supprime un volume précis (le conteneur doit être arrêté/supprimé)
docker system prune --volumes    # ⚠️ supprime TOUS les volumes/images/conteneurs Docker inutilisés de la machine (pas seulement ceux de ce projet)
```

> ℹ️ La base **SQLite** n'utilise pas de volume Docker : c'est un simple fichier ([./sqlite-data/DB_Cours.db](./sqlite-data/)) monté depuis le dépôt. Pour la réinitialiser, supprimez ou remplacez directement ce fichier.

---

## Vue d'ensemble des services

| Service | Rôle | Accès depuis l'hôte |
| --- | --- | --- |
| `mariadb` | Serveur MySQL/MariaDB | `127.0.0.1:3306` |
| `phpmyadmin` | Client web pour MariaDB | http://localhost:8081 |
| `postgres` | Serveur PostgreSQL | `127.0.0.1:5433` |
| `pgadmin` | Client web pour PostgreSQL | http://localhost:8082 |
| `sqlite` | Conteneur porteur du fichier SQLite (pas de port réseau) | fichier `./sqlite-data/DB_Cours.db` |
| `sqlite-web` | Client web pour SQLite | http://localhost:8083 |

> ⚠️ À l'intérieur du réseau Docker (ex. `pgadmin` → `postgres`), les services se joignent par leur **nom de service** et leur **port de conteneur** (ex. `postgres:5432`), pas par le port publié sur l'hôte (`5433`). C'est pourquoi la configuration pré-enregistrée de pgAdmin utilise le port `5432` et non `5433`.

---

## MariaDB / MySQL

* **Host (depuis votre machine / Tabularis)** : `127.0.0.1`
* **Port** : `3306`
* **Base** : `DB_Cours`
* **Utilisateur applicatif** : `user` / mot de passe `password`
* **Utilisateur admin (root)** : `root` / mot de passe `rootPassword`

### phpMyAdmin (client web)

* URL : http://localhost:8081
* Se connecte automatiquement au conteneur `mariadb` (variable `PMA_HOST`) — utilisez les identifiants ci-dessus pour vous authentifier.

---

## PostgreSQL

* **Host (depuis votre machine / Tabularis)** : `127.0.0.1`
* **Port** : `5433` (mappé vers le port interne `5432` du conteneur)
* **Base** : `DB_Cours`
* **Utilisateur** : `user` / mot de passe `password`
* **Base de maintenance** : `postgres` (toujours présente sur un serveur PostgreSQL, utilisée par les clients pour la connexion initiale)

### pgAdmin (client web)

* URL : http://localhost:8082
* Connexion à l'interface pgAdmin : `PGADMIN_DEFAULT_EMAIL` / `PGADMIN_DEFAULT_PASSWORD` (`admin@admin.com` / `adminPassword`)
* Un serveur nommé **« Postgres (local) »** est pré-enregistré au démarrage (voir [pgadmin/servers.json](./pgadmin/servers.json)), pointant vers le conteneur `postgres` sur le port interne `5432`, utilisateur `user`, base de maintenance `postgres`.
* Au premier clic sur ce serveur, pgAdmin demande le mot de passe PostgreSQL (`password`) — non stocké dans `servers.json` par sécurité.

---

## SQLite

* Fichier de la base : [./sqlite-data/DB_Cours.db](./sqlite-data/) — accessible directement depuis votre machine (aucun serveur réseau requis pour du SQLite « pur »).
* Le conteneur `sqlite` monte ce dossier et reste en veille (`tail -f /dev/null`) ; il sert surtout de point de montage partagé et n'a pas de port exposé.

### sqlite-web (client web)

* URL : http://localhost:8083
* Ouvre directement le fichier défini par `SQLITE_DB_FILE` (`DB_Cours.db`).

---

## Connexion depuis Tabularis (ou tout client SQL lourd)

| Moteur | Host | Port | Base | Utilisateur | Mot de passe |
| --- | --- | --- | --- | --- | --- |
| MySQL/MariaDB | `127.0.0.1` | `3306` | `DB_Cours` | `user` (ou `root`) | `password` (ou `rootPassword`) |
| PostgreSQL | `127.0.0.1` | `5433` | `DB_Cours` | `user` | `password` |
| SQLite | — | — | fichier `./sqlite-data/DB_Cours.db` | — | — |

## Variables d'environnement (`.env`)

| Variable | Valeur par défaut | Usage |
| --- | --- | --- |
| `MARIADB_ROOT_PASSWORD` | `rootPassword` | Mot de passe root MariaDB |
| `MARIADB_DATABASE` | `DB_Cours` | Base créée au démarrage de MariaDB |
| `MARIADB_USER` / `MARIADB_PASSWORD` | `user` / `password` | Compte applicatif MariaDB |
| `MARIADB_PORT` | `3306` | Port hôte → conteneur MariaDB |
| `PHPMYADMIN_PORT` | `8081` | Port hôte → phpMyAdmin |
| `POSTGRES_DB` | `DB_Cours` | Base créée au démarrage de PostgreSQL |
| `POSTGRES_USER` / `POSTGRES_PASSWORD` | `user` / `password` | Compte applicatif PostgreSQL |
| `POSTGRES_PORT` | `5433` | Port hôte → conteneur PostgreSQL (interne : `5432`) |
| `PGADMIN_DEFAULT_EMAIL` / `PGADMIN_DEFAULT_PASSWORD` | `admin@admin.com` / `adminPassword` | Connexion à l'interface pgAdmin |
| `PGADMIN_PORT` | `8082` | Port hôte → pgAdmin |
| `SQLITE_DB_FILE` | `DB_Cours.db` | Fichier ouvert par sqlite-web |
| `SQLITE_WEB_PORT` | `8083` | Port hôte → sqlite-web |

## Dépannage

* **pgAdmin ne trouve pas le serveur pré-enregistré / erreur de connexion** : vérifiez que `MaintenanceDB` dans [pgadmin/servers.json](./pgadmin/servers.json) pointe vers une base existante (`postgres`), pas vers un nom arbitraire.
* **`docker compose ps` affiche `unhealthy`** : consultez `docker compose logs <service>` ; pour PostgreSQL/MariaDB, attendez la fin de l'initialisation (peut prendre quelques secondes au premier démarrage).
* **Les identifiants ont changé mais l'ancien mot de passe est encore actif** : les identifiants ne sont appliqués qu'à la **création** du volume de données. Si vous changez `.env` après un premier démarrage, il faut supprimer le volume correspondant (`docker compose down -v`) pour que les nouveaux identifiants soient pris en compte — ⚠️ cela supprime les données existantes.

# MariaDB + phpMyAdmin avec Docker

Ce projet utilise **Docker Compose** pour lancer rapidement un environnement de base de données **MariaDB**, accompagné de l’interface graphique **phpMyAdmin** pour l’exploration et la gestion des données.

## 📋 Sommaire

- [MariaDB + phpMyAdmin avec Docker](#mariadb--phpmyadmin-avec-docker)
  - [📋 Sommaire](#-sommaire)
  - [📌 Prérequis](#-prérequis)
  - [🐳 Installation de Docker et Docker Compose](#-installation-de-docker-et-docker-compose)
    - [Windows \& macOS](#windows--macos)
    - [Linux](#linux)
  - [🚀 Lancement de l’environnement](#-lancement-de-lenvironnement)
  - [🌐 Accès à phpMyAdmin](#-accès-à-phpmyadmin)
  - [⚙️ Personnalisation (optionnel)](#️-personnalisation-optionnel)
  - [📁 Volumes et persistance des données](#-volumes-et-persistance-des-données)
  - [🔌 Ports exposés](#-ports-exposés)
  - [🧹 Arrêt et nettoyage](#-arrêt-et-nettoyage)

## 📌 Prérequis

* Un système d’exploitation avec Docker supporté :
  * Windows 10/11 (avec WSL2)
  * macOS
  * Linux (Ubuntu, Debian, Fedora, etc.)
* Une connexion internet pour télécharger les images Docker.

## 🐳 Installation de Docker et Docker Compose

### Windows & macOS

1. Télécharge Docker Desktop ici :
   [https://www.docker.com/products/docker-desktop](https://www.docker.com/products/docker-desktop)
2. Installe Docker Desktop en suivant les instructions.
3. Vérifie l'installation en ouvrant un terminal (PowerShell ou Terminal) et en lançant :

```bash
docker --version
docker-compose --version # ou docker compose --version
```

> Sur les versions récentes, Docker Compose peut être intégré sous la commande `docker compose`.

### Linux

* Suivre les instructions officielles pour installer Docker : [https://docs.docker.com/desktop/setup/install/linux/](https://docs.docker.com/desktop/setup/install/linux/)

## 🚀 Lancement de l’environnement

1. Clone ou télécharge ce projet (le dossier contenant le fichier `docker-compose.yml`).
2. Ouvre un terminal dans ce dossier.
3. Lance la stack avec :

    ```bash
    docker-compose up -d
    ```

    ou, si tu utilises Docker Compose v2 intégré :

    ```bash
    docker compose up -d
    ```

    Cela télécharge les images et démarre les services en arrière-plan.

## 🌐 Accès à phpMyAdmin

* Ouvre ton navigateur à l’adresse : `http://localhost:8070`
* Connecte-toi avec les identifiants :

  | Champ             | Valeur |
  |-------------------|--------|
  | Serveur           | `db`   |
  | Nom d'utilisateur | `root` |
  | Mot de passe      | `root` |

Tu pourras ainsi gérer la base de données MariaDB via une interface graphique conviviale.

## ⚙️ Personnalisation (optionnel)

Tu peux modifier le fichier `docker-compose.yml` pour créer un utilisateur non-root en décommentant et personnalisant ces lignes :

```yaml
# MYSQL_USER: user
# MYSQL_PASSWORD: password
```

Dans ce cas :

* Une base de données `compta` sera créée automatiquement.
* L'utilisateur `user` aura tous les droits sur cette base.
* Connecte-toi ensuite avec cet utilisateur dans phpMyAdmin si besoin.

## 📁 Volumes et persistance des données

Les données MariaDB sont stockées dans un volume Docker nommé `db_data` :

```yaml
volumes:
  - db_data:/var/lib/mysql
```

Cela signifie que tes données ne seront pas perdues si tu arrêtes ou recrées les conteneurs.

Pour supprimer complètement les données (réinitialiser la base), utilise :

```bash
docker-compose down -v
```

## 🔌 Ports exposés

| Service    | Port local | Port interne dans le conteneur | Description                          |
|------------|------------|--------------------------------|--------------------------------------|
| MariaDB    | 3307       | 3306                           | Pour se connecter avec un client SQL |
| phpMyAdmin | 8070       | 80                             | Interface web phpMyAdmin             |

## 🧹 Arrêt et nettoyage

Pour arrêter les conteneurs et les supprimer **sans perdre les données** :

```bash
docker-compose down
```

Pour supprimer les conteneurs **et les données stockées** (volume supprimé) :

```bash
docker-compose down -v
```
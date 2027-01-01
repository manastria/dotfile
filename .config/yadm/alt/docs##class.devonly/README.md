# Documentation du dépôt dotfile

Index des pages de `docs/`. Deux natures de documents cohabitent :

- **pages de script** — une par script de [`.local/bin/`](../.local/bin/), nommée d'après le script sans son extension, structurée en *Section utilisateur* / *Section développeur* ;
- **guides thématiques** — un sujet transverse (prompt, navigation, profils zsh…) qui couvre plusieurs fichiers de configuration.

Les conventions de rédaction sont fixées dans [CLAUDE.md](../CLAUDE.md), section *Documentation des scripts*.

---

## Pages de script

### Archivage et sauvegarde

| Page | Script | Objet |
| ---- | ------ | ----- |
| [pack_project.md](pack_project.md) | [`pack-project.sh`](../.local/bin/pack-project.sh) | Archive `.tar.zst` d'un projet, exclusions dev automatiques, `.git` conservé |
| [pack_dir.md](pack_dir.md) | [`pack-dir.sh`](../.local/bin/pack-dir.sh) | Même chose en configurable : codec, `.zip`, exclusions personnalisées |
| [pack-bundle.md](pack-bundle.md) | [`pack-bundle.sh`](../.local/bin/pack-bundle.sh) | Sauvegarde de l'historique Git en fichier `.bundle` clonable |
| [tar-dir.md](tar-dir.md) | [`tar-dir.sh`](../.local/bin/tar-dir.sh) | Un ou plusieurs répertoires (jokers acceptés) → un `NOM.tar` chacun, sans compression, avec barre de progression ; `.tar` existant sauté, erreurs en fin de lot |
| [pack-split.md](pack-split.md) | [`pack-split.sh`](../.local/bin/pack-split.sh) | Gros fichier → volumes zstd + empreintes b3sum + réparation par2, pour Drive ou clé USB ; restauration inverse |
| [backup-projets.md](backup-projets.md) | [`backup-projets.sh`](../.local/bin/backup-projets.sh) | Miroir incrémental d'une liste de projets vers une clé USB, avant d'éteindre, avec archive chiffrée des projets sensibles |

### Documents et bureautique

| Page | Script | Objet |
| ---- | ------ | ----- |
| [md2docx.md](md2docx.md) | [`md2docx.sh`](../.local/bin/md2docx.sh) | Conversion Markdown → `.docx` via pandoc, profil `bts-sio` fixe, sortie déduite du nom d'entrée |
| [docx2pdf.md](docx2pdf.md) | [`docx2pdf.sh`](../.local/bin/docx2pdf.sh) | `.docx` → PDF exporté par Word, puis PDF « 2 pages par feuille » (`pdfjam`) pour la photocopieuse ; `--fusion NOM` pour un seul PDF à partir de plusieurs `.docx` ou `.pdf` (`--feuille-par-doc` : une nouvelle feuille par document) ; WSL, option `--moteur libreoffice` |

### Système et matériel

| Page | Script | Objet |
| ---- | ------ | ----- |
| [usb-mount.md](usb-mount.md) | [`usb-mount.sh`](../.local/bin/usb-mount.sh), [`usb-umount.sh`](../.local/bin/usb-umount.sh) | Montage de clés USB chiffrées LUKS/f2fs depuis un fichier de configuration |
| [vault.md](vault.md) | [`vault`](../.local/bin/vault) | Commande unique du coffre LUKS des profils navigateur : `create`, `open`, `close`, `status`, `clean` (supprime les profils hors coffre, simulation par défaut) |
| [switch-to-networkmanager.md](switch-to-networkmanager.md) | [`switch-to-networkmanager.sh`](../.local/bin/switch-to-networkmanager.sh) | Netplan réduit à `renderer: NetworkManager` (anciens YAML mis de côté) pour que les réglages de `nmtui` persistent |
| [firefox-snap-vers-apt.md](firefox-snap-vers-apt.md) | [`firefox-snap-vers-apt.sh`](../.local/bin/firefox-snap-vers-apt.sh) | Bascule Firefox du Snap vers le `.deb` officiel Mozilla (compat. KeePassXC-Browser) |

### Shell et environnement

| Page | Script | Objet |
| ---- | ------ | ----- |
| [set-default-shell.md](set-default-shell.md) | [`set-default-shell.sh`](../.local/bin/set-default-shell.sh) | Menu interactif : shell par défaut (bash/zsh) et profil zsh |
| [install-wezterm.md](install-wezterm.md) | [`install-wezterm.sh`](../.local/bin/install-wezterm.sh) | WezTerm (dépôt APT officiel) et terminfo `wezterm` dans `~/.terminfo/` ; la config vient de `.wezterm.lua` |
| [fix-zsh-completions.md](fix-zsh-completions.md) | [`fix-zsh-completions.sh`](../.local/bin/fix-zsh-completions.sh) | Répare les complétions zsh cassées (liens morts `compinit`, montages WSL volatils) |
| [zsh-layout.md](zsh-layout.md) | [`zsh-layout`](../.local/bin/zsh-layout) | Session tmux décrite par `~/.config/zsh-layouts/NOM.conf` (une fenêtre par répertoire) ; alias `zsh-projets` et `zsh-cours` ; reprise telle quelle si elle existe, bascule depuis tmux ; `-l` disposition, `-p` profil zsh, `-D` détache les autres clients, `-n` sans rattachement |
| [zssh.md](zssh.md) | [`zssh.sh`](../.local/bin/zssh.sh) | Connexion SSH vers une machine dotfile avec session tmux `main` et profil zsh distant ; `-D` détache les autres clients ; refuse de tourner dans tmux |

### Git

| Page | Script | Objet |
| ---- | ------ | ----- |
| [git-check-sync.md](git-check-sync.md) | [`git-check-sync.sh`](../.local/bin/git-check-sync.sh) | État de synchronisation de tous les dépôts d'un répertoire (fetch, force-push, divergence), filtres `--hide`/`--only`, propose `pull --rebase` / `push` sur les cas sans ambiguïté |
| [git-depannage.md](git-depannage.md) | [`git-depannage.sh`](../.shellrc/depannage/git-depannage.sh) | Fichier **sourcé** (`. <(curl …)`) pour dépanner sur le poste d'un étudiant : alias Git temporaires (`gs`, `gl`, `gd`…) et `gdiag` (état complet du dépôt, opération en cours, conflits), sans rien écrire sur le disque ni modifier le dépôt |
| [git-main-to-master.md](git-main-to-master.md) | [`git-main-to-master.sh`](../.local/bin/git-main-to-master.sh) | Renomme `main` en `master` en local et sur le remote : dépôt propre exigé, upstreams corrigés, `main` supprimée côté serveur (bascule GitHub via `gh`) |
| [git-update-submodule.md](git-update-submodule.md) | [`git-update-submodule`](../.local/bin/git-update-submodule) | Sous-commande `git update-submodule` : épingle un submodule sur un tag et commite uniquement ce changement ; `sync` remet les submodules sur les commits épinglés ; `status` = `git submodule status` + URL de `origin` ; `--yadm` opère sur le dépôt yadm |

### Outillage du dépôt

| Page | Script | Objet |
| ---- | ------ | ----- |
| [yadm-alt-link.md](yadm-alt-link.md) | [`yadm-alt-link.py`](../.local/bin/yadm-alt-link.py) | Sépare les fichiers réservés au développement via les alt yadm |
| [yadm-check-submodules.md](yadm-check-submodules.md) | [`yadm-check-submodules.sh`](../.local/bin/yadm-check-submodules.sh) | Alias de compatibilité : `yadm-update-submodule sync` (synchronise les submodules yadm sur les commits épinglés) |
| [yadm-update-submodule.md](yadm-update-submodule.md) | [`yadm-update-submodule`](../.local/bin/yadm-update-submodule) | Wrapper transparent : `git-update-submodule --yadm …`, pour le dépôt yadm |

### Installateurs

| Page | Script | Objet |
| ---- | ------ | ----- |
| [install-gitkraken.md](install-gitkraken.md) | [`install-gitkraken.sh`](../.local/bin/install-gitkraken.sh) | GitKraken (GUI) et GitKraken CLI (`gk`) sur Debian/Ubuntu |
| [install-obsidian.md](install-obsidian.md) | [`install-obsidian.sh`](../.local/bin/install-obsidian.sh) | Obsidian (`.deb` GitHub Releases), avec repli automatique si la dernière release n'en publie pas |
| [install-xmind.md](install-xmind.md) | [`install-xmind.sh`](../.local/bin/install-xmind.sh) | Xmind (`.deb` officiel) sur KUbuntu/XUbuntu : profil AppArmor et trousseau de clés |
| [install-projecteur.md](install-projecteur.md) | [`install-projecteur.sh`](../.local/bin/install-projecteur.sh) | Projecteur (pointeur laser virtuel Logitech Spotlight), compilé depuis les sources |
| [install-prof.md](install-prof.md) | [`install-prof.sh`](../.local/bin/install-prof.sh) | Compte `prof` de dépannage sur une VM étudiant : création du compte et dotfiles yadm |
| [install-paquets-vm.md](install-paquets-vm.md) | [`install-paquets-vm.py`](../.local/bin/install-paquets-vm.py) | Paquets d'une VM pédagogique décrits par un profil TOML : distribution, version, bureau Kubuntu/Xubuntu/Lubuntu |
| [configure-vscode.md](configure-vscode.md) | [`configure-vscode.sh`](../.local/bin/configure-vscode.sh) | Configure VS Code par profil (`base` + `-p classe`/`maison`) : `settings.json` imposé par clé, raccourcis ajoutés, extensions et thèmes installés ; fusion sans écrasement, sauvegarde `.bak`, `-n` pour simuler |
| [install-bat.md](install-bat.md) | [`install-bat.sh`](../.local/bin/install-bat.sh) | `bat` (cat/more avec coloration syntaxique), binaire GitHub dans `~/.local/bin` |
| [install-delta.md](install-delta.md) | [`install-delta.sh`](../.local/bin/install-delta.sh) | `delta` (pager de diff Git colorisé), binaire GitHub + configuration Git optionnelle |
| [install-fonts.md](install-fonts.md) | [`install-fonts.sh`](../.local/bin/install-fonts.sh) | Polices `.ttf` / `.otf` d'un dossier local copiées dans `~/.local/share/fonts` + `fc-cache` (rien n'est téléchargé) |
| [uninstall-atuin.md](uninstall-atuin.md) | [`uninstall-atuin.sh`](../.local/bin/uninstall-atuin.sh) | Désinstalle Atuin : binaire et reçu ; historique conservé sauf `--purge-data`, config yadm intacte |
| [uninstall-starship.md](uninstall-starship.md) | [`uninstall-starship.sh`](../.local/bin/uninstall-starship.sh) | Désinstalle Starship : binaire et cache, sudo seulement si besoin ; profils yadm conservés, bascule sur le prompt Bash de secours |

---

## Guides thématiques

| Guide | Sujet |
| ----- | ----- |
| [zsh-profils.md](zsh-profils.md) | Profils zsh (`zenv`) : powerlevel10k, oh-my-zsh, tmux, profil minimal |
| [zsh-light.md](zsh-light.md) | Profil `light`, basé sur le prompt *pure* |
| [prompt-starship.md](prompt-starship.md) | Prompt Starship et repli sur le prompt Bash natif |
| [navigation-fasd-fzf.md](navigation-fasd-fzf.md) | Navigation interactive : zoxide + fzf |
| [migration-fasd-fzf-vers-zoxide.md](migration-fasd-fzf-vers-zoxide.md) | Historique : migration de fasd + fzf (subrepo) vers zoxide + fzf (binaire) |
| [mise-a-jour-submodules-zsh.md](mise-a-jour-submodules-zsh.md) | Mise à jour d'oh-my-zsh, de ses plugins et du thème (submodules git) |

---

## Ajouter ou mettre à jour une page

1. Nommer le fichier d'après le script, **sans extension** : `mon-script.sh` → `docs/mon-script.md`.
   Les pages `pack_dir.md` et `pack_project.md` utilisent des tirets bas pour des raisons historiques ; ne pas reproduire ce choix.
2. Reprendre le plan imposé — *En bref* (paragraphe de rappel pour le mémo), puis *Section utilisateur* (Description, Prérequis, Syntaxe, Exemples, Codes de retour), puis *Section développeur* (Architecture interne, Détail des choix techniques, Dépendances externes, Points d'extension, Notes de maintenance). [yadm-check-submodules.md](yadm-check-submodules.md) sert de modèle récent.
3. **Ajouter la ligne correspondante dans cet index**, dans la catégorie qui convient.
4. À chaque modification du comportement d'un script (option, valeur par défaut, code de retour, prérequis), relire sa page. Script supprimé : supprimer sa page et sa ligne ici.

> `docs/` est un lien yadm alt vers `.config/yadm/alt/docs##class.devonly/` : écrire dans `docs/` suffit, le fichier est versionné à son emplacement réel.

---

## Couverture

Les scripts antérieurs à cette convention ne sont pas tous documentés. Pour lister ceux qui n'ont pas encore de page :

```bash
cd ~   # racine du dépôt yadm
LC_ALL=C comm -13 \
  <(ls docs/*.md | xargs -n1 basename | sed 's/\.md$//' | tr '_' '-' | LC_ALL=C sort) \
  <(ls .local/bin/*.sh .local/bin/*.py .local/bin/*.pl | xargs -n1 basename | sed 's/\.[^.]*$//' | LC_ALL=C sort)
```

La commande compare des noms : elle signale aussi les guides thématiques sans script homonyme, et ne détecte pas une page devenue obsolète par rapport à son script.

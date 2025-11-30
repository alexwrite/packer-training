# Packer Training - Cours complet

Guide d'apprentissage Packer pour SysAdmin, construit session par session.

**Contexte**:
- Objectif: Maitriser Packer pour creer des templates VM Proxmox
- Stack: Packer + Plugin Proxmox + Preseed (Debian) / Autoinstall (Ubuntu)
- Approche: Analogies SysAdmin, theorie + pratique sur un vrai projet

---

## Table des matieres

1. [Introduction a Packer](#1-introduction-a-packer)
2. [Structure d'un fichier HCL](#2-structure-dun-fichier-hcl)
3. [Bloc packer {}](#3-bloc-packer-)
4. [Bloc variable {}](#4-bloc-variable-)
5. [Bloc locals {}](#5-bloc-locals-) *(a venir)*
6. [Bloc source {}](#6-bloc-source-) *(a venir)*
7. [Bloc build {}](#7-bloc-build-) *(a venir)*
8. [Commandes CLI](#8-commandes-cli)

---

## 1. Introduction a Packer

### C'est quoi Packer?

Packer = **Infrastructure as Code pour images machine**. Tu definis dans un fichier texte comment construire une image (VM template, AMI AWS, container Docker...).

### Analogie SysAdmin

| Concept | Equivalent SysAdmin |
|---------|---------------------|
| Packer | Dockerfile, mais pour VMs completes |
| Template HCL | Kickstart/Preseed, mais versionnable |
| `packer build` | Script d'installation automatise |
| Variables | Variables d'environnement shell |

### Pourquoi utiliser Packer?

1. **Reproductibilite** - Meme image a chaque build
2. **Versionnement** - Git pour tes templates VM
3. **Multi-plateforme** - Un template, plusieurs hyperviseurs
4. **Automatisation** - Integration CI/CD possible

### Ressources

- Doc officielle: https://developer.hashicorp.com/packer/docs/intro

---

## 2. Structure d'un fichier HCL

### Les 5 blocs principaux

```
+-------------------+
| packer {}         |  Prerequis (versions, plugins)
+-------------------+
| variable {}       |  Parametres d'entree (configurables)
+-------------------+
| locals {}         |  Variables calculees (internes)
+-------------------+
| source {}         |  QUOI construire (la VM)
+-------------------+
| build {}          |  COMMENT configurer (provisioning)
+-------------------+
```

### Analogie SysAdmin

```bash
# En shell, ca ressemblerait a:
#!/bin/bash
# === packer {} ===
require_version "bash >= 5.0"

# === variable {} ===
VM_MEMORY=${VM_MEMORY:-2048}
VM_CORES=${VM_CORES:-2}

# === locals {} ===
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
VM_NAME="template-${TIMESTAMP}"

# === source {} ===
create_vm --memory $VM_MEMORY --cores $VM_CORES

# === build {} ===
run_provisioning_scripts
cleanup
convert_to_template
```

### Organisation multi-fichiers

Packer charge **tous les fichiers `.pkr.hcl`** d'un repertoire. Tu peux donc separer:

```
templates/debian/
├── shared.pkr.hcl      # packer {} + variables communes (symlink)
├── common.pkr.hcl      # variables specifiques Debian
├── debian-11.pkr.hcl   # source {} + build {} pour Debian 11
├── debian-12.pkr.hcl   # source {} + build {} pour Debian 12
└── debian-13.pkr.hcl   # source {} + build {} pour Debian 13
```

### Ressources

- Templates HCL: https://developer.hashicorp.com/packer/docs/templates/hcl_templates

---

## 3. Bloc packer {}

### Role

Definir les **prerequis**: version de Packer et plugins requis.

### Syntaxe

```hcl
packer {
  required_version = ">= 1.14.0"

  required_plugins {
    proxmox = {
      version = ">= 1.2.3"
      source  = "github.com/hashicorp/proxmox"
    }
  }
}
```

### Contraintes de version

| Operateur | Exemple | Signification |
|-----------|---------|---------------|
| `>=` | `>= 1.14.0` | 1.14.0 ou superieur |
| `~>` | `~> 1.14` | >= 1.14.0, < 2.0.0 (compatible minor) |
| `=` | `= 1.14.0` | Exactement cette version |

### Analogie SysAdmin

```bash
# Equivalent en shell
if [[ $(packer --version) < "1.14.0" ]]; then
    echo "Packer >= 1.14.0 requis"
    exit 1
fi
```

### Points cles

- **Valeurs en dur uniquement** - Pas de variables dans ce bloc
- **Plugins telecharges** dans `~/.packer.d/plugins/`
- **Commande associee**: `packer init` telecharge les plugins

### Commandes

```bash
packer init templates/debian/           # Telecharge les plugins
packer init -upgrade templates/debian/  # Force la mise a jour
```

### Ressources

- Doc bloc packer: https://developer.hashicorp.com/packer/docs/templates/hcl_templates/blocks/packer
- Plugin Proxmox: https://github.com/hashicorp/packer-plugin-proxmox

---

## 4. Bloc variable {}

### Role

Definir les **parametres configurables** de ton template. C'est ce qui rend ton code reutilisable sans modification.

### Analogie SysAdmin

```bash
# En shell
VM_MEMORY=${VM_MEMORY:-2048}  # Valeur par defaut si non definie

# En Ansible
vm_memory: "{{ vm_memory | default(2048) }}"

# En Packer HCL
variable "vm_memory" {
  type    = number
  default = 2048
}
```

### Syntaxe complete

```hcl
variable "vm_memory" {
  type        = number              # Type de donnee
  description = "RAM en Mo"         # Documentation
  default     = 2048                # Valeur si non fournie (optionnel)
  sensitive   = false               # Cache dans les logs si true

  validation {                      # Contraintes (optionnel)
    condition     = var.vm_memory >= 512 && var.vm_memory <= 65536
    error_message = "The vm_memory must be between 512 and 65536 MB."
  }
}
```

### Types disponibles

| Type | Exemple | Analogie SysAdmin |
|------|---------|-------------------|
| `string` | `"debian-12"` | Variable shell classique |
| `number` | `2048` | Integer/float |
| `bool` | `true` / `false` | Flag (0/1) |
| `list(string)` | `["a", "b"]` | Array bash |
| `map(string)` | `{key = "val"}` | Associative array |
| `object({...})` | Structure complexe | Dictionnaire Ansible |

### Variable obligatoire vs optionnelle

```hcl
# OBLIGATOIRE: pas de default = l'utilisateur DOIT fournir la valeur
variable "proxmox_token_secret" {
  type        = string
  description = "Token API Proxmox"
  sensitive   = true
}

# OPTIONNELLE: default fourni = fonctionne sans input utilisateur
variable "vm_memory" {
  type        = number
  description = "RAM en Mo"
  default     = 2048
}
```

### Ordre de priorite des valeurs

Du **moins prioritaire** au **plus prioritaire**:

1. `default` dans le bloc variable - Valeur de secours
2. Fichier `.pkrvars.hcl` via `-var-file=` - Recommande pour les secrets
3. Variable d'environnement `PKR_VAR_nom` - Utile en CI/CD
4. Ligne de commande `-var="nom=valeur"` - Override ponctuel

### Comment passer les valeurs

```bash
# Methode recommandee: fichier de variables
packer build -var-file=variables.pkrvars.hcl templates/debian/

# Override ponctuel (priorite max)
packer build -var-file=variables.pkrvars.hcl -var="vm_memory=4096" templates/debian/

# Via variable d'environnement (utile en CI/CD)
export PKR_VAR_proxmox_token_secret="mon-token"
packer build -var-file=variables.pkrvars.hcl templates/debian/
```

### Utilisation dans les autres blocs

Reference avec `var.nom_variable`:

```hcl
source "proxmox-iso" "debian-12" {
  memory = var.vm_memory
  token  = var.proxmox_token_secret
}
```

### Validation des variables

Les validations permettent de **bloquer les erreurs** avant le build:

```hcl
variable "vm_cores" {
  type    = number
  default = 2

  validation {
    condition     = var.vm_cores >= 1 && var.vm_cores <= 128
    error_message = "The vm_cores must be between 1 and 128."
  }
}

variable "proxmox_url" {
  type = string

  validation {
    condition     = can(regex("^https?://", var.proxmox_url))
    error_message = "The proxmox_url must start with http:// or https://."
  }
}
```

**Important**: Les messages de validation doivent etre des **phrases completes** (majuscule + point).

### Bonnes pratiques

1. **`sensitive = true`** pour les secrets (tokens, passwords)
2. **Validations** sur les variables critiques
3. **`number` + local** pour les valeurs avec suffixe (ex: `vm_disk_size` en GB, local ajoute le "G")
4. **Descriptions claires** pour l'auto-documentation
5. **Defaults coherents** avec ton environnement

### Exemple concret: variable disk_size

```hcl
# Dans common.pkr.hcl
variable "vm_disk_size" {
  type        = number
  description = "Disk size in GB"
  default     = 25

  validation {
    condition     = var.vm_disk_size >= 8 && var.vm_disk_size <= 2048
    error_message = "The vm_disk_size must be between 8 and 2048 GB."
  }
}

locals {
  # Proxmox attend "25G", pas 25
  vm_disk_size_string = "${var.vm_disk_size}G"
}

# Dans source block
source "proxmox-iso" "debian-12" {
  disks {
    disk_size = local.vm_disk_size_string  # "25G"
  }
}
```

**Pourquoi cette approche?**
- L'utilisateur entre `50`, pas `"50G"` - plus intuitif
- On peut valider numeriquement (min/max)
- La concatenation du "G" est un detail d'implementation

### Ressources

- Doc variables: https://developer.hashicorp.com/packer/docs/templates/hcl_templates/variables
- Doc bloc variable: https://developer.hashicorp.com/packer/docs/templates/hcl_templates/blocks/variable

---

## 5. Bloc locals {}

*A venir - Session 3*

### Apercu

```hcl
locals {
  build_timestamp     = formatdate("YYYYMMDD-hhmmss", timestamp())
  vm_disk_size_string = "${var.vm_disk_size}G"

  debian_vm_ids = {
    "11" = var.template_vm_id_start + 11
    "12" = var.template_vm_id_start + 12
    "13" = var.template_vm_id_start + 13
  }
}
```

**Difference avec `variable`**:
- `variable` = entree utilisateur, modifiable
- `locals` = valeur calculee, interne au template

---

## 6. Bloc source {}

*A venir*

---

## 7. Bloc build {}

*A venir*

---

## 8. Commandes CLI

### Commandes essentielles

| Commande | Usage |
|----------|-------|
| `packer init` | Telecharge les plugins |
| `packer init -upgrade` | Force la mise a jour des plugins |
| `packer validate` | Verifie la syntaxe sans builder |
| `packer build` | Construit l'image |
| `packer build --force` | Rebuild (supprime template existant) |
| `packer fmt` | Formate le code HCL |
| `packer inspect` | Inspecte un template |

### Exemples pratiques

```bash
# Initialiser les plugins
packer init templates/debian/

# Valider la syntaxe
packer validate -var-file=variables.pkrvars.hcl templates/debian/

# Builder un seul template
packer build -var-file=variables.pkrvars.hcl -only="debian-12.*" templates/debian/

# Builder tous les templates Debian
packer build -var-file=variables.pkrvars.hcl templates/debian/

# Rebuild (supprime le template existant avant)
packer build --force -var-file=variables.pkrvars.hcl -only="debian-12.*" templates/debian/

# Override une variable
packer build -var-file=variables.pkrvars.hcl -var="vm_memory=4096" templates/debian/
```

### Flag --force

Supprime le template existant avec le meme VM ID avant de rebuilder.

```bash
packer build --force -var-file=variables.pkrvars.hcl -only="debian-12.*" templates/debian/
```

**Attention**: Detruit le template existant. S'assurer qu'aucun clone n'en depend.

Requiert packer-plugin-proxmox >= 1.1.2.

### Ressources

- CLI reference: https://developer.hashicorp.com/packer/docs/commands

---

## Historique des sessions

### Session 1 - 2024-11-30

**Sujets couverts**:
- Concept Packer et analogie SysAdmin
- Structure des 5 blocs d'un fichier .pkr.hcl
- Bloc `packer {}` en detail
- Commandes `init`, `validate`
- Organisation multi-fichiers

**Pratique**:
- Centralise `packer {}` et variables dans `common.pkr.hcl` par dossier OS
- MAJ versions: Packer >= 1.14.0, Plugin Proxmox >= 1.2.3
- Corrige chemins relatifs (execution depuis racine projet)

---

### Session 2 - 2025-11-30

**Sujets couverts**:
- Bloc `variable {}` en detail
- Types de variables (string, number, bool, list, map, object)
- Validations avec `condition` et `error_message`
- Ordre de priorite des valeurs
- Variables obligatoires vs optionnelles
- Bonnes pratiques (`sensitive`, validation messages)
- Flag `--force` pour rebuild templates existants

**Pratique - Refactorisation complete**:

*Structure avant*:
```
templates/debian/common.pkr.hcl  (tout, duplique)
templates/ubuntu/common.pkr.hcl  (tout, duplique)
```

*Structure apres*:
```
common.pkr.hcl                        # Variables partagees (racine)
templates/debian/shared.pkr.hcl       # Symlink -> ../../common.pkr.hcl
templates/debian/common.pkr.hcl       # Variables Debian uniquement
templates/ubuntu/shared.pkr.hcl       # Symlink -> ../../common.pkr.hcl
templates/ubuntu/common.pkr.hcl       # Variables Ubuntu uniquement
```

*Changements sur les variables*:

| Variable | Avant | Apres | Pourquoi |
|----------|-------|-------|----------|
| `vm_disk_size` | `"25G"` (string) | `25` (number) + local | Validation numerique |
| `insecure_skip_tls_verify` | `true` en dur | `proxmox_skip_tls_verify` (default: false) | Configurable, securise |
| `template_vm_id_base` | calcul inline | `template_vm_id_start` + locals map | IDs centralises |
| `ssh_username/password` | en dur | variables | Configurable |
| `vm_description` | n'existait pas | variable | Personnalisation |

*Ajouts*:
- Validations sur toutes les variables critiques
- MAJ `variables.pkrvars.hcl` et `.example`

---

### Session 3 - *A venir*

**Prevu**: Bloc `locals {}`

---

## Ressources globales

- **Packer Doc**: https://developer.hashicorp.com/packer/docs
- **Plugin Proxmox**: https://developer.hashicorp.com/packer/integrations/hashicorp/proxmox
- **Preseed Debian**: https://wiki.debian.org/DebianInstaller/Preseed
- **Autoinstall Ubuntu**: https://ubuntu.com/server/docs/install/autoinstall

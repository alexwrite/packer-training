# Packer - Roadmap d'apprentissage

## Contexte

- **Objectif**: Maitriser Packer pour creer des templates VM
- **Stack**: Packer + Plugin (Proxmox) + Preseed (Debian) / Autoinstall (Ubuntu)
- **Niveau initial**: Debutant Packer, SysAdmin experimente
- **Depot**: Ce repo contient des templates fonctionnels a personnaliser

---

## Phase 1: Fondamentaux Packer

### 1.1 Concepts de base [OK]

**Ce que c'est**: Packer = Infrastructure as Code pour images machine. Tu definis dans un fichier texte comment construire une image (VM template, AMI, container...).

**Analogie SysAdmin**:
- Comme un Dockerfile, mais pour des VMs completes
- Comme un kickstart/preseed, mais versionnable et reproductible

**Ressources**:
- Intro officielle: https://developer.hashicorp.com/packer/docs/intro

---

### 1.2 Structure d'un fichier .pkr.hcl [OK]

**Les 4 blocs principaux**:

```
packer {}    -> Prerequis (versions, plugins)
variable {}  -> Parametres d'entree
locals {}    -> Variables calculees
source {}    -> QUOI construire (la VM)
build {}     -> COMMENT configurer (provisioning)
```

**Ressources**:
- Templates HCL: https://developer.hashicorp.com/packer/docs/templates/hcl_templates

---

### 1.3 Bloc packer {} [OK]

**Role**: Definir les versions requises de Packer et des plugins.

**Syntaxe**:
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

**Contraintes de version**:
| Operateur | Exemple | Signification |
|-----------|---------|---------------|
| `>=` | `>= 1.14.0` | 1.14.0 ou superieur |
| `~>` | `~> 1.14` | >= 1.14.0, < 2.0.0 (compatible) |
| `=` | `= 1.14.0` | Exactement cette version |

**Commandes associees**:
```bash
packer init templates/debian/           # Telecharge les plugins
packer init -upgrade templates/debian/  # Force la MAJ des plugins
```

**Points cles**:
- Valeurs en dur uniquement (pas de variables)
- Le plugin est telecharge dans ~/.packer.d/plugins/

**Ressources**:
- Doc bloc packer: https://developer.hashicorp.com/packer/docs/templates/hcl_templates/blocks/packer
- Plugin Proxmox releases: https://github.com/hashicorp/packer-plugin-proxmox/releases

---

### 1.4 Bloc variable {} [OK]

**Role**: Definir les parametres configurables de ton template.

**Analogie SysAdmin**:
- Comme les variables d'environnement dans un script shell
- Comme les `vars` dans un playbook Ansible

**Syntaxe complete**:
```hcl
variable "vm_memory" {
  type        = number
  description = "RAM en Mo"
  default     = 2048                    # Optionnel = valeur par defaut
  sensitive   = true                    # Cache dans les logs

  validation {                          # Contraintes (optionnel)
    condition     = var.vm_memory >= 512 && var.vm_memory <= 65536
    error_message = "The vm_memory must be between 512 and 65536 MB."
  }
}
```

**Types disponibles**: `string`, `number`, `bool`, `list(type)`, `map(type)`, `object({...})`

**Variable obligatoire vs optionnelle**:
```hcl
# OBLIGATOIRE: pas de default = erreur si non fournie
variable "proxmox_token_secret" {
  type      = string
  sensitive = true
}

# OPTIONNELLE: default fourni = fonctionne sans input
variable "vm_memory" {
  type    = number
  default = 2048
}
```

**Ordre de priorite des valeurs** (du moins au plus prioritaire):
1. `default` dans le bloc variable
2. Fichier `.pkrvars.hcl` via `-var-file=`
3. Variable d'environnement `PKR_VAR_nom`
4. Ligne de commande `-var="nom=valeur"`

**Comment passer les valeurs**:
```bash
# Via fichier (recommande)
packer build -var-file=variables.pkrvars.hcl templates/debian/

# Via ligne de commande (override ponctuel)
packer build -var-file=variables.pkrvars.hcl -var="vm_memory=4096" templates/debian/

# Via variable d'environnement (utile en CI/CD)
export PKR_VAR_proxmox_token_secret="mon-token"
```

**Utilisation dans les autres blocs**:
```hcl
source "proxmox-iso" "debian-12" {
  memory = var.vm_memory              # Reference avec var.nom
  token  = var.proxmox_token_secret
}
```

**Points cles**:
- Les messages de validation doivent etre des phrases completes (majuscule + point)
- `sensitive = true` masque la valeur dans les logs (securite)
- Preferer `number` + local pour les valeurs avec suffixe (ex: disk_size)

**Ressources**:
- Doc variables: https://developer.hashicorp.com/packer/docs/templates/hcl_templates/variables
- Doc bloc variable: https://developer.hashicorp.com/packer/docs/templates/hcl_templates/blocks/variable

---

### 1.5 Bloc locals {} [A FAIRE]

**Role**: Creer des variables calculees a partir d'autres variables ou fonctions.

**Syntaxe**:
```hcl
locals {
  build_timestamp = formatdate("YYYYMMDD-hhmmss", timestamp())
  vm_full_name    = "${var.vm_prefix}-${var.os_version}"
}
```

**Difference avec variable**:
- `variable` = entree utilisateur
- `locals` = valeur calculee, pas modifiable par l'utilisateur

**Ressources**:
- Doc locals: https://developer.hashicorp.com/packer/docs/templates/hcl_templates/blocks/locals
- Fonctions disponibles: https://developer.hashicorp.com/packer/docs/templates/hcl_templates/functions

---

### 1.6 Bloc source {} [A FAIRE]

**Role**: Definir la VM a construire (hardware, ISO, connexion).

**Syntaxe pour Proxmox**:
```hcl
source "proxmox-iso" "debian-11" {
  # Connexion Proxmox
  proxmox_url  = var.proxmox_url
  node         = var.proxmox_node
  username     = var.proxmox_username
  token        = var.proxmox_token_secret

  # VM specs
  vm_id   = 9011
  vm_name = "debian-11-template"
  cores   = 2
  memory  = 2048

  # ISO et boot
  boot_iso { ... }
  boot_command = [ ... ]

  # SSH pour provisioning
  ssh_username = "packer"
  ssh_password = "packer"
}
```

**Ressources**:
- Doc source: https://developer.hashicorp.com/packer/docs/templates/hcl_templates/blocks/source
- Plugin Proxmox ISO: https://developer.hashicorp.com/packer/integrations/hashicorp/proxmox/latest/components/builder/iso

---

### 1.7 Bloc build {} [A FAIRE]

**Role**: Definir ce qui s'execute apres l'installation (provisioning).

**Syntaxe**:
```hcl
build {
  name    = "debian-11"
  sources = ["source.proxmox-iso.debian-11"]

  # Provisioner shell
  provisioner "shell" {
    scripts = ["scripts/base.sh", "scripts/cleanup.sh"]
  }

  # Provisioner file
  provisioner "file" {
    source      = "configs/sshd_config"
    destination = "/tmp/sshd_config"
  }

  # Post-processor
  post-processor "manifest" {
    output = "manifests/build.json"
  }
}
```

**Ressources**:
- Doc build: https://developer.hashicorp.com/packer/docs/templates/hcl_templates/blocks/build
- Provisioners: https://developer.hashicorp.com/packer/docs/provisioners
- Post-processors: https://developer.hashicorp.com/packer/docs/post-processors

---

### 1.8 Commandes CLI [OK]

| Commande | Usage | Statut |
|----------|-------|--------|
| `packer init` | Telecharger plugins | OK |
| `packer init -upgrade` | Forcer MAJ plugins | OK |
| `packer validate` | Verifier syntaxe | OK |
| `packer build` | Construire image | OK |
| `packer build --force` | Rebuild (supprime template existant) | OK |
| `packer fmt` | Formatter le code | A VOIR |
| `packer inspect` | Inspecter template | A VOIR |

**Flag `--force`**:
```bash
# Supprime le template existant avec le meme VM ID avant de rebuilder
packer build --force -var-file=variables.pkrvars.hcl -only="debian-12.*" templates/debian/
```
Requiert packer-plugin-proxmox >= 1.1.2 (on utilise >= 1.2.3).

**Ressources**:
- CLI reference: https://developer.hashicorp.com/packer/docs/commands

---

## Phase 2: Specifique Proxmox [A VENIR]

### 2.1 Configuration API Proxmox

**A apprendre**:
- Creer un token API sur Proxmox
- Configurer les permissions minimales
- Gerer `insecure_skip_tls_verify`

**Ressources**:
- Proxmox API: https://pve.proxmox.com/wiki/Proxmox_VE_API
- Plugin Proxmox auth: https://developer.hashicorp.com/packer/integrations/hashicorp/proxmox

---

### 2.2 Boot command et Preseed/Autoinstall

**A apprendre**:
- Syntaxe boot_command (touches speciales)
- Preseed pour Debian
- Autoinstall pour Ubuntu
- Difference BIOS vs UEFI boot

**Ressources**:
- Boot command: https://developer.hashicorp.com/packer/integrations/hashicorp/proxmox/latest/components/builder/iso#boot-configuration
- Preseed Debian: https://wiki.debian.org/DebianInstaller/Preseed
- Autoinstall Ubuntu: https://ubuntu.com/server/docs/install/autoinstall

---

### 2.3 Configuration hardware VM

**A apprendre**:
- EFI vs BIOS (`bios = "ovmf"`)
- Types de disque (scsi, virtio)
- Cloud-init drive
- QEMU guest agent

---

## Phase 3: Provisioning [A VENIR]

### 3.1 Shell provisioner
### 3.2 File provisioner
### 3.3 Ansible provisioner
### 3.4 Scripts de hardening

---

## Phase 4: Avance [A VENIR]

### 4.1 Fonctions HCL
### 4.2 Data sources
### 4.3 CI/CD integration
### 4.4 Multi-builds paralleles

---

## Historique des sessions

### Session 1 - 2024-11-30

**Sujets couverts**:
- Concept Packer et analogie SysAdmin
- Structure 4 blocs d'un fichier .pkr.hcl
- Bloc `packer {}` en detail
- Commandes `init`, `validate`
- Organisation multi-fichiers (centralisation)

**Refactorisation effectuee**:
- Centralise `packer {}` et variables dans `common.pkr.hcl` par dossier
- MAJ versions: Packer >= 1.14.0, Plugin Proxmox >= 1.2.3
- Corrige chemins relatifs (depuis racine projet)

**Fichiers crees**:
- `PACKER_CHEATSHEET.md` - Aide-memoire rapide
- `LEARNING_ROADMAP.md` - Ce fichier

---

### Session 2 - 2025-11-30

**Sujets couverts**:
- Bloc `variable {}` en detail
- Types de variables et validations
- Ordre de priorite des valeurs
- Variables obligatoires vs optionnelles
- Bonnes pratiques (sensitive, validation messages)
- Flag `--force` pour rebuild templates existants

**Refactorisation effectuee**:
- Cree `common.pkr.hcl` a la racine (variables partagees)
- Reduit `templates/*/common.pkr.hcl` aux variables specifiques OS
- Symlinks `shared.pkr.hcl` pour lier le fichier commun
- Ajoute validations sur toutes les variables critiques
- `vm_disk_size`: `string` -> `number` + local `vm_disk_size_string`
- `insecure_skip_tls_verify`: en dur -> variable `proxmox_skip_tls_verify` (default: false)
- Ajoute `vm_description`, `ssh_username`, `ssh_password` comme variables
- `template_vm_id_base` -> `template_vm_id_start` + locals `debian_vm_ids`/`ubuntu_vm_ids`
- MAJ `variables.pkrvars.hcl` et `variables.pkrvars.hcl.example`

**Structure finale**:
```
packer/
├── common.pkr.hcl                    # Variables partagees
├── templates/debian/
│   ├── shared.pkr.hcl -> ../../common.pkr.hcl
│   └── common.pkr.hcl                # preseed_iso + debian_vm_ids
└── templates/ubuntu/
    ├── shared.pkr.hcl -> ../../common.pkr.hcl
    └── common.pkr.hcl                # cidata_iso + ubuntu_vm_ids
```

**Prochaine etape**: Bloc `locals {}`

---

## Exercices pratiques

### Exercice 1: Tester les validations [OK - fait pendant session]
1. Lance `packer validate` avec une valeur invalide: `-var="vm_memory=100"`
2. Observe le message d'erreur de validation
3. Corrige avec une valeur valide

### Exercice 2: Override une variable [A FAIRE]
1. Lance `packer validate` avec le disk_size par defaut (25G)
2. Override avec `-var="vm_disk_size=50"` et verifie que ca passe

### Exercice 3: Premier build [A FAIRE]
1. Configure `variables.pkrvars.hcl` avec tes infos Proxmox
2. Upload les ISOs sur Proxmox
3. Lance `packer build -var-file=variables.pkrvars.hcl -only="debian-12.*" templates/debian/`

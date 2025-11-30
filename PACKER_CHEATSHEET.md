# Packer Cheatsheet

## Commandes essentielles

```bash
# Initialiser les plugins (telecharge depuis GitHub)
packer init templates/debian/
packer init -upgrade templates/debian/    # Force mise a jour

# Valider la syntaxe
packer validate -var-file=variables.pkrvars.hcl templates/debian/

# Builder
packer build -var-file=variables.pkrvars.hcl templates/debian/
packer build -var-file=variables.pkrvars.hcl -only="debian-11.*" templates/debian/

# Rebuild (supprime template existant avant de rebuilder)
packer build --force -var-file=variables.pkrvars.hcl -only="debian-12.*" templates/debian/
```

**Note**: `--force` supprime le template existant avec le meme VM ID. Requiert plugin >= 1.1.2.

## Structure d'un fichier .pkr.hcl

```
+-------------------+
| packer {}         |  Versions requises (Packer + plugins)
+-------------------+
| variable {}       |  Parametres configurables
+-------------------+
| locals {}         |  Variables calculees
+-------------------+
| source {}         |  Definition de la VM a construire
+-------------------+
| build {}          |  Provisioning + post-processing
+-------------------+
```

## Bloc packer {}

```hcl
packer {
  required_version = ">= 1.14.0"      # Version min de Packer

  required_plugins {
    proxmox = {
      version = ">= 1.2.3"            # Version min du plugin
      source  = "github.com/hashicorp/proxmox"
    }
  }
}
```

**Contraintes de version:**
| Operateur | Exemple | Signification |
|-----------|---------|---------------|
| `>=` | `>= 1.14.0` | 1.14.0 ou superieur |
| `~>` | `~> 1.14` | >= 1.14.0, < 2.0.0 |
| `=` | `= 1.14.0` | Exactement cette version |

## Bloc variable {}

**Analogie SysAdmin**: Les variables Packer = variables d'environnement shell ou vars Ansible.
C'est ce qui rend ton template reutilisable sans modifier le code.

```bash
# En shell:
VM_MEMORY=${VM_MEMORY:-2048}  # Valeur par defaut si non definie

# En Ansible:
vm_memory: "{{ vm_memory | default(2048) }}"
```

**Syntaxe Packer:**
```hcl
variable "vm_memory" {
  type        = number
  description = "Memory in MB"
  default     = 2048
  sensitive   = false    # true = cache dans les logs

  validation {         # Contraintes (optionnel)
    condition     = var.vm_memory >= 512
    error_message = "The vm_memory must be at least 512 MB."  # Phrase complete obligatoire
  }
}
```

**Les types disponibles:**

| Type          | Exemple         | Analogie                 |
|---------------|-----------------|--------------------------|
| string        | "debian-12"     | Variable shell classique |
| number        | 2048            | Integer/float            |
| bool          | true / false    | Flag (0/1)               |
| list(string)  | ["a", "b"]      | Array bash               |
| map(string)   | {key = "val"}   | Associative array        |
| object({...}) | Struct complexe | Dictionnaire Ansible     |

**Comment passer les valeurs (ordre de priorite):**

Du moins prioritaire au plus prioritaire:

1. `default` dans le bloc - Valeur de secours
2. Fichier `.pkrvars.hcl` - Recommande pour les secrets
3. Variable d'environnement `PKR_VAR_nom`
4. Ligne de commande `-var="nom=valeur"` - Priorite max

```bash
# Methode recommandee: fichier de variables
packer build -var-file=variables.pkrvars.hcl templates/debian/

# Override ponctuel
packer build -var-file=variables.pkrvars.hcl -var="vm_memory=4096" templates/debian/

# Via environnement (utile en CI/CD)
export PKR_VAR_proxmox_token_secret="mon-token"
packer build -var-file=variables.pkrvars.hcl templates/debian/
```

**Variable obligatoire vs optionnelle:**

```hcl
# OBLIGATOIRE: pas de default = l'utilisateur DOIT fournir la valeur
variable "proxmox_token_secret" {
  type        = string
  description = "Token API Proxmox"
  sensitive   = true
}

# OPTIONNELLE: default fourni = fonctionne sans input
variable "vm_memory" {
  type        = number
  description = "RAM en Mo"
  default     = 2048
}
```

**Utilisation dans les autres blocs:**

Tu references une variable avec `var.nom_variable`:

```hcl
source "proxmox-iso" "debian-12" {
  memory = var.vm_memory           # Utilise la variable
  token  = var.proxmox_token_secret
}
```
  
## Organisation recommandee

```
packer/
├── common.pkr.hcl                 # packer{} + variables partagees (toutes familles)
├── variables.pkrvars.hcl          # Secrets (gitignore)
├── templates/debian/
│   ├── shared.pkr.hcl             # Symlink -> ../../common.pkr.hcl
│   ├── common.pkr.hcl             # Variables Debian uniquement
│   ├── debian-11.pkr.hcl          # source{} + build{} specifiques
│   ├── debian-12.pkr.hcl
│   └── debian-13.pkr.hcl
├── templates/ubuntu/
│   ├── shared.pkr.hcl             # Symlink -> ../../common.pkr.hcl
│   ├── common.pkr.hcl             # Variables Ubuntu uniquement
│   └── ubuntu-*.pkr.hcl
└── scripts/
    ├── common/
    ├── debian/
    └── ubuntu/
```

## Points cles

- Packer charge **tous les .pkr.hcl** d'un repertoire (y compris symlinks)
- Les chemins relatifs sont resolus depuis le **repertoire de travail**
- `-only="nom.*"` filtre quel build executer
- Valeurs dans `packer {}` doivent etre en dur (pas de variables)
- Messages de validation: phrase complete obligatoire (majuscule + point)

## Documentation

- Bloc packer: https://developer.hashicorp.com/packer/docs/templates/hcl_templates/blocks/packer
- Bloc variable: https://developer.hashicorp.com/packer/docs/templates/hcl_templates/blocks/variable
- Plugin Proxmox: https://github.com/hashicorp/packer-plugin-proxmox

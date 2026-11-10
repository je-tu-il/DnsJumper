# 🚀 DNS Jumper - Optimiseur & Benchmark DNS pour Windows

Script autonome en un seul fichier (`dns_jumper.bat`) permettant de basculer facilement vos cartes réseaux sur **Cloudflare DNS**, de gérer l'application automatique pour les **réseaux présents et futurs**, et de tester la vitesse de résolution des principaux résolveurs DNS mondiaux avec affichage du plus rapide en **vert**.

---

## 📋 Fonctionnalités

1. **Appliquer Cloudflare DNS à tous les réseaux présents et futurs**
   - Configure automatiquement l'ensemble de vos cartes réseaux (Ethernet, Wi-Fi, etc.) avec les résolveurs Cloudflare :
     - **IPv4** : `1.1.1.1` (primaire) & `1.0.0.1` (secondaire)
     - **IPv6** : `2606:4700:4700::1111` & `2606:4700:4700::1001`
   - Vide automatiquement le cache DNS Windows (`Clear-DnsClientCache`).
   - Propose d'activer l'application automatique au démarrage de Windows pour couvrir automatiquement les **nouveaux réseaux futurs** (nouvelle connexion Wi-Fi, adaptateur Ethernet USB, partage de connexion 4G/5G, etc.).

2. **Tester les DNS et trouver le plus rapide (Benchmark)**
   - Teste en temps réel la vitesse réelle de résolution DNS (en millisecondes) sur plusieurs domaines clés :
     - ⚡ **Cloudflare** (`1.1.1.1`)
     - 🌐 **Google Public DNS** (`8.8.8.8`)
     - 🛡️ **Quad9** (`9.9.9.9` - Sécurité & anti-malware)
     - 🏢 **OpenDNS Cisco** (`208.67.222.222`)
     - 🚫 **AdGuard DNS** (`94.140.14.14` - Blocage publicités & traceurs)
     - 🏠 **DNS Actuel** (Votre Box Internet / FAI)
   - Affiche les mesures en direct.
   - Classe les serveurs du plus rapide au plus lent et met en **VERT ÉCLATANT** le serveur le plus rapide.
   - Propose d'appliquer directement le gagnant sur toutes vos cartes réseau en une seule touche (`O`).

3. **Option Démarrage Windows (Activer / Désactiver)**
   - Permet de basculer en 1 clic l'application automatique au démarrage de votre session via une tâche planifiée Windows (`DnsJumper_AutoCloudflare`).
   - Indique clairement le statut actuel dans le menu principal : `[ACTIF]` ou `[INACTIF]`.
   - Fonctionne de manière 100% invisible en arrière-plan (sans pop-up intempestif) via le commutateur `--silent-apply`.

4. **Réinitialisation en DNS Automatique (DHCP)**
   - Remet instantanément toutes vos interfaces en mode automatique (DNS fourni par votre box Internet ou routeur).
   - Propose également de désactiver la tâche de démarrage si elle était active.

---

## 🖥️ Utilisation

1. **Téléchargez ou placez** le fichier `dns_jumper.bat` où vous le souhaitez.
2. **Double-cliquez** simplement sur `dns_jumper.bat`.
3. Une fenêtre de confirmation UAC s'ouvrira pour accorder les droits Administrateur (nécessaires pour modifier la configuration des cartes réseaux). Cliquez sur **Oui**.
4. Le menu interactif s'affiche :

```text
========================================================================
                   DNS JUMPER - OPTIMISATION DU RESEAU                 
========================================================================
 Cartes reseau detectees : Ethernet, Wi-Fi
 Application au demarrage : [INACTIF]
========================================================================

  [1] Mettre le DNS Cloudflare (1.1.1.1) sur TOUS les reseaux
      (Option automatique pour les reseaux presents et futurs)

  [2] Tester les DNS et trouver le plus rapide
      (Affiche les tests en temps reel et met en VERT le gagnant)

  [3] Demarrage Windows : Activer / Desactiver l'application automatique [INACTIF]
      (Garantit Cloudflare sur tout nouveau reseau ou dongle au demarrage)

  [4] Reinitialiser en DNS automatique (DHCP / Box FAI)
      (Retablit les DNS par defaut de votre fournisseur)

  [0] Quitter

========================================================================
 Entrez votre choix [0-4] :
```

---

## 🔒 Sécurité & Conception

- **Fichier unique (.bat)** : Aucun logiciel tiers à installer, aucun script externe requis. Tout est auto-contenu.
- **Auto-élévation sécurisée** : Si le script n'est pas lancé en tant qu'administrateur, il demande proprement l'élévation via l'UAC Windows.
- **Réversible à tout moment** : L'option `[4]` permet de restaurer la configuration d'origine en quelques secondes.
- **Compatibilité** : Windows 10 et Windows 11 (64-bit et 32-bit).

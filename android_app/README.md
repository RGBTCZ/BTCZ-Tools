# BTCZ Tools - Android

Companion mobile de BTCZ Tools desktop. Mêmes sources de données (pools + explorer BTCZ),
donc l'état des rigs s'affiche même PC éteint.

## Compilation

Dans ce dossier `android_app/` :

```bash
# 1. Générer le squelette de plateforme Android (ne touche pas lib/ ni pubspec.yaml)
flutter create --platforms=android --org org.btcz --project-name btcz_tools .

# 2. Dépendances
flutter pub get

# 3. Build APK
flutter build apk --release
```

APK produit : `build/app/outputs/flutter-apk/app-release.apk`

> Le nom de package est `org.btcz.btcz_tools`. Modifiable maintenant via `--org` (reste fixe
> après la 1re release publiée).

## Signature (pour des mises à jour propres)

Génère une clé une fois et garde-la hors du dépôt (2 sauvegardes) :

```bash
keytool -genkey -v -keystore btcz-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias btcz
```

Puis crée `android/key.properties` (déjà dans .gitignore). Détails fournis à l'étape packaging.

## Statut

- [x] Dashboard (réseau, prix, tes gains)
- [x] Mes Rigs (stats live multi-rigs + TOTAL)
- [x] Rentabilité (presets GPU, scénarios de prix, break-even, ROI)
- [ ] Pool Explorer
- [ ] Alertes + surveillance en arrière-plan (notifications PC éteint)
- [ ] Import QR depuis le desktop
